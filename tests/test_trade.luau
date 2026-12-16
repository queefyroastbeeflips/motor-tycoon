-- Trade (docs/TRADING_SPEC.md): pure rules. No coins, no dupes, nothing moves unless everything checks out.
local load = newServer({}, nil)
local Trade = load("Trade")

local NOW = 1000000 -- any time; the daily cap uses its UTC day

local function player(extra)
	local data = {
		items = {},
		stash = {},
		discoveries = {},
		unlocks = {},
		trade = { day = 0, count = 0, played = Trade.PLAYTIME_GATE, cool = {}, acquired = {} },
	}
	for k, v in extra or {} do
		data[k] = v
	end
	return data
end

local function item(id, def)
	return { i = id, d = def or "paint_olive", at = 1, from = "roll:Paint" }
end

local function offer(...)
	local list = {}
	for _, pair in { ... } do
		table.insert(list, { kind = pair[1], id = pair[2] })
	end
	return list
end

local function ids(list)
	local out = {}
	for _, x in list do
		table.insert(out, x.i or x.u or x)
	end
	return out
end

-- ---- shape of an offer ----
local ok, why = Trade.cleanOffer({ { kind = "item", id = "a" }, { kind = "item", id = "a" } })
check(not ok and why == "duplicate", "the same thing twice is refused")
ok, why = Trade.cleanOffer({ { kind = "item", id = "a", coins = 5 } })
check(not ok and why == "no_coins", "a coins field on an entry is refused")
ok, why = Trade.cleanOffer({ { kind = "item", id = "a", Price = 5 } })
check(not ok and why == "no_coins", "a price field is refused too, in any case")
ok, why = Trade.cleanOffer({ coins = 100, { kind = "item", id = "a" } })
check(not ok and why == "no_coins", "a coins field on the offer is refused")
ok, why = Trade.cleanOffer({ { kind = "item", id = "a", bolts = 1 } })
check(not ok and why == "no_coins", "Gold Bolts are money too")
ok, why = Trade.cleanOffer("coins")
check(not ok, "not a table is refused")
ok, why = Trade.cleanOffer({ { kind = "gold", id = "a" } })
check(not ok and why == "bad_offer", "unknown kind refused")
ok, why = Trade.cleanOffer({ { kind = "item", id = 5 } })
check(not ok, "ids must be strings")
ok, why = Trade.cleanOffer({ { kind = "item", id = string.rep("x", 65) } })
check(not ok, "ids over 64 characters refused")
local nine = {}
for i = 1, 9 do
	table.insert(nine, { kind = "item", id = "i" .. i })
end
ok, why = Trade.cleanOffer(nine)
check(not ok and why == "too_many", "more than 8 per side refused")
table.remove(nine)
ok, why = Trade.cleanOffer(nine)
check(ok, "exactly 8 is fine")
local clean
ok, why, clean = Trade.cleanOffer({ { kind = "item", id = "a", name = "Free Car", value = 99999 } })
check(
	ok and #clean == 1 and clean[1].name == nil and clean[1].value == nil,
	"unknown fields are dropped"
)

-- ---- ownership ----
local a = player({ items = { item("i1"), item("i2") } })
ok, why = Trade.validateOffer(a, offer({ "item", "i1" }), NOW)
check(ok, "own item can be offered")
ok, why = Trade.validateOffer(a, offer({ "item", "nope" }), NOW)
check(not ok and why == "not_owned", "an item you do not own is refused")
ok, why = Trade.validateOffer(a, offer({ "skin", "rush_orange" }), NOW)
check(not ok and why == "not_owned", "a skin you do not own is refused")
ok, why = Trade.validateOffer(a, offer({ "vehicle", "HeavyPickup" }), NOW)
check(not ok and why == "not_owned", "a vehicle you do not own is refused")
ok, why = Trade.validateOffer(a, offer({ "vehicle", "NoSuchCar" }), NOW)
check(not ok and why == "not_owned", "an unknown vehicle is refused")

local bound = item("b1")
bound.bound = true
local c = player({ items = { bound } })
ok, why = Trade.validateOffer(c, offer({ "item", "b1" }), NOW)
check(not ok and why == "bound", "bound items cannot be traded")

-- ---- a plain swap ----
local giver = player({
	items = { item("i1"), item("i2") },
	stash = { { d = "Alternator", r = 1, c = 1, v = 10, u = "p1" } },
})
local taker = player({ items = { item("j1", "paint_candy") } })
ok, why = Trade.commit(
	giver,
	taker,
	offer({ "item", "i1" }, { "part", "p1" }),
	offer({ "item", "j1" }),
	NOW
)
check(ok, "swap commits: " .. tostring(why))
check(#giver.items == 2 and giver.items[2].i == "j1", "giver got j1 and kept i2")
check(#taker.items == 1 and taker.items[1].i == "i1", "taker swapped j1 for i1")
check(
	#giver.stash == 0 and #taker.stash == 1 and taker.stash[1].u == "p1",
	"the part moved with its id"
)
check(Trade.tradesToday(giver, NOW) == 1 and Trade.tradesToday(taker, NOW) == 1, "both counted")
check(#ids(giver.items) + #ids(taker.items) == 3, "nothing created or lost")

-- double commit is idempotent: the things are gone, so the second try changes nothing
ok, why = Trade.commit(
	giver,
	taker,
	offer({ "item", "i1" }, { "part", "p1" }),
	offer({ "item", "j1" }),
	NOW
)
check(not ok and why == "not_owned", "committing the same trade twice refuses")
check(#giver.items == 2 and #taker.items == 1, "double commit moved nothing")
check(Trade.tradesToday(giver, NOW) == 1, "double commit did not count twice")

-- a dupe attempt: offering one item to two sessions, only the first can win
local d1, d2, d3 = player({ items = { item("x1") } }), player(), player()
ok = Trade.commit(d1, d2, offer({ "item", "x1" }), {}, NOW)
check(ok, "first trade of x1 goes through")
ok, why = Trade.commit(d1, d3, offer({ "item", "x1" }), {}, NOW)
check(not ok and why == "not_owned", "the same item cannot go to a second player")
check(#d2.items == 1 and #d3.items == 0 and #d1.items == 0, "exactly one copy exists")

-- ---- failures move nothing ----
local f1 = player({ items = { item("f1") } })
local f2 = player({ items = { item("g1") } })
ok, why = Trade.commit(f1, f2, offer({ "item", "f1" }), offer({ "item", "missing" }), NOW)
check(not ok and why == "not_owned", "one bad entry fails the whole trade")
check(#f1.items == 1 and f1.items[1].i == "f1" and #f2.items == 1, "nothing moved on failure")

ok, why = Trade.commit(f1, f1, offer({ "item", "f1" }), {}, NOW)
check(not ok and why == "same_player", "no trading with yourself")
ok, why = Trade.commit(f1, f2, {}, {}, NOW)
check(not ok and why == "empty", "an empty trade is refused")

-- ---- room ----
local full = player({ items = {} })
for i = 1, Trade.ITEM_CAP do
	table.insert(full.items, item("full" .. i))
end
local sender = player({ items = { item("s1") } })
ok, why = Trade.commit(sender, full, offer({ "item", "s1" }), {}, NOW)
check(not ok and why == "no_room_items", "a full item list cannot receive")
check(#full.items == Trade.ITEM_CAP and #sender.items == 1, "nothing moved when full")
ok, why = Trade.commit(sender, full, offer({ "item", "s1" }), offer({ "item", "full1" }), NOW)
check(ok, "a swap that frees a slot fits: " .. tostring(why))
local fullStash = player()
for i = 1, Trade.PART_CAP do
	table.insert(fullStash.stash, { d = "x", r = 1, c = 1, v = 1, u = "q" .. i })
end
local partGiver = player({ stash = { { d = "y", r = 1, c = 1, v = 1, u = "pp" } } })
ok, why = Trade.commit(partGiver, fullStash, offer({ "part", "pp" }), {}, NOW)
check(not ok and why == "no_room_parts", "a full stash cannot receive")

-- ---- gate, gifts and the daily cap ----
local fresh = player()
fresh.trade.played = 60
local old = player({ items = { item("o1") } })
ok, why = Trade.commit(old, fresh, offer({ "item", "o1" }), {}, NOW)
check(not ok and why == "playtime", "a fresh account cannot receive a gift")
ok, why = Trade.commit(fresh, old, {}, offer({ "item", "o1" }), NOW)
check(not ok and why == "playtime", "and cannot trade at all")
local gifted = player()
ok, why = Trade.commit(old, gifted, offer({ "item", "o1" }), {}, NOW)
check(ok, "a gift between two players past the gate is allowed: " .. tostring(why))

local busy = player()
local mate = player()
for i = 1, Trade.DAILY_CAP do
	table.insert(busy.items, item("c" .. i))
	local fine = Trade.commit(busy, mate, offer({ "item", "c" .. i }), {}, NOW)
	check(fine, "trade " .. i .. " under the cap")
end
table.insert(busy.items, item("c21"))
ok, why = Trade.commit(busy, mate, offer({ "item", "c21" }), {}, NOW)
check(not ok and why == "daily_cap", "the 21st trade in a day is refused")
ok, why = Trade.commit(busy, mate, offer({ "item", "c21" }), {}, NOW + 86400)
check(ok, "the next day it works again")
check(Trade.tradesToday(busy, NOW + 86400) == 1, "the count restarted")

-- ---- skins ----
local sk1 = player({ discoveries = { rush_orange = true } })
local sk2 = player()
ok, why = Trade.commit(sk1, sk2, offer({ "skin", "rush_orange" }), {}, NOW)
check(ok, "an earned skin trades: " .. tostring(why))
check(
	sk1.discoveries.rush_orange == nil and sk2.discoveries.rush_orange == true,
	"the unlock moved"
)
local sk3 = player({ discoveries = { rush_orange = true } })
ok, why = Trade.commit(sk3, sk2, offer({ "skin", "rush_orange" }), {}, NOW)
check(not ok and why == "has_skin", "one copy per skin per player")
check(sk3.discoveries.rush_orange == true, "refused skin stays with the giver")
ok, why = Trade.commit(sk2, sk3, offer({ "skin", "rush_orange" }), {}, NOW + 10)
check(not ok and (why == "cooldown" or why == "has_skin"), "a skin cannot go straight back")
local sk4 = player()
ok, why = Trade.commit(sk2, sk4, offer({ "skin", "rush_orange" }), {}, NOW + 10)
check(not ok and why == "cooldown", "trade-back cooldown holds for 10 minutes")
ok, why = Trade.commit(sk2, sk4, offer({ "skin", "rush_orange" }), {}, NOW + Trade.TRADE_BACK + 1)
check(ok, "after the cooldown it can move on")
local launch = player({ discoveries = { code_LAUNCH = true, codex_BuriedCadillac = true } })
ok, why = Trade.validateOffer(launch, offer({ "skin", "code_LAUNCH" }), NOW)
check(not ok and why == "not_owned", "code-only skins stay bound")
ok, why = Trade.validateOffer(launch, offer({ "skin", "codex_BuriedCadillac" }), NOW)
check(not ok, "the Codex paint cannot be traded away")

-- ---- vehicles ----
local v1 = player({ unlocks = { owned_HeavyPickup = true, pick_HeavyPickup = true } })
local v2 = player()
ok, why = Trade.validateOffer(v1, offer({ "vehicle", "StarterPickup" }), NOW)
check(not ok and why == "bound", "the starter vehicle is bound")
ok, why = Trade.commit(v1, v2, offer({ "vehicle", "HeavyPickup" }), {}, NOW)
check(ok, "a bought vehicle trades: " .. tostring(why))
check(
	v1.unlocks.owned_HeavyPickup == nil and v1.unlocks.pick_HeavyPickup == nil,
	"giver lost it and its pick"
)
check(v2.unlocks.owned_HeavyPickup == true, "receiver owns it")
local v3 = player()
ok, why = Trade.commit(v2, v3, offer({ "vehicle", "HeavyPickup" }), {}, NOW + 5)
check(not ok and why == "cooldown", "a traded vehicle cannot be traded again for 10 minutes")
local v4 = player({ unlocks = { owned_HeavyPickup = true } })
local v5 = player({ unlocks = { owned_HeavyPickup = true } })
ok, why = Trade.commit(v4, v5, offer({ "vehicle", "HeavyPickup" }), {}, NOW)
check(not ok and why == "has_vehicle", "cannot receive a vehicle you already own")
local held = player({ unlocks = { owned_HeavyPickup = true } })
held.trade.acquired.HeavyPickup = NOW - 3600
ok, why = Trade.validateOffer(held, offer({ "vehicle", "HeavyPickup" }), NOW)
check(not ok and why == "hold", "a vehicle bought for Robux waits 7 days")
ok = Trade.validateOffer(held, offer({ "vehicle", "HeavyPickup" }), NOW + Trade.ROBUX_HOLD)
check(ok, "after the hold it can be offered")
local last = player({ unlocks = { owned_UtilityTrailer = true } })
ok, why = Trade.validateOffer(last, offer({ "vehicle", "UtilityTrailer" }), NOW)
check(ok, "a trailer is not a driveable vehicle, so it is fine to trade")

-- ---- the session ----
local s = Trade.newSession("s1", 1, 2, 100)
ok, why = Trade.nextState(s, "a", "offer", offer({ "item", "i1" }), 100)
check(ok and s.version == 2, "an offer bumps the version")
Trade.nextState(s, "a", "lock", nil, 101)
Trade.nextState(s, "b", "lock", nil, 101)
ok, why = Trade.nextState(s, "a", "confirm", s.version, 102)
check(not ok and why == "too_soon", "confirm waits 3 seconds after a change")
ok, why = Trade.nextState(s, "a", "confirm", s.version - 1, 110)
check(not ok and why == "version", "a stale version cannot confirm")
ok, why = Trade.nextState(s, "a", "confirm", s.version, 110)
check(ok and why == "confirmed" and s.confirmA, "a confirms")
local _, _, ready = Trade.nextState(s, "b", "confirm", s.version, 110)
check(ready == true, "both confirmed: ready to commit")

-- a change resets everything
Trade.nextState(s, "b", "offer", offer({ "item", "j1" }), 111)
check(
	not s.lockedA and not s.lockedB and not s.confirmA and not s.confirmB,
	"a change clears locks and confirms"
)
ok, why = Trade.nextState(s, "a", "confirm", s.version, 120)
check(not ok and why == "not_locked", "cannot confirm before both lock")
Trade.nextState(s, "a", "unlock", nil, 121)
check(s.version == 4, "unlock counts as a change")

-- cancel: nothing was ever moved, so nothing can be lost
local x1, x2 = player({ items = { item("k1") } }), player({ items = { item("k2") } })
local cs = Trade.newSession("s2", 1, 2, 0)
Trade.nextState(cs, "a", "offer", offer({ "item", "k1" }), 0)
Trade.nextState(cs, "b", "offer", offer({ "item", "k2" }), 0)
Trade.nextState(cs, "a", "cancel", nil, 5)
check(cs.state == "cancelled", "cancelled")
check(
	#x1.items == 1 and x1.items[1].i == "k1" and #x2.items == 1 and x2.items[1].i == "k2",
	"cancel loses nothing"
)
ok, why = Trade.nextState(cs, "b", "lock", nil, 6)
check(not ok and why == "closed", "a closed session takes no more steps")
ok, why = Trade.nextState(s, "c", "lock", nil, 1)
check(not ok, "a stranger side is refused")
check(
	Trade.sideOf(s, 1) == "a" and Trade.sideOf(s, 2) == "b" and Trade.sideOf(s, 3) == nil,
	"sides"
)
for _, reason in { "no_coins", "bound", "version", "daily_cap" } do
	check(Trade.REASONS[reason] ~= nil, reason .. " has toast text")
end
