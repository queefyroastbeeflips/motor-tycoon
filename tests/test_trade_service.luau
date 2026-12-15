-- TradeService (docs/TRADING_SPEC.md): the server owns the session; ids only; no coins; nothing moves unless both confirm.
local flag = true
local datas, byId = {}, {}
local toasts, fired, painted, despawned = {}, {}, {}, {}
local ids = 0
local vehicleOut = {} -- player -> vehicle id on the road

local load = newServer({
	Flags = {
		enabled = function()
			return flag
		end,
		killed = function()
			return false
		end,
	},
	DataService = {
		get = function(p)
			return datas[p]
		end,
		markDirty = function() end,
		saveNow = function()
			return true
		end,
	},
	NotifyService = {
		send = function(p, text)
			table.insert(toasts, { p, text })
		end,
	},
	VehicleService = {
		get = function(p)
			return vehicleOut[p] and { vehicleId = vehicleOut[p] } or nil
		end,
		despawn = function(p)
			table.insert(despawned, p)
			vehicleOut[p] = nil
		end,
		clearPaint = function(p)
			table.insert(painted, p)
		end,
	},
	RateLimit = {
		allow = function()
			return true
		end,
	},
	Remotes = {
		get = function(name)
			return {
				FireClient = function(_, p, payload)
					table.insert(fired, { name = name, to = p, payload = payload })
				end,
				OnServerEvent = { Connect = function() end },
			}
		end,
	},
}, {
	HttpService = {
		GenerateGUID = function()
			ids += 1
			return "id" .. ids
		end,
	},
	Players = {
		GetPlayerByUserId = function(_, id)
			return byId[id]
		end,
		GetPlayers = function()
			local list = {}
			for _, p in byId do
				table.insert(list, p)
			end
			return list
		end,
		PlayerRemoving = { Connect = function() end },
	},
})
local Trade = load("Trade")
local Service = load("TradeService")
local Locks = load("TradeLocks")
local Auction = load("AuctionService")
Trade.CONFIRM_DELAY = 0 -- the 3 second wait is tested in test_trade

local nextUser = 0
local function newPlayer(x)
	nextUser += 1
	local pos = { X = x or 0, Y = 0, Z = 0 }
	local p
	p = {
		UserId = nextUser,
		DisplayName = "P" .. nextUser,
		Parent = true,
		GetAttribute = function()
			return nil
		end,
		Character = {
			FindFirstChild = function(_, name)
				if name == "HumanoidRootPart" then
					return { Position = pos }
				end
				return nil
			end,
			FindFirstChildOfClass = function()
				return { Health = 100 }
			end,
		},
		pos = pos,
	}
	byId[p.UserId] = p
	datas[p] = {
		items = {},
		stash = {},
		discoveries = {},
		unlocks = {},
		listings = {},
		tutorial = { done = { reach_tier1 = true } },
		trade = { day = 0, count = 0, played = Trade.PLAYTIME_GATE, cool = {}, acquired = {} },
	}
	return p
end

local function item(id)
	return { i = id, d = "paint_olive", at = 1, from = "roll:Paint" }
end

local function lastState(p)
	for i = #fired, 1, -1 do
		if fired[i].name == "TradeState" and fired[i].to == p then
			return fired[i].payload
		end
	end
	return nil
end

local function lastInvite(p)
	for i = #fired, 1, -1 do
		if fired[i].name == "TradeInvite" and fired[i].to == p then
			return fired[i].payload
		end
	end
	return nil
end

local function open(a, b)
	Service.request(a, b.UserId)
	local invite = lastInvite(b)
	check(invite ~= nil, "the invited player got an invite")
	Service.reply(b, invite.id, true)
	return lastState(a).id
end

local function reset()
	fired, toasts, painted, despawned = {}, {}, {}, {}
	for p in datas do
		datas[p] = nil
	end
	byId = {}
	Service.shutdown()
end

-- ---- flag off does nothing ----
flag = false
local a, b = newPlayer(), newPlayer()
Service.request(a, b.UserId)
check(#fired == 0, "flag off: no invite")
Service.start()
check(#fired == 0, "flag off: start() connects and sends nothing")
flag = true

-- ---- invite rules ----
reset()
a, b = newPlayer(), newPlayer()
Service.request(a, "x")
Service.request(a, a.UserId)
check(lastInvite(b) == nil, "a bad target or yourself makes no invite")
datas[b].trade.played = 60
Service.request(a, b.UserId)
check(
	lastInvite(b) == nil and toasts[#toasts][2] == Trade.REASONS.playtime,
	"a player under the playtime gate cannot be asked"
)
reset()
a, b = newPlayer(), newPlayer()
b.pos.X = 100
Service.request(a, b.UserId)
check(lastInvite(b) == nil, "more than 40 studs away: no invite")
reset()
a, b = newPlayer(), newPlayer()
datas[b].tutorial.done = {}
Service.request(a, b.UserId)
check(lastInvite(b) == nil, "the tutorial must be done")
reset()
a, b = newPlayer(), newPlayer()
b.GetAttribute = function(_, name)
	if name == "Setting_allowTrades" then
		return false
	end
	return nil
end
Service.request(a, b.UserId)
check(lastInvite(b) == nil, "allowTrades off: invisible to requests")
reset()
a, b = newPlayer(), newPlayer()
Service.request(a, b.UserId)
Service.request(a, b.UserId)
local invites = 0
for _, f in fired do
	if f.name == "TradeInvite" then
		invites += 1
	end
end
check(invites == 1, "a second request while one is open is refused")

-- ---- a full trade ----
reset()
a, b = newPlayer(), newPlayer()
datas[a].items = { item("a1"), item("a2") }
datas[b].items = { item("b1") }
local sid = open(a, b)
local state = lastState(a)
check(
	state.version == 1 and #state.inventory == 2,
	"the window shows only your own things: " .. #state.inventory
)
check(#lastState(b).inventory == 1, "the other side sees theirs")

Service.offer(a, sid, { { kind = "item", id = "a1" } })
check(Locks.has(a.UserId, "item", "a1"), "an offered item is locked")
local sold = Auction.list(a, "item", "a1", 100)
check(sold == false, "a locked item cannot go to auction")
Service.offer(b, sid, { { kind = "item", id = "b1" } })
state = lastState(a)
check(state.them.offer[1].id == "b1", "each side sees the other's offer")
check(state.version == 3, "every change bumps the version")
Service.lock(a, sid, true)
Service.lock(b, sid, true)
Service.confirm(a, sid, state.version - 1)
check(not lastState(a).you.confirmed, "a wrong version cannot confirm")
Service.confirm(a, sid, lastState(a).version)
check(#datas[a].items == 2 and #datas[b].items == 1, "nothing moves with one confirm")
Service.confirm(b, sid, lastState(a).version)
check(#datas[a].items == 2 and datas[a].items[2].i == "b1", "a got b1 and kept a2")
check(#datas[b].items == 1 and datas[b].items[1].i == "a1", "b got a1")
check(Locks.count(a.UserId) == 0 and Locks.count(b.UserId) == 0, "locks are cleared after a trade")
check(lastState(a).open == false, "the window closes")
check(#Service.log == 1, "the trade was logged for moderation")
check(not Service.log[1].coins, "there is no coins field to log")
Service.confirm(b, sid, 3)
check(#datas[b].items == 1, "confirming a finished trade again does nothing")

-- ---- coins are refused and nothing changes ----
reset()
a, b = newPlayer(), newPlayer()
datas[a].items = { item("a1") }
sid = open(a, b)
local before = lastState(a).version
Service.offer(a, sid, { { kind = "item", id = "a1", coins = 500 } })
check(
	lastState(a).version == before and Locks.count(a.UserId) == 0,
	"a coins field changes nothing"
)
Service.offer(a, sid, { coins = 500, { kind = "item", id = "a1" } })
check(
	lastState(a).version == before and Locks.count(a.UserId) == 0,
	"a coins field on the list changes nothing"
)
Service.offer(a, sid, { { kind = "item", id = "nope" } })
check(Locks.count(a.UserId) == 0, "an item you do not own is not locked")

-- ---- a changed offer resets confirms ----
datas[b].items = { item("b1") }
Service.offer(a, sid, { { kind = "item", id = "a1" } })
Service.lock(a, sid, true)
Service.lock(b, sid, true)
Service.confirm(a, sid, lastState(a).version)
check(lastState(a).you.confirmed, "a confirmed")
Service.offer(b, sid, { { kind = "item", id = "b1" } })
state = lastState(a)
check(
	not state.you.confirmed and not state.you.locked and not state.them.locked,
	"a change clears locks and confirms"
)

-- ---- cancel, leaving, distance, a stranger ----
Service.cancel(b, sid)
check(
	Locks.count(a.UserId) == 0 and #datas[a].items == 1 and #datas[b].items == 1,
	"cancel loses nothing"
)
check(lastState(a).open == false, "cancel closes the window")
local c = newPlayer()
Service.offer(c, sid, { { kind = "item", id = "a1" } })
check(Locks.count(c.UserId) == 0, "a stranger cannot touch a session")

reset()
a, b = newPlayer(), newPlayer()
sid = open(a, b)
b.pos.X = 61
Service.watch()
check(lastState(a).open == false, "past 60 studs the trade ends")
reset()
a, b = newPlayer(), newPlayer()
datas[a].items = { item("a1") }
sid = open(a, b)
Service.offer(a, sid, { { kind = "item", id = "a1" } })
Service.onLeave(b)
check(
	lastState(a).open == false and Locks.count(a.UserId) == 0,
	"a leave cancels and frees the lock"
)
check(#datas[a].items == 1, "and nothing was lost")
reset()
a, b = newPlayer(), newPlayer()
sid = open(a, b)
a.Character.FindFirstChildOfClass = function()
	return { Health = 0 }
end
Service.watch()
check(lastState(b).open == false, "a death ends the trade")
reset()
a, b = newPlayer(), newPlayer()
sid = open(a, b)
Service.shutdown()
check(lastState(a).open == false, "a shutdown cancels every session")

-- ---- skins and vehicles ----
reset()
a, b = newPlayer(), newPlayer()
datas[a].discoveries.rush_orange = true
datas[a].unlocks.paint_8 = true
datas[a].unlocks.owned_HeavyPickup = true
vehicleOut[a] = "HeavyPickup"
sid = open(a, b)
Service.offer(
	a,
	sid,
	{ { kind = "skin", id = "rush_orange" }, { kind = "vehicle", id = "HeavyPickup" } }
)
check(
	#painted == 1 and #despawned == 1,
	"an offered skin comes off the truck and an offered vehicle is put away"
)
check(
	Locks.has(a.UserId, "vehicle", "HeavyPickup") and Locks.has(a.UserId, "skin", "rush_orange"),
	"both are locked"
)
Service.offer(b, sid, {})
Service.lock(a, sid, true)
Service.lock(b, sid, true)
Service.confirm(a, sid, lastState(a).version)
Service.confirm(b, sid, lastState(a).version)
check(
	datas[b].discoveries.rush_orange == true and datas[a].discoveries.rush_orange == nil,
	"the skin moved"
)
check(
	datas[b].unlocks.owned_HeavyPickup == true and datas[a].unlocks.owned_HeavyPickup == nil,
	"the vehicle moved"
)
check(datas[b].trade.count == 1 and datas[a].trade.count == 1, "both counted toward the daily cap")

-- the starter vehicle never moves
reset()
a, b = newPlayer(), newPlayer()
sid = open(a, b)
Service.offer(a, sid, { { kind = "vehicle", id = "StarterPickup" } })
check(Locks.count(a.UserId) == 0, "the starter vehicle cannot be offered")

-- a full inventory cancels the commit and nothing moves
reset()
a, b = newPlayer(), newPlayer()
datas[a].items = { item("a1") }
for i = 1, Trade.ITEM_CAP do
	table.insert(datas[b].items, item("f" .. i))
end
sid = open(a, b)
Service.offer(a, sid, { { kind = "item", id = "a1" } })
Service.lock(a, sid, true)
Service.lock(b, sid, true)
Service.confirm(a, sid, lastState(a).version)
Service.confirm(b, sid, lastState(a).version)
check(#datas[a].items == 1 and #datas[b].items == Trade.ITEM_CAP, "a full inventory: nothing moved")
check(lastState(a).open == false, "and the session closed")

-- ---- C4 safety: duplication and double-accept races ----
local function countItem(id)
	local n = 0
	for p, d in datas do
		for _, it in d.items do
			if it.i == id then
				n += 1
			end
		end
	end
	return n
end
local function finish(x, y, session)
	Service.lock(x, session, true)
	Service.lock(y, session, true)
	local v = lastState(x).version
	Service.confirm(x, session, v)
	Service.confirm(y, session, v)
end

-- the same item cannot sit in two sessions (one player, two partners)
reset()
a, b = newPlayer(), newPlayer()
local c2 = newPlayer()
datas[a].items = { item("dup1") }
sid = open(a, b)
Service.offer(a, sid, { { kind = "item", id = "dup1" } })
Service.request(a, c2.UserId)
check(lastInvite(c2) == nil, "a player already in a trade cannot open a second one")
check(Locks.has(a.UserId, "item", "dup1"), "the offered item stays locked")

-- a double confirm and a replayed confirm move the item once
reset()
a, b = newPlayer(), newPlayer()
datas[a].items = { item("once") }
sid = open(a, b)
Service.offer(a, sid, { { kind = "item", id = "once" } })
finish(a, b, sid)
Service.confirm(a, sid, 99)
Service.confirm(b, sid, 99)
finish(a, b, sid)
check(
	countItem("once") == 1 and #datas[b].items == 1 and #datas[a].items == 0,
	"a replayed confirm cannot copy the item"
)

-- the item is offered then removed from the save before confirm (sold, listed): the trade cannot hand out a ghost
reset()
a, b = newPlayer(), newPlayer()
datas[a].items = { item("ghost") }
sid = open(a, b)
Service.offer(a, sid, { { kind = "item", id = "ghost" } })
datas[a].items = {}
finish(a, b, sid)
check(
	countItem("ghost") == 0 and #datas[b].items == 0,
	"an item that left the save before confirm is not created for the other side"
)

-- leaving after one confirm and before the other: nothing moves, nothing is duplicated, locks free
reset()
a, b = newPlayer(), newPlayer()
datas[a].items = { item("mid") }
sid = open(a, b)
Service.offer(a, sid, { { kind = "item", id = "mid" } })
Service.lock(a, sid, true)
Service.lock(b, sid, true)
Service.confirm(a, sid, lastState(a).version)
Service.onLeave(b)
check(
	countItem("mid") == 1 and #datas[a].items == 1 and Locks.count(a.UserId) == 0,
	"a leave mid-confirm keeps one copy with the owner"
)

-- cancel arrives between the first and second confirm: no settlement, one copy, locks freed, late confirm is inert
reset()
a, b = newPlayer(), newPlayer()
datas[a].items = { item("cx") }
sid = open(a, b)
Service.offer(a, sid, { { kind = "item", id = "cx" } })
Service.lock(a, sid, true)
Service.lock(b, sid, true)
local vcx = lastState(a).version
Service.confirm(a, sid, vcx)
Service.cancel(b, sid)
Service.confirm(b, sid, vcx)
Service.confirm(a, sid, vcx)
check(
	countItem("cx") == 1 and #datas[a].items == 1 and #datas[b].items == 0,
	"cancel between confirms: the item stays with its owner"
)
check(Locks.count(a.UserId) == 0, "cancel between confirms frees the locks")

-- both accept and a cancel lands after settlement: still exactly one settlement
reset()
a, b = newPlayer(), newPlayer()
datas[a].items = { item("late") }
sid = open(a, b)
Service.offer(a, sid, { { kind = "item", id = "late" } })
finish(a, b, sid)
Service.cancel(a, sid)
Service.cancel(b, sid)
finish(a, b, sid)
check(
	countItem("late") == 1 and #datas[b].items == 1 and #datas[a].items == 0,
	"a cancel after settlement cannot undo or repeat it"
)
