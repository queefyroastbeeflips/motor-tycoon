-- DataService.migrate (claude C46): old save shapes reach the current version without losing cash, trucks or machines.
local load = newServer({}, nil)
local DS = load("DataService")
local Types = load("Types")

local function old(v: number): any
	return {
		schemaVersion = v,
		money = 12345,
		plot = { placed = { { id = "Crusher", cell = 1 }, { id = "Crusher", cell = 2 } } },
	}
end

for _, v in { 1, 3, 5, 8, 12 } do
	local m = DS.migrate(old(v))
	check(m.schemaVersion == Types.SCHEMA_VERSION, "v" .. v .. " reaches current version")
	check(m.money == 12345, "v" .. v .. " keeps cash")
	check(#m.plot.placed == 2, "v" .. v .. " keeps machines")
	check(
		m.plot.placed[1].uid ~= nil and m.plot.placed[1].uid ~= m.plot.placed[2].uid,
		"v" .. v .. " machines get distinct uids"
	)
	check(m.permissions ~= nil and #m.permissions.allow == 0, "v" .. v .. " gets permission lists")
	check(m.plot.pieces ~= nil and m.plot.pieceParts ~= nil, "v" .. v .. " gets building tables")
	for k in Types.defaultPlayerData() do
		check(m[k] ~= nil, "v" .. v .. " has field " .. k)
	end
end

local a = DS.migrate(old(5))
local uid = a.plot.placed[1].uid
local b = DS.migrate(a)
check(b.plot.placed[1].uid == uid and b.money == 12345, "migrating twice changes nothing")

local withTruck: any = old(6)
withTruck.vehicles = { Pickup = true }
withTruck.unlocks = { SomePart = true }
local m = DS.migrate(withTruck)
check(
	(m :: any).vehicles.Pickup == true and m.unlocks.SomePart == true,
	"owned trucks and unlocks survive"
)

-- C108: schema v17 wear field. Old saves get an empty table; bad stored values are dropped or clamped.
local w16 = DS.migrate({ schemaVersion = 16, money = 7, plot = { placed = {} } })
check(
	type(w16.wear) == "table" and next(w16.wear) == nil and w16.schemaVersion == 17,
	"v16 gets empty wear"
)
local wbad = DS.migrate({
	schemaVersion = 16,
	money = 7,
	plot = { placed = {} },
	wear = { a = 0.4, b = 5, c = -2, d = "x", e = 0 / 0 },
})
check(wbad.wear.a == 0.4 and wbad.wear.b == 1 and wbad.wear.c == 0, "wear clamped to 0..1")
check(wbad.wear.d == nil and wbad.wear.e == nil, "non-number wear dropped")
local wsame =
	DS.migrate({ schemaVersion = 17, money = 7, plot = { placed = {} }, wear = { a = 0.25 } })
check(wsame.wear.a == 0.25, "v17 wear round trips")

-- C119: Season 1 stats fields. Defaults exist (stats table), junk is dropped, good values round trip, no version bump.
local SP = load("SeasonPass")
local good: any = {
	passXp = 1200,
	passEarned = 900,
	passPremium = 0,
	crew = 2,
	crewAt = 1700000000,
	crewStore = 40,
}
good.quest_a = -1
good.quest_b = 100003
good.skillrank_salvage = 3
good.passClaim_free_1 = 1
good.salvageDismantled = 5
local s1 = DS.migrate({ schemaVersion = 17, money = 1, plot = { placed = {} }, stats = good })
check(
	s1.stats.passXp == 1200 and s1.stats.crewStore == 40 and s1.stats.quest_a == -1,
	"good season 1 stats survive"
)
check(
	s1.stats.passClaim_free_1 == 1 and s1.stats.skillrank_salvage == 3,
	"claims and ranks survive"
)
check(
	s1.schemaVersion == Types.SCHEMA_VERSION and Types.SCHEMA_VERSION == 17,
	"no version bump for stats fields"
)
local junk: any = {
	passXp = "lots",
	crew = -4,
	crewAt = 0 / 0,
	passEarned = math.huge,
	quest_x = true,
	skillrank_a = -2,
}
local s2 = DS.migrate({ schemaVersion = 17, money = 1, plot = { placed = {} }, stats = junk })
check(
	s2.stats.passXp == nil and s2.stats.crewAt == nil and s2.stats.passEarned == nil,
	"non-numbers dropped"
)
check(
	s2.stats.crew == 0 and s2.stats.skillrank_a == 0 and s2.stats.quest_x == nil,
	"negatives floored, bool dropped"
)
local s3 = DS.migrate({ schemaVersion = 16, money = 1, plot = { placed = {} } })
check(type(s3.stats) == "table" and s3.stats.totalEarned == 0, "old save gets default stats")
local again =
	DS.migrate(DS.migrate({ schemaVersion = 17, money = 1, plot = { placed = {} }, stats = good }))
check(again.stats.passXp == 1200 and again.stats.quest_a == -1, "migrating twice changes nothing")
-- size budget: a maxed profile (every pass claim both tracks, 8 quests, 4 ranks, crew) stays tiny
local big: any = {}
for l = 1, SP.MAX_LEVEL do
	big["passClaim_free_" .. l] = 1
	big["passClaim_premium_" .. l] = 1
end
for i = 1, 40 do
	big["quest_q" .. i] = -1
end
local bytes = 0
for k, v in big do
	bytes += #k + #tostring(v) + 6
end
check(bytes < 8000, "season 1 stats budget " .. bytes .. " bytes < 8000 (DataStore limit is 4 MB)")
