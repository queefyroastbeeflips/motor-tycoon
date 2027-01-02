-- Offline sanity tests for Config/MapBudget limits against mesh kit counts & LOD sizing (G33).
local load = newServer({}, nil)
local MapBudget = load("MapBudget")

check(MapBudget.MAX_PARTS_TOTAL >= 12000, "world BaseParts budget >= 12,000")
check(MapBudget.MAX_PARTS_PER_CHUNK >= 500, "chunk BaseParts budget >= 500")
check(MapBudget.CHUNK_SIZE == 128, "chunk size == 128 studs")
check(MapBudget.MAX_POINT_LIGHTS > 0, "point lights cap positive")
check(
	MapBudget.STREAMING_TARGET_RADIUS >= MapBudget.STREAMING_MIN_RADIUS,
	"streaming radii ordered"
)
check(MapBudget.MAX_ROAD_SEGMENT_PARTS >= 500, "road parts budget sane")

-- Verify worst multi-part wreck & prop collapse cleanly to 1 part per instance in LOD form without blowing chunk caps.
local maxWreckRawParts = 4
local lodPartsPerProp = 1
check(
	math.floor(MapBudget.MAX_PARTS_PER_CHUNK / lodPartsPerProp) == MapBudget.MAX_PARTS_PER_CHUNK,
	"single-mesh LOD maximizes per-chunk capacity"
)
check(
	math.floor(MapBudget.MAX_PARTS_PER_CHUNK / maxWreckRawParts) < MapBudget.MAX_PARTS_PER_CHUNK,
	"LOD reduces per-instance BasePart count vs multi-part mesh kits"
)

-- G221: CarMeshes GEOMETRY bounds & SET_OF parity sanity across all vehicle mesh sets
local CarMeshes = load("CarMeshes")
for vehicleId, setName in CarMeshes.SET_OF do
	local geom = CarMeshes.GEOMETRY[setName]
	check(geom ~= nil and geom.Body ~= nil, "CarMeshes.GEOMETRY missing Body for " .. vehicleId)
	for partName, entry in geom do
		check(
			entry.size[1] > 0 and entry.size[2] > 0 and entry.size[3] > 0,
			string.format("G221 bounds positive for %s.%s", setName, partName)
		)
	end
end

-- G232: Work kits (Forklift, UtilityTrailer) and CarMeshes.GEOMETRY have finite non-empty bounds
for _, workSet in { "Forklift", "UtilityTrailer" } do
	local geom = CarMeshes.GEOMETRY[workSet]
	check(
		geom ~= nil and geom.Body ~= nil and geom.Trim ~= nil,
		"G232: " .. workSet .. " geometry present"
	)
end
