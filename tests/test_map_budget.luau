-- Map budget, offline half (claude X7): the road network is pure data, so its Part count (one Part per straight) is
-- computed here per region and per 128-stud chunk and held against MapBudget. Decor and plates are only counted by
-- MapAudit in Studio; the road number is the floor of what the live map will have.
local load = newServer({}, nil)
local Roads = load("Roads")
local Regions = load("Regions")
local Budget = load("MapBudget")

local segs = Roads.segments()
check(#segs > 0, "the road network has segments")
check(
	#segs <= Budget.MAX_ROAD_SEGMENT_PARTS,
	"road segment Parts (" .. #segs .. ") are within MAX_ROAD_SEGMENT_PARTS"
)
check(
	#segs * 4 <= Budget.MAX_PARTS_TOTAL,
	"roads alone use under a quarter of the whole-map Part budget"
)

local chunks: { [string]: number } = {}
local regionCount: { [string]: number } = { Open = 0 }
local busiest, busiestKey = 0, ""
local outside = 0
for _, s in segs do
	local mx, mz = (s.a.X + s.b.X) / 2, (s.a.Z + s.b.Z) / 2
	if not Regions.inMap(mx, mz) then
		outside += 1
	end
	local key = math.floor(mx / Budget.CHUNK_SIZE) .. "," .. math.floor(mz / Budget.CHUNK_SIZE)
	chunks[key] = (chunks[key] or 0) + 1
	if chunks[key] > busiest then
		busiest, busiestKey = chunks[key], key
	end
	local region = Regions.at(mx, mz)
	local id = if region then region.id else "Open"
	regionCount[id] = (regionCount[id] or 0) + 1
end
check(outside == 0, "no road segment lies outside the map (" .. outside .. ")")
-- Roads may use at most a third of one chunk's Part budget, leaving the rest for decor and plates.
check(
	busiest <= Budget.MAX_PARTS_PER_CHUNK / 3,
	"busiest chunk " .. busiestKey .. " has " .. busiest .. " road Parts"
)
