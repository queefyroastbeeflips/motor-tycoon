--!strict
-- Trade (docs/TRADING_SPEC.md): the pure rules of player to player trading. No Instances, no yields, no coins.
-- Items, parts, paint skins and whole vehicles only. The service (server/Services/TradeService) owns the session and
-- calls these functions; the client only ever sends { kind, id } pairs. All numbers marked TEST VALUE can be tuned.
--
-- What each kind is in the save today:
--   item     an entry of data.items (own id `i`, sale history `h` moves with it)
--   part     an entry of data.stash with an id (`u` or `i`, the same ids the auction house uses)
--   skin     an earned paint that is a discovery flag (Trade.SKINS); trading moves the flag
--   vehicle  unlocks["owned_<id>"] (Config/Vehicles). The starter pickup is free and bound. Installed parts, paint and
--            the rest belong to the player today, not to one vehicle, so they stay put; when per-vehicle records exist
--            they travel with it (docs/TRADING_SPEC.md "Vehicles").

local Vehicles = require(script.Parent.Vehicles)

local Trade = {}

export type Kind = "item" | "part" | "skin" | "vehicle"
export type Entry = { kind: string, id: string }

export type Resolved = {
	kind: string,
	id: string,
	ref: any, -- the item or part table, or nil for a skin or vehicle
	name: string,
}

export type Session = {
	id: string,
	a: number,
	b: number,
	offerA: { Entry },
	offerB: { Entry },
	lockedA: boolean,
	lockedB: boolean,
	confirmA: boolean,
	confirmB: boolean,
	version: number,
	changedAt: number,
	state: string, -- "open" | "done" | "cancelled"
}

-- ---- numbers ----
Trade.MAX_PER_SIDE = 8
Trade.RANGE = 40 -- studs, to ask for a trade
Trade.CANCEL_RANGE = 60 -- studs, a session ends past this
Trade.REQUEST_SECONDS = 30
Trade.IDLE_SECONDS = 120
Trade.CONFIRM_DELAY = 3 -- seconds after any change before Confirm works
Trade.REQUEST_COOLDOWN = 10 -- seconds between requests from one player (TEST VALUE)
Trade.DAILY_CAP = 20 -- trades per player per UTC day
Trade.PLAYTIME_GATE = 3600 -- seconds played before a player may trade
Trade.TRADE_BACK = 600 -- a traded vehicle or skin cannot be traded again for this long
Trade.ROBUX_HOLD = 7 * 24 * 3600 -- vehicles bought with Robux or a limited promo
Trade.ITEM_CAP = 200 -- Items.CAP
Trade.PART_CAP = 60 -- PartStash.CAP
Trade.LOG_SIZE = 200

-- A field with one of these names anywhere in an offer refuses the whole offer: coins cannot be traded, offered or
-- attached. Gold Bolts are money too.
Trade.BANNED_FIELDS = {
	coins = true,
	coin = true,
	money = true,
	cash = true,
	price = true,
	robux = true,
	bolts = true,
	gold = true,
} :: { [string]: boolean }

-- Earned paints that can change hands. The value is the discovery flag that owns the paint (Config/Paint). Not here on
-- purpose: Launch Silver (a code, bound at launch), Collector Gold (needs Codex entries), Tailfin Pink (the flag is
-- also a Codex entry, so moving it would unfinish the Codex).
Trade.SKINS = {
	rush_orange = { name = "Rush Orange", paintName = "Rush Orange" },
	daily_tint = { name = "Daily Teal", paintName = "Daily Teal" },
} :: { [string]: { name: string, paintName: string } }

local KINDS: { [string]: boolean } = { item = true, part = true, skin = true, vehicle = true }

-- ---- the saved record ----
-- data.trade = { day, count, played, cool = { ["kind:id"] = secondsUntil }, acquired = { [vehicleId] = os.time() } }
function Trade.ensure(data: any): any
	local t = data.trade
	if typeof(t) ~= "table" then
		t = {}
		data.trade = t
	end
	if typeof(t.day) ~= "number" then
		t.day = 0
	end
	if typeof(t.count) ~= "number" then
		t.count = 0
	end
	if typeof(t.played) ~= "number" then
		t.played = 0
	end
	if typeof(t.cool) ~= "table" then
		t.cool = {}
	end
	if typeof(t.acquired) ~= "table" then
		t.acquired = {}
	end
	return t
end

function Trade.dayOf(now: number): number
	return math.floor(now / 86400)
end

-- Trades this player has finished today.
function Trade.tradesToday(data: any, now: number): number
	local t = Trade.ensure(data)
	if t.day ~= Trade.dayOf(now) then
		return 0
	end
	return t.count
end

function Trade.underCap(data: any, now: number): boolean
	return Trade.tradesToday(data, now) < Trade.DAILY_CAP
end

function Trade.countTrade(data: any, now: number)
	local t = Trade.ensure(data)
	local day = Trade.dayOf(now)
	if t.day ~= day then
		t.day = day
		t.count = 0
	end
	t.count += 1
end

function Trade.pastGate(data: any): boolean
	return Trade.ensure(data).played >= Trade.PLAYTIME_GATE
end

local function coolKey(kind: string, id: string): string
	return kind .. ":" .. id
end

-- Seconds left before this vehicle or skin may be traded again (0 = free).
function Trade.coolLeft(data: any, kind: string, id: string, now: number): number
	local t = Trade.ensure(data)
	local at = t.cool[coolKey(kind, id)]
	if typeof(at) ~= "number" then
		return 0
	end
	return math.max(0, at + Trade.TRADE_BACK - now)
end

-- Drops cooldowns that are over, so the save stays small.
function Trade.pruneCool(data: any, now: number)
	local t = Trade.ensure(data)
	for k, at in t.cool do
		if typeof(at) ~= "number" or now - at >= Trade.TRADE_BACK then
			t.cool[k] = nil
		end
	end
end

-- ---- shape of an offer (what the client sent) ----
-- Returns ok, reason, a clean list of { kind, id }. Unknown fields are dropped; a banned field refuses everything.
function Trade.cleanOffer(raw: unknown): (boolean, string, { Entry })
	local out: { Entry } = {}
	if typeof(raw) ~= "table" then
		return false, "bad_offer", out
	end
	local list = raw :: { [any]: any }
	for key in list do
		if typeof(key) == "string" then
			if Trade.BANNED_FIELDS[string.lower(key)] then
				return false, "no_coins", out
			end
			-- Any other string key on the list itself is ignored, as the spec says.
		elseif typeof(key) ~= "number" then
			return false, "bad_offer", out
		end
	end
	local count = 0
	for _ in list do
		count += 1
		if count > 64 then
			return false, "too_many", out -- a flood of junk keys, refuse before looping further
		end
	end
	local seen: { [string]: boolean } = {}
	for index = 1, #list do
		local entry = list[index]
		if typeof(entry) ~= "table" then
			return false, "bad_offer", out
		end
		for field in entry :: { [any]: any } do
			if typeof(field) == "string" and Trade.BANNED_FIELDS[string.lower(field)] then
				return false, "no_coins", out
			end
		end
		local kind, id = (entry :: any).kind, (entry :: any).id
		if typeof(kind) ~= "string" or not KINDS[kind] then
			return false, "bad_offer", out
		end
		if typeof(id) ~= "string" or #id == 0 or #id > 64 then
			return false, "bad_offer", out
		end
		local k = coolKey(kind, id)
		if seen[k] then
			return false, "duplicate", out
		end
		seen[k] = true
		table.insert(out, { kind = kind, id = id })
		if #out > Trade.MAX_PER_SIDE then
			return false, "too_many", out
		end
	end
	return true, "ok", out
end

-- ---- what a player owns ----
local function vehicleDef(id: string): any?
	return (Vehicles :: any)[id]
end

function Trade.ownsVehicle(data: any, id: string): boolean
	return id == "StarterPickup" or data.unlocks["owned_" .. id] == true
end

-- Driveable vehicles the player owns (the starter counts: it is free and always theirs).
local function driveableOwned(data: any): number
	local n = 0
	for id, def in Vehicles :: any do
		if typeof(def) == "table" and def.driveable and Trade.ownsVehicle(data, id) then
			n += 1
		end
	end
	return n
end

local function made(kind: string, id: string, ref: any, name: string): Resolved
	return { kind = kind, id = id, ref = ref, name = name }
end

-- Finds what this entry points at in this player's save. Returns the resolved thing or nil.
function Trade.find(data: any, kind: string, id: string): Resolved?
	if kind == "item" then
		for _, item in data.items do
			if item.i == id then
				return made(kind, id, item, tostring(item.d))
			end
		end
	elseif kind == "part" then
		for _, part in data.stash do
			if (part.u or part.i) == id then
				return made(kind, id, part, tostring(part.d))
			end
		end
	elseif kind == "skin" then
		local def = Trade.SKINS[id]
		if def and data.discoveries[id] == true then
			return made(kind, id, nil, def.name)
		end
	elseif kind == "vehicle" then
		local def = vehicleDef(id)
		if def and Trade.ownsVehicle(data, id) then
			return made(kind, id, nil, def.displayName)
		end
	end
	return nil
end

-- Why this one thing cannot be offered, or nil when it can.
function Trade.refusal(data: any, found: Resolved, now: number): string?
	if found.kind == "item" or found.kind == "part" then
		if found.ref.bound == true then
			return "bound"
		end
	elseif found.kind == "skin" then
		if Trade.coolLeft(data, "skin", found.id, now) > 0 then
			return "cooldown"
		end
	elseif found.kind == "vehicle" then
		local def = vehicleDef(found.id)
		if found.id == "StarterPickup" or not def then
			return "bound" -- the free starter vehicle cannot be traded
		end
		if Trade.coolLeft(data, "vehicle", found.id, now) > 0 then
			return "cooldown"
		end
		local t = Trade.ensure(data)
		local bought = t.acquired[found.id]
		if typeof(bought) == "number" and now - bought < Trade.ROBUX_HOLD then
			return "hold"
		end
	end
	return nil
end

-- Checks one side's whole offer against that player's save. Returns ok, reason, the resolved things.
function Trade.validateOffer(
	data: any,
	entries: { Entry },
	now: number
): (boolean, string, { Resolved })
	local out: { Resolved } = {}
	if #entries > Trade.MAX_PER_SIDE then
		return false, "too_many", out
	end
	local seen: { [string]: boolean } = {}
	local vehiclesOut = 0
	for _, entry in entries do
		local k = coolKey(entry.kind, entry.id)
		if seen[k] then
			return false, "duplicate", out
		end
		seen[k] = true
		local found = Trade.find(data, entry.kind, entry.id)
		if not found then
			return false, "not_owned", out
		end
		local why = Trade.refusal(data, found, now)
		if why then
			return false, why, out
		end
		if found.kind == "vehicle" then
			local def = vehicleDef(found.id)
			if def and def.driveable then
				vehiclesOut += 1
			end
		end
		table.insert(out, found)
	end
	-- Never trade away the last vehicle you can drive.
	if vehiclesOut > 0 and driveableOwned(data) - vehiclesOut < 1 then
		return false, "last_vehicle", out
	end
	return true, "ok", out
end

local function countKind(list: { Resolved }, kind: string): number
	local n = 0
	for _, r in list do
		if r.kind == kind then
			n += 1
		end
	end
	return n
end

-- Can `receiver` take what `giving` brings, once their own `leaving` things are gone? Returns ok, reason.
local function roomFor(
	receiver: any,
	giving: { Resolved },
	leaving: { Resolved }
): (boolean, string)
	if
		#receiver.items - countKind(leaving, "item") + countKind(giving, "item") > Trade.ITEM_CAP
	then
		return false, "no_room_items"
	end
	if
		#receiver.stash - countKind(leaving, "part") + countKind(giving, "part") > Trade.PART_CAP
	then
		return false, "no_room_parts"
	end
	for _, r in giving do
		if r.kind == "skin" and receiver.discoveries[r.id] == true then
			return false, "has_skin" -- one copy per skin per player
		elseif r.kind == "vehicle" and Trade.ownsVehicle(receiver, r.id) then
			return false, "has_vehicle"
		end
	end
	return true, "ok"
end

-- The full check before a commit. Returns ok, reason, then both sides' resolved things.
function Trade.canCommit(
	dataA: any,
	dataB: any,
	offerA: { Entry },
	offerB: { Entry },
	now: number
): (boolean, string, { Resolved }, { Resolved })
	local none: { Resolved } = {}
	if dataA == dataB then
		return false, "same_player", none, none
	end
	local okA, whyA, giveA = Trade.validateOffer(dataA, offerA, now)
	if not okA then
		return false, whyA, none, none
	end
	local okB, whyB, giveB = Trade.validateOffer(dataB, offerB, now)
	if not okB then
		return false, whyB, none, none
	end
	if #giveA == 0 and #giveB == 0 then
		return false, "empty", none, none
	end
	if not (Trade.pastGate(dataA) and Trade.pastGate(dataB)) then
		return false, "playtime", none, none -- also covers one-sided gifts to fresh accounts
	end
	if not (Trade.underCap(dataA, now) and Trade.underCap(dataB, now)) then
		return false, "daily_cap", none, none
	end
	local roomB, whyRoomB = roomFor(dataB, giveA, giveB)
	if not roomB then
		return false, whyRoomB, none, none
	end
	local roomA, whyRoomA = roomFor(dataA, giveB, giveA)
	if not roomA then
		return false, whyRoomA, none, none
	end
	return true, "ok", giveA, giveB
end

local function take(from: any, found: Resolved): any
	if found.kind == "item" then
		table.remove(from.items, table.find(from.items, found.ref) :: number)
		return found.ref
	elseif found.kind == "part" then
		table.remove(from.stash, table.find(from.stash, found.ref) :: number)
		return found.ref
	elseif found.kind == "skin" then
		from.discoveries[found.id] = nil
	else
		from.unlocks["owned_" .. found.id] = nil
		from.unlocks["pick_" .. found.id] = nil
	end
	return nil
end

local function give(to: any, found: Resolved, moved: any, now: number)
	if found.kind == "item" then
		table.insert(to.items, moved)
	elseif found.kind == "part" then
		table.insert(to.stash, moved)
	elseif found.kind == "skin" then
		to.discoveries[found.id] = true
		Trade.ensure(to).cool[coolKey("skin", found.id)] = now
	else
		to.unlocks["owned_" .. found.id] = true
		local t = Trade.ensure(to)
		t.cool[coolKey("vehicle", found.id)] = now
		t.acquired[found.id] = nil
	end
end

-- Moves everything in one synchronous step. Checks first (canCommit); on any failure nothing moves.
-- Returns ok, reason. Calling it again for the same offers fails, because the things are no longer there.
function Trade.commit(
	dataA: any,
	dataB: any,
	offerA: { Entry },
	offerB: { Entry },
	now: number
): (boolean, string)
	local ok, why, giveA, giveB = Trade.canCommit(dataA, dataB, offerA, offerB, now)
	if not ok then
		return false, why
	end
	local movedA, movedB = {}, {}
	for i, found in giveA do
		movedA[i] = take(dataA, found)
	end
	for i, found in giveB do
		movedB[i] = take(dataB, found)
	end
	for i, found in giveA do
		give(dataB, found, movedA[i], now)
	end
	for i, found in giveB do
		give(dataA, found, movedB[i], now)
	end
	Trade.countTrade(dataA, now)
	Trade.countTrade(dataB, now)
	Trade.pruneCool(dataA, now)
	Trade.pruneCool(dataB, now)
	return true, "ok"
end

-- ---- the session state machine ----
function Trade.newSession(id: string, a: number, b: number, now: number): Session
	return {
		id = id,
		a = a,
		b = b,
		offerA = {},
		offerB = {},
		lockedA = false,
		lockedB = false,
		confirmA = false,
		confirmB = false,
		version = 1,
		changedAt = now,
		state = "open",
	}
end

function Trade.sideOf(session: Session, userId: number): string?
	if userId == session.a then
		return "a"
	elseif userId == session.b then
		return "b"
	end
	return nil
end

-- One step of the session. `action` is "offer" (arg = a clean list of entries), "lock", "unlock", "confirm"
-- (arg = the version the player saw) or "cancel". Mutates the session. Returns ok, reason, readyToCommit.
-- Any change to either offer clears both locks and both confirms and bumps the version.
function Trade.nextState(
	session: Session,
	side: string,
	action: string,
	arg: any,
	now: number
): (boolean, string, boolean)
	if session.state ~= "open" then
		return false, "closed", false
	end
	if side ~= "a" and side ~= "b" then
		return false, "bad_side", false
	end
	if action == "cancel" then
		session.state = "cancelled"
		return true, "cancelled", false
	elseif action == "offer" then
		if typeof(arg) ~= "table" then
			return false, "bad_offer", false
		end
		if side == "a" then
			session.offerA = arg
		else
			session.offerB = arg
		end
		session.lockedA, session.lockedB = false, false
		session.confirmA, session.confirmB = false, false
		session.version += 1
		session.changedAt = now
		return true, "changed", false
	elseif action == "lock" then
		if side == "a" then
			session.lockedA = true
		else
			session.lockedB = true
		end
		return true, "locked", false
	elseif action == "unlock" then
		-- Taking a lock back is a change too: the other side must look again.
		session.lockedA, session.lockedB = false, false
		session.confirmA, session.confirmB = false, false
		session.version += 1
		session.changedAt = now
		return true, "changed", false
	elseif action == "confirm" then
		if not (session.lockedA and session.lockedB) then
			return false, "not_locked", false
		end
		if arg ~= session.version then
			return false, "version", false
		end
		if now - session.changedAt < Trade.CONFIRM_DELAY then
			return false, "too_soon", false
		end
		if side == "a" then
			session.confirmA = true
		else
			session.confirmB = true
		end
		return true, "confirmed", session.confirmA and session.confirmB
	end
	return false, "bad_action", false
end

-- Short text for a refusal reason (toast text; the client never invents its own).
Trade.REASONS = {
	bad_offer = "That offer is not valid.",
	no_coins = "Coins cannot be traded.",
	duplicate = "The same thing is in the offer twice.",
	too_many = "Up to 8 things per side.",
	not_owned = "Something offered is no longer yours.",
	bound = "That cannot be traded.",
	cooldown = "That was traded a moment ago. Try again in a few minutes.",
	hold = "That vehicle cannot be traded yet.",
	last_vehicle = "You cannot trade away your last vehicle.",
	empty = "Nothing is being traded.",
	playtime = "Both players need 1 hour of play time to trade.",
	daily_cap = "Daily trade limit reached.",
	no_room_items = "Not enough item space.",
	no_room_parts = "Not enough part space.",
	has_skin = "They already own that paint.",
	has_vehicle = "They already own that vehicle.",
	same_player = "You cannot trade with yourself.",
	version = "The offer changed. Look again.",
	too_soon = "Wait for the countdown.",
	not_locked = "Both players must lock first.",
	closed = "The trade is over.",
	busy = "One of you is already in a trade.",
	wait = "Wait a moment before trading again.",
	tutorial = "Finish the starter goals before trading.",
	far = "Stand closer to trade.",
	nobody = "Nobody to trade with.",
	off = "Trading is not open.",
} :: { [string]: string }

return Trade
