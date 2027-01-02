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

-- G133: Full Vehicles & Shops manifest parity, pre-upload readiness, zero-ID fallback, and valid ID formats.
local Vehicles = load("Vehicles")
local Shops = load("Shops")
local allVehicles: { string } = {}
for vehicleId in Vehicles do
	table.insert(allVehicles, vehicleId)
	local setName = M.SET_OF[vehicleId]
	check(typeof(setName) == "string" and setName ~= "", vehicleId .. " has CarMeshes.SET_OF entry")
	local geom = M.GEOMETRY[setName]
	check(type(geom) == "table" and geom.Body ~= nil, vehicleId .. " geometry set has Body")
	local expected = M.expectedParts(vehicleId)
	check(#expected >= 1, vehicleId .. " expectedParts is non-empty")
	for _, partName in expected do
		check(M.LOOK[partName] ~= nil, vehicleId .. "." .. partName .. " has CarMeshes.LOOK entry")
	end
end
for _, shop in Shops do
	for _, item in shop.items do
		if item.kind == "Vehicle" then
			check(M.SET_OF[item.itemId] ~= nil, "Shop vehicle " .. item.itemId .. " in SET_OF")
		end
	end
end

-- Clean slate pre-upload readiness (restore TowTruck test fixture first).
M.IDS.TowTruck = nil :: any
local baseline = M.readinessSummary(allVehicles)
check(
	baseline.total == #allVehicles
		and #baseline.ready == 0
		and #baseline.unready == #allVehicles
		and #baseline.unmapped == 0
		and #baseline.invalid == 0,
	"pre-upload CarMeshes readiness reports all vehicles unready with 0 invalid"
)

-- Zero, empty, nil, and malformed asset IDs fail safely.
for _, badId in
	{
		"",
		"   ",
		0,
		"0",
		"rbxassetid://0",
		"rbxassetid://",
		"rbxassetid://abc",
		"todo",
		-5,
		1.5,
		nil :: any,
	}
do
	check(not M.isValidAssetId(badId), "invalid car asset id rejected: " .. tostring(badId))
	check(M.normalizeAssetId(badId) == nil, "normalizeAssetId returns nil: " .. tostring(badId))
end
check(M.parts(nil :: any) == nil, "parts(nil) fails safely")
check(M.parts("") == nil, "parts('') fails safely")
local syNil, szNil = M.seat(nil :: any, true)
check(syNil == M.SEAT_Y and szNil == M.SEAT_Z, "seat(nil, true) falls back safely")

M.IDS.StarterPickup = {
	Body = 0 :: any,
	Glass = "0",
	LampF = "rbxassetid://0",
	LampR = "",
	Trim = "not_an_id",
}
check(M.parts("StarterPickup") == nil, "all zero/empty/invalid ids yield nil parts")
check(not M.isVehicleReady("StarterPickup"), "vehicle with zero/invalid ids is not ready")
local badSummary = M.readinessSummary({ "StarterPickup" })
check(
	#badSummary.invalid == 1 and badSummary.invalid[1] == "StarterPickup.Trim",
	"flags malformed id"
)

-- Valid numeric, numeric-string, and rbxassetid:// IDs normalize and satisfy readiness.
check(M.normalizeAssetId(1001) == "rbxassetid://1001", "numeric ID normalizes to rbxassetid://")
check(
	M.normalizeAssetId("2002") == "rbxassetid://2002",
	"numeric string ID normalizes to rbxassetid://"
)
check(
	M.normalizeAssetId("  rbxassetid://120095615441688  ") == "rbxassetid://120095615441688",
	"15-digit rbxassetid trims and preserves exact digits"
)

M.IDS.StarterPickup = {
	Body = 1001 :: any,
	Glass = "2002",
	LampF = "rbxassetid://3003",
	LampR = "rbxassetid://4004",
	Trim = "rbxassetid://5005",
}
check(M.isVehicleReady("StarterPickup"), "all expected StarterPickup parts populated -> ready")
local readyParts = M.parts("StarterPickup")
check(readyParts ~= nil and #readyParts == 5, "all 5 StarterPickup parts returned")
check(readyParts ~= nil and readyParts[1].id == "rbxassetid://1001", "Body numeric id normalized")
local okSummary = M.readinessSummary({ "StarterPickup" })
check(
	#okSummary.ready == 1 and #okSummary.unready == 0 and #okSummary.invalid == 0,
	"readinessSummary counts fully populated vehicle as ready"
)
M.IDS.StarterPickup = nil :: any

-- G227: Every mapped road-vehicle Body geometry satisfies grounded clearance (minY <= -1.20) with finite extents
for vehicleId, setName in M.SET_OF do
	if vehicleId ~= "Forklift" and vehicleId ~= "UtilityTrailer" then
		local geom = M.GEOMETRY[setName]
		check(geom ~= nil and geom.Body ~= nil, "G227: Body geometry present for " .. vehicleId)
		if geom and geom.Body then
			local minY = geom.Body.center[2] - geom.Body.size[2] * 0.5
			check(
				minY >= -1.40 and minY <= -1.20,
				string.format(
					"G227: %s (%s) Body minY %.2f within grounded wheel-arch clearance",
					vehicleId,
					setName,
					minY
				)
			)
		end
	end
end

-- G233: Forklift SEAT entry and GEOMETRY coverage parity
check(
	M.GEOMETRY.Forklift ~= nil and M.SEAT.Forklift ~= nil and M.SEAT.Forklift.y < 0.5,
	"G233: Forklift GEOMETRY and SEAT parity verified"
)

-- G235: Synced UTVLite.Body and PickupGameLite.Glass OBJ bounds match update_car_meshes.py output
check(
	math.abs(M.GEOMETRY.UTVLite.Body.center[2] - 0.87) < 1e-4
		and math.abs(M.GEOMETRY.PickupGameLite.Glass.size[2] - 1.83) < 1e-4
		and math.abs(M.GEOMETRY.PickupGameLite.Glass.center[2] - 2.69) < 1e-4,
	"G235: CarMeshes UTVLite.Body and PickupGameLite.Glass bounds synced to current OBJs"
)
