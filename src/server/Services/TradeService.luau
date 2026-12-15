--!strict
-- TradeService (docs/TRADING_SPEC.md): player to player trading. Flag `trading`, ships OFF. No coins, no Ledger kind.
-- The server owns the session. The client sends ids only ({ kind, id }); names, values and rules all come from the
-- server's own copy of each player's save. Nothing is ever held outside a session: offered things stay in their owner's
-- save and are only marked locked in memory (TradeLocks), so a crash, a leave or a shutdown loses nothing.
-- The commit (Trade.commit) re-checks everything and moves everything in one step with no yields. Both saves are
-- written right after, outside that step.
-- A feature that is off does nothing: start() returns before it connects a remote, makes a timer or sets an attribute.
-- Remotes (docs/REMOTES.md): TradeRequest, TradeReply, TradeOffer, TradeLock, TradeConfirm, TradeCancel (client to
-- server); TradeInvite, TradeState (server to client). The client creates the "Trade" prompt on other players itself
-- and only asks; every check below is server side.

local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Paint = require(ReplicatedStorage.Shared.Config.Paint)
local PartCatalog = require(ReplicatedStorage.Shared.Config.PartCatalog)
local Rolls = require(ReplicatedStorage.Shared.Config.Rolls)
local Settings = require(ReplicatedStorage.Shared.Config.Settings)
local Trade = require(ReplicatedStorage.Shared.Config.Trade)
local Vehicles = require(ReplicatedStorage.Shared.Config.Vehicles)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local Flags = require(script.Parent.Parent.Flags)
local ModerationService = require(script.Parent.ModerationService)
local RateLimit = require(script.Parent.Parent.Util.RateLimit)
local DataService = require(script.Parent.DataService)
local Items = require(script.Parent.Items)
local NotifyService = require(script.Parent.NotifyService)
local TradeLocks = require(script.Parent.TradeLocks)
local VehicleService = require(script.Parent.VehicleService)

local TradeService = {}

type Live = {
	session: Trade.Session,
	pa: Player,
	pb: Player,
	lastActive: number, -- os.clock()
}

type Invite = { id: string, from: Player, to: Player, expires: number }

local sessions: { [string]: Live } = {}
local inSession: { [Player]: Live } = {}
local invites: { [number]: Invite } = {} -- by the invited player's user id
local invitedBy: { [number]: Invite } = {} -- by the asking player's user id
local nextRequestAt: { [number]: number } = {} -- os.clock(): earliest next request, per player
local pending: { [Player]: boolean } = {} -- players whose save is being written after a commit

-- Moderation log of finished trades (both ids, things, time). No coins exist to log. Newest last, at most LOG_SIZE.
TradeService.log =
	{} :: { { a: number, b: number, gaveA: { string }, gaveB: { string }, at: number } }

local function newId(): string
	return HttpService:GenerateGUID(false)
end

local function toast(player: Player, key: string)
	NotifyService.send(player, Trade.REASONS[key] or "The trade could not go ahead.")
end

local function rootOf(player: Player): any
	local character = player.Character
	return character and character:FindFirstChild("HumanoidRootPart")
end

local function alive(player: Player): boolean
	local character = player.Character
	local humanoid: any = character and character:FindFirstChildOfClass("Humanoid")
	return humanoid ~= nil and humanoid.Health > 0
end

local function distance(a: Player, b: Player): number?
	local ra, rb = rootOf(a), rootOf(b)
	if not ra or not rb then
		return nil
	end
	local pa, pb = ra.Position, rb.Position
	local dx, dy, dz = pa.X - pb.X, pa.Y - pb.Y, pa.Z - pb.Z
	return math.sqrt(dx * dx + dy * dy + dz * dz)
end

-- ---- names (for the window only; the client never names anything) ----
local function paintName(defId: string): string
	local prizes: { Rolls.Prize } = Rolls.CRATES.Paint.items or {}
	for _, prize in prizes do
		if prize.id == defId then
			return prize.name .. " paint"
		end
	end
	return defId
end

local function nameOf(found: Trade.Resolved): string
	if found.kind == "item" then
		return paintName(found.ref.d)
	elseif found.kind == "part" then
		local part = found.ref
		local def = PartCatalog.byId[part.d]
		return string.format(
			"%s %s (%s)",
			PartCatalog.RARITY_NAMES[part.r] or "?",
			if def then def.name else part.d,
			PartCatalog.CONDITION_NAMES[part.c] or "?"
		)
	elseif found.kind == "skin" then
		return found.name .. " paint"
	end
	return found.name
end

local function row(found: Trade.Resolved): { kind: string, id: string, name: string }
	return { kind = found.kind, id = found.id, name = nameOf(found) }
end

-- Everything this player could put in a trade right now. Parts get their id here, the same one the auction house uses.
local function inventoryOf(data: any): { { kind: string, id: string, name: string } }
	local now = os.time()
	local out = {}
	local function add(found: Trade.Resolved?)
		if found and not Trade.refusal(data, found, now) then
			table.insert(out, row(found))
		end
	end
	for _, item in data.items do
		add(Trade.find(data, "item", item.i))
	end
	for _, part in data.stash do
		part.u = part.u or part.i or newId()
		add(Trade.find(data, "part", part.u))
	end
	for key in Trade.SKINS do
		add(Trade.find(data, "skin", key))
	end
	for id in Vehicles :: any do
		add(Trade.find(data, "vehicle", id))
	end
	return out
end

local function offerRows(
	data: any,
	offer: { Trade.Entry }
): { { kind: string, id: string, name: string } }
	local out = {}
	for _, entry in offer do
		local found = Trade.find(data, entry.kind, entry.id)
		if found then
			table.insert(out, row(found))
		end
	end
	return out
end

-- ---- sending state ----
local function send(player: Player, payload: any)
	Remotes.get("TradeState"):FireClient(player, payload)
end

local function pushState(live: Live)
	local s = live.session
	local da: any, db: any = DataService.get(live.pa), DataService.get(live.pb)
	if not da or not db then
		return
	end
	-- Seconds until Confirm works: the countdown follows the last change to an offer.
	local wait = math.max(0, s.changedAt + Trade.CONFIRM_DELAY - os.clock())
	local function view(me: Player, mine: any, theirs: any, a: boolean)
		local yours = if a then s.offerA else s.offerB
		local others = if a then s.offerB else s.offerA
		send(me, {
			open = true,
			id = s.id,
			version = s.version,
			wait = wait,
			you = {
				name = me.DisplayName,
				offer = offerRows(mine, yours),
				locked = if a then s.lockedA else s.lockedB,
				confirmed = if a then s.confirmA else s.confirmB,
			},
			them = {
				name = (if a then live.pb else live.pa).DisplayName,
				offer = offerRows(theirs, others),
				locked = if a then s.lockedB else s.lockedA,
				confirmed = if a then s.confirmB else s.confirmA,
			},
			inventory = inventoryOf(mine),
		})
	end
	view(live.pa, da, db, true)
	view(live.pb, db, da, false)
end

-- ---- ending a session ----
local function release(userId: number)
	TradeLocks.clear(userId)
	nextRequestAt[userId] = os.clock() + Trade.REQUEST_COOLDOWN
end

local function close(live: Live, state: string, reason: string?)
	local s = live.session
	s.state = state
	sessions[s.id] = nil
	if inSession[live.pa] == live then
		inSession[live.pa] = nil
	end
	if inSession[live.pb] == live then
		inSession[live.pb] = nil
	end
	release(s.a)
	release(s.b)
	for _, player in { live.pa, live.pb } do
		if player.Parent then
			send(player, { open = false, state = state })
			if reason then
				toast(player, reason)
			end
		end
	end
end

local function cancel(live: Live, reason: string?)
	if live.session.state == "open" then
		close(live, "cancelled", reason)
	end
end

-- After things left their owner: a paint or a vehicle the owner no longer has must come off the road.
local function settleGiver(player: Player, data: any)
	local index = Paint.activeIndex(data.unlocks)
	if index then
		local entry = Paint.COLORS[index]
		local gone = (entry.requiresDiscovery and not data.discoveries[entry.requiresDiscovery])
			or (entry.requiresItem and not Items.has(data, entry.requiresItem))
		if gone then
			VehicleService.clearPaint(player)
		end
	end
	local v = VehicleService.get(player)
	if v and v.vehicleId ~= "StarterPickup" and not Trade.ownsVehicle(data, v.vehicleId) then
		VehicleService.despawn(player)
	end
end

local function names(list: { Trade.Resolved }): { string }
	local out = {}
	for _, found in list do
		table.insert(out, found.kind .. ":" .. found.id)
	end
	return out
end

-- The one synchronous step: no yield sits between the checks and the moves inside Trade.commit.
local function commit(live: Live)
	local s = live.session
	local da: any, db: any = DataService.get(live.pa), DataService.get(live.pb)
	if not da or not db or not live.pa.Parent or not live.pb.Parent then
		cancel(live, "closed")
		return
	end
	local _, _, giveA, giveB = Trade.canCommit(da, db, s.offerA, s.offerB, os.time())
	local ok, why = Trade.commit(da, db, s.offerA, s.offerB, os.time())
	if not ok then
		cancel(live, why)
		return
	end
	local gaveA, gaveB = names(giveA), names(giveB)
	table.insert(
		TradeService.log,
		{ a = s.a, b = s.b, gaveA = gaveA, gaveB = gaveB, at = os.time() }
	)
	if #TradeService.log > Trade.LOG_SIZE then
		table.remove(TradeService.log, 1)
	end
	warn(
		string.format(
			"[Trade] %d gave {%s}; %d gave {%s}",
			s.a,
			table.concat(gaveA, ","),
			s.b,
			table.concat(gaveB, ",")
		)
	)
	s.state = "done"
	close(live, "done", nil)
	settleGiver(live.pa, da)
	settleGiver(live.pb, db)
	DataService.markDirty(live.pa)
	DataService.markDirty(live.pb)
	NotifyService.send(live.pa, "Trade complete!")
	NotifyService.send(live.pb, "Trade complete!")
	-- Saves are outside the step. A failed save leaves the profile dirty, so the autosave tries again.
	for _, player in { live.pa, live.pb } do
		if not pending[player] then
			pending[player] = true
			task.spawn(function()
				DataService.saveNow(player)
				pending[player] = nil
			end)
		end
	end
end

-- ---- requests ----
local function liveFor(player: Player, sessionId: unknown): Live?
	if typeof(sessionId) ~= "string" or #(sessionId :: string) > 64 then
		return nil
	end
	local live = sessions[sessionId :: string]
	if live and (live.pa == player or live.pb == player) and live.session.state == "open" then
		return live
	end
	return nil
end

local function sideOf(live: Live, player: Player): string
	return if live.pa == player then "a" else "b"
end

local function dropInvite(invite: Invite)
	if invites[invite.to.UserId] == invite then
		invites[invite.to.UserId] = nil
	end
	if invitedBy[invite.from.UserId] == invite then
		invitedBy[invite.from.UserId] = nil
	end
end

-- Why `player` cannot trade right now, or nil. Same checks for both sides of a request.
local function blocker(player: Player, data: any, now: number): string?
	if inSession[player] or invitedBy[player.UserId] or invites[player.UserId] then
		return "busy"
	end
	if (nextRequestAt[player.UserId] or 0) > os.clock() then
		return "wait"
	end
	if not data.tutorial.done.reach_tier1 then
		return "tutorial"
	end
	if not Trade.pastGate(data) then
		return "playtime"
	end
	if not Trade.underCap(data, now) then
		return "daily_cap"
	end
	return nil
end

function TradeService.request(player: Player, targetId: unknown)
	if not Flags.enabled("trading") then
		if Flags.killed("trading") then
			NotifyService.send(player, "Trading is switched off for now") -- C80
		end
		return
	end
	if typeof(targetId) ~= "number" or targetId ~= targetId or targetId % 1 ~= 0 then
		return
	end
	local target = Players:GetPlayerByUserId(targetId :: number)
	if not target or target == player then
		toast(player, "nobody")
		return
	end
	local mine: any, theirs: any = DataService.get(player), DataService.get(target)
	if not mine or not theirs then
		toast(player, "nobody")
		return
	end
	-- A player who turned trades off is invisible to requests; so is asking while your own are off.
	if
		Settings.get(target, "allowTrades") ~= true
		or Settings.get(player, "allowTrades") ~= true
	then
		toast(player, "nobody")
		return
	end
	if ModerationService.blocked(player, target) or ModerationService.hidden(player.UserId) then
		toast(player, "nobody")
		return
	end
	local now = os.time()
	local why = blocker(player, mine, now) or blocker(target, theirs, now)
	if why then
		toast(player, why)
		return
	end
	local gap = distance(player, target)
	if not gap or gap > Trade.RANGE or not alive(player) or not alive(target) then
		toast(player, "far")
		return
	end
	local invite: Invite =
		{ id = newId(), from = player, to = target, expires = os.clock() + Trade.REQUEST_SECONDS }
	invites[target.UserId] = invite
	invitedBy[player.UserId] = invite
	Remotes.get("TradeInvite"):FireClient(target, {
		id = invite.id,
		from = player.DisplayName,
		seconds = Trade.REQUEST_SECONDS,
	})
	task.delay(Trade.REQUEST_SECONDS, function()
		if invites[target.UserId] == invite then
			dropInvite(invite)
			nextRequestAt[player.UserId] = os.clock() + Trade.REQUEST_COOLDOWN
		end
	end)
end

function TradeService.reply(player: Player, requestId: unknown, accept: unknown)
	if not Flags.enabled("trading") then
		return
	end
	local invite = invites[player.UserId]
	if typeof(requestId) ~= "string" or not invite or invite.id ~= requestId then
		return
	end
	dropInvite(invite)
	local from = invite.from
	if accept ~= true or os.clock() > invite.expires then
		nextRequestAt[from.UserId] = os.clock() + Trade.REQUEST_COOLDOWN
		if from.Parent then
			NotifyService.send(from, "They said no.")
		end
		return
	end
	local mine: any, theirs: any = DataService.get(player), DataService.get(from)
	local gap = distance(player, from)
	if
		not mine
		or not theirs
		or not from.Parent
		or inSession[player]
		or inSession[from]
		or not gap
		or gap > Trade.RANGE
	then
		toast(player, "far")
		return
	end
	local live: Live = {
		session = Trade.newSession(newId(), from.UserId, player.UserId, os.clock()),
		pa = from,
		pb = player,
		lastActive = os.clock(),
	}
	sessions[live.session.id] = live
	inSession[from] = live
	inSession[player] = live
	pushState(live)
end

function TradeService.offer(player: Player, sessionId: unknown, items: unknown)
	local live = liveFor(player, sessionId)
	if not live then
		return
	end
	local data: any = DataService.get(player)
	if not data then
		return
	end
	local ok, why, clean = Trade.cleanOffer(items)
	if not ok then
		toast(player, why)
		pushState(live)
		return
	end
	local valid, reason, found = Trade.validateOffer(data, clean, os.time())
	if not valid then
		toast(player, reason)
		pushState(live)
		return
	end
	local side = sideOf(live, player)
	local _, _, _ = Trade.nextState(live.session, side, "offer", clean, os.clock())
	live.lastActive = os.clock()
	-- Offered things are frozen: a paint on the truck comes off, a vehicle on the road is put away.
	local keys = {}
	for _, thing in found do
		table.insert(keys, TradeLocks.key(thing.kind, thing.id))
		if thing.kind == "skin" then
			local index = Paint.activeIndex(data.unlocks)
			if index and Paint.COLORS[index].requiresDiscovery == thing.id then
				VehicleService.clearPaint(player)
			end
		elseif thing.kind == "vehicle" then
			local v = VehicleService.get(player)
			if v and v.vehicleId == thing.id then
				VehicleService.despawn(player)
			end
		end
	end
	TradeLocks.set(player.UserId, keys)
	pushState(live)
end

function TradeService.lock(player: Player, sessionId: unknown, on: unknown)
	local live = liveFor(player, sessionId)
	if not live or typeof(on) ~= "boolean" then
		return
	end
	live.lastActive = os.clock()
	if on then
		Trade.nextState(live.session, sideOf(live, player), "lock", nil, os.clock())
	else
		Trade.nextState(live.session, sideOf(live, player), "unlock", nil, os.clock())
	end
	pushState(live)
end

function TradeService.confirm(player: Player, sessionId: unknown, version: unknown)
	local live = liveFor(player, sessionId)
	if not live or typeof(version) ~= "number" then
		return
	end
	live.lastActive = os.clock()
	local ok, why, ready =
		Trade.nextState(live.session, sideOf(live, player), "confirm", version, os.clock())
	if not ok then
		toast(player, why)
		pushState(live)
		return
	end
	if ready then
		commit(live)
	else
		pushState(live)
	end
end

function TradeService.cancel(player: Player, sessionId: unknown)
	local live = liveFor(player, sessionId)
	if live then
		cancel(live, nil)
	end
end

-- Called when a player leaves: whatever they were in ends, and nothing was ever held outside their save.
function TradeService.onLeave(player: Player)
	local live = inSession[player]
	if live then
		cancel(live, "closed")
	end
	local asked = invitedBy[player.UserId]
	if asked then
		dropInvite(asked)
	end
	local got = invites[player.UserId]
	if got then
		dropInvite(got)
	end
	TradeLocks.clear(player.UserId)
	nextRequestAt[player.UserId] = nil
	pending[player] = nil
end

-- One pass of the watch: distance, death, idle. Exposed for tests.
function TradeService.watch()
	local now = os.clock()
	for _, live in sessions do
		if now - live.lastActive > Trade.IDLE_SECONDS then
			cancel(live, "closed")
		else
			local gap = distance(live.pa, live.pb)
			if not gap or gap > Trade.CANCEL_RANGE or not alive(live.pa) or not alive(live.pb) then
				cancel(live, "far")
			end
		end
	end
end

function TradeService.shutdown()
	for _, live in sessions do
		cancel(live, nil)
	end
end

-- Counts play time for the 1 hour gate. Whole minutes while the flag is on, so it only ever grows.
function TradeService.tickPlaytime(seconds: number)
	for _, player in Players:GetPlayers() do
		local data: any = DataService.get(player)
		if data then
			Trade.ensure(data).played += seconds
			DataService.markDirty(player)
		end
	end
end

function TradeService.start()
	if not Flags.enabled("trading") then
		return
	end
	ReplicatedStorage:SetAttribute("TradingEnabled", true) -- the client window and prompts wait for this
	local function wire(name: string, limitKey: string, handler: (Player, any, any) -> ())
		Remotes.get(name).OnServerEvent:Connect(function(player: Player, a: unknown, b: unknown)
			if not RateLimit.allow(player, limitKey) then
				return
			end
			handler(player, a, b)
		end)
	end
	wire("TradeRequest", "TradeRequest", function(player, targetId)
		TradeService.request(player, targetId)
	end)
	wire("TradeReply", "TradeReply", function(player, requestId, accept)
		TradeService.reply(player, requestId, accept)
	end)
	wire("TradeOffer", "TradeOffer", function(player, sessionId, items)
		TradeService.offer(player, sessionId, items)
	end)
	wire("TradeLock", "TradeLock", function(player, sessionId, on)
		TradeService.lock(player, sessionId, on)
	end)
	wire("TradeConfirm", "TradeConfirm", function(player, sessionId, version)
		TradeService.confirm(player, sessionId, version)
	end)
	wire("TradeCancel", "TradeCancel", function(player, sessionId)
		TradeService.cancel(player, sessionId)
	end)
	Players.PlayerRemoving:Connect(TradeService.onLeave)
	game:BindToClose(TradeService.shutdown)
	task.spawn(function()
		while true do
			task.wait(1)
			TradeService.watch()
		end
	end)
	task.spawn(function()
		while true do
			task.wait(60)
			TradeService.tickPlaytime(60)
		end
	end)
end

return TradeService
