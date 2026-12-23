-- Car meshes: nothing is used until ids exist; parts come out sorted with their geometry.
local load = newServer({})
local M = load("CarMeshes")
check(M.parts("TowTruck") == nil, "no ids, no mesh body")
M.IDS.TowTruck =
	{ Body = "rbxassetid://1", Boom = "rbxassetid://2", Nope = "rbxassetid://3", Glass = "" }
local list = M.parts("TowTruck")
check(list ~= nil and #list == 2, "unknown and empty parts are skipped")
check(list[1].name == "Body" and list[2].name == "Boom", "sorted by name")
check(list[1].size[3] > 10, "geometry comes along")
check(M.parts("StarterPickup") == nil, "a vehicle with no mesh set is untouched")

-- Driver seat: low, and under the roof when a mesh body is in use.
local y0, z0 = M.seat("StarterPickup", false)
check(y0 < 0 and z0 == M.SEAT_Z, "plain cab keeps its seat spot, but lower")
local y1, z1 = M.seat("TowTruck", true)
check(y1 == y0 and z1 > -2 and z1 < 1, "meshed tow truck seats the driver under the cab roof")
local _, z2 = M.seat("TowTruck", false)
check(z2 == M.SEAT_Z, "no mesh applied means the plain cab's seat")
for _, entry in M.SEAT do
	check(
		entry.y < 0.5 and entry.z > -1.7 and entry.z < 0.9,
		"every fitted seat is inside the cabin"
	)
end

-- G56 + C103: new tow & haul vehicles map to GameLite mesh sets with geometry and valid seat coordinates.
for _, vehicleId in { "RecoveryBuggy", "HeavyWrecker", "RollbackWrecker", "DumpTruck", "DuneBuggy" } do
	local setName = M.SET_OF[vehicleId]
	check(typeof(setName) == "string" and setName ~= "", vehicleId .. " mapped in SET_OF")
	local geom = M.GEOMETRY[setName]
	check(type(geom) == "table" and geom.Body ~= nil, vehicleId .. " has GEOMETRY.Body")
	local sy, sz = M.seat(vehicleId, true)
	check(sy < 0.5 and sz > -1.7 and sz < 0.9, vehicleId .. " fitted seat is inside cabin bounds")
end
