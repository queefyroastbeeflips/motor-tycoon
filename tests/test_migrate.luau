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
