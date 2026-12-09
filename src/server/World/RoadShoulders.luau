--!strict
-- RoadShoulders (map lane, LANE_WORKLIST "road shoulders for happenings", UPDATE25_AND_3_SPECS B3): finds clear
-- places beside a road where a happening prop (a broken-down car, a runaway tire, spilled scrap) can sit "on the
-- shoulder only, never blocking the road". Pure helper: it places nothing. The build lane's HappeningService can ask
-- for a spot; MapAudit checks every road has enough of them.
--   RoadShoulders.spots(road, step)           every candidate (both sides) every `step` studs along the road
--   RoadShoulders.usable(spot, map)           true when the spot is bare ground clear of buildings, lakes, props
--                                              and other roads
--   RoadShoulders.pick(road, aheadOf, rng)    a usable spot 150..250 studs ahead of a point on that road
-- A spot is { position: Vector3, heading: Vector3 (road direction), side: number (-1 left, 1 right),
--   distance: number (studs from the road's start), roadId: string }.

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Roads = require(ReplicatedStorage.Shared.Config.Roads)
local Regions = require(ReplicatedStorage.Shared.Config.Regions)

local RoadShoulders = {}

RoadShoulders.OFFSET = 5 -- studs from the road edge to the prop centre
RoadShoulders.STEP = 40
RoadShoulders.GROUND_TOLERANCE = 0.5
RoadShoulders.MIN_AHEAD = 150
RoadShoulders.MAX_AHEAD = 250

export type Spot = {
	position: Vector3,
	heading: Vector3,
	side: number,
	distance: number,
	roadId: string,
}

local function flatDirection(a: Vector3, b: Vector3): (Vector3, number)
	local delta = Vector3.new(b.X - a.X, 0, b.Z - a.Z)
	local length = delta.Magnitude
	if length < 1e-6 then
		return Vector3.new(1, 0, 0), 0
	end
	return delta / length, length
end

-- Candidate spots along a road, both sides. Samples sit mid-way between vertices' length steps; spots on a road
-- that is raised or sunk (a pass, the quarry ramp) are skipped because the verge is not at ground level.
function RoadShoulders.spots(road: any, step: number?): { Spot }
	local out: { Spot } = {}
	local every = step or RoadShoulders.STEP
	local line = Roads.polyline(road)
	local travelled = 0
	local nextAt = every / 2
	for i = 1, #line - 1 do
		local a, b = line[i], line[i + 1]
		local direction, length = flatDirection(a, b)
		while nextAt <= travelled + length do
			local t = nextAt - travelled
			local along = a + (b - a) * (if length > 0 then t / length else 0)
			if math.abs(along.Y) <= RoadShoulders.GROUND_TOLERANCE then
				local normal = Vector3.new(-direction.Z, 0, direction.X)
				for _, side in { -1, 1 } do
					local offset = road.width / 2 + RoadShoulders.OFFSET
					table.insert(out, {
						position = Vector3.new(
							along.X + normal.X * side * offset,
							0,
							along.Z + normal.Z * side * offset
						),
						heading = direction,
						side = side,
						distance = nextAt,
						roadId = road.id,
					})
				end
			end
			nextAt += every
		end
		travelled += length
	end
	return out
end

local function inLake(point: Vector3): boolean
	for _, lake in CollectionService:GetTagged("Lake") do
		if lake:IsA("BasePart") then
			local rel =
				lake.CFrame:PointToObjectSpace(Vector3.new(point.X, lake.Position.Y, point.Z))
			if math.abs(rel.X) <= lake.Size.X / 2 and math.abs(rel.Z) <= lake.Size.Z / 2 then
				return true
			end
		end
	end
	return false
end

-- Why a spot is not usable, or nil when it is fine.
function RoadShoulders.problem(spot: Spot, map: Instance): string?
	local p = spot.position
	if not Regions.inMap(p.X, p.Z, 10) then
		return "outside the map"
	end
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	params.FilterDescendantsInstances = { map }
	local hit = Workspace:Raycast(Vector3.new(p.X, 400, p.Z), Vector3.new(0, -800, 0), params)
	if not hit then
		return "no ground"
	end
	if math.abs(hit.Position.Y) > RoadShoulders.GROUND_TOLERANCE then
		return string.format("ground height %.1f", hit.Position.Y)
	end
	local clearance, nearest = Roads.clearance(p)
	if nearest ~= spot.roadId and clearance < RoadShoulders.OFFSET then
		return "on another road (" .. tostring(nearest) .. ")"
	end
	local buildings = map:FindFirstChild("Buildings")
	if buildings then
		local overlap = OverlapParams.new()
		overlap.FilterType = Enum.RaycastFilterType.Include
		overlap.FilterDescendantsInstances = { buildings }
		if #Workspace:GetPartBoundsInRadius(Vector3.new(p.X, 3, p.Z), 3, overlap) > 0 then
			return "inside a building"
		end
	end
	if inLake(p) then
		return "in a lake"
	end
	return nil
end

function RoadShoulders.usable(spot: Spot, map: Instance): boolean
	return RoadShoulders.problem(spot, map) == nil
end

-- A usable spot 150..250 studs ahead of `fromDistance` (studs from the road's start) on road `roadId`, or nil. `rng`
-- defaults to a fresh Random. Wraps nothing: near the end of a road the spot may be nil.
function RoadShoulders.pick(
	roadId: string,
	fromDistance: number,
	map: Instance,
	rng: Random?
): Spot?
	local road = Roads.get(roadId)
	if not road then
		return nil
	end
	local random = rng or Random.new()
	local low = fromDistance + RoadShoulders.MIN_AHEAD
	local high = fromDistance + RoadShoulders.MAX_AHEAD
	local candidates: { Spot } = {}
	for _, spot in RoadShoulders.spots(road, 20) do
		if spot.distance >= low and spot.distance <= high then
			table.insert(candidates, spot)
		end
	end
	while #candidates > 0 do
		local index = random:NextInteger(1, #candidates)
		local spot = candidates[index]
		if RoadShoulders.usable(spot, map) then
			return spot
		end
		table.remove(candidates, index)
	end
	return nil
end

return RoadShoulders
