--!strict
-- SalvageSpots (map lane, ECONOMY_CHECK E2 and LANE_WORKLIST "Launch / Map"): where the region spawner may put
-- salvage. Each spot is one invisible, non-colliding marker Part named "SalvageSpot", tagged "SalvageSpot", with
-- attributes Region (the id the spawner passes to RegionLoot.pick) and Kind ("Small" or "Wreck"). Wreck spots may
-- only roll wrecks: they get a bigger clear footprint and stay within reach of a road so a truck can get to them.
-- The build lane reads CollectionService:GetTagged("SalvageSpot"); this module never spawns salvage itself.
--
-- Rules for every spot: not within ROAD_CLEAR of a road edge, on bare ground (a raycast onto Workspace.Map must
-- land at ground height at the centre and at four footprint corners), at least SPACING studs from any other spot,
-- outside the player yards, the barn spots, the town centre and the lake. Seeded, so every server gets the same map.

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Barn = require(ReplicatedStorage.Shared.Config.Barn)
local RegionLoot = require(ReplicatedStorage.Shared.Config.RegionLoot)
local Regions = require(ReplicatedStorage.Shared.Config.Regions)
local Roads = require(ReplicatedStorage.Shared.Config.Roads)
local Yard = require(ReplicatedStorage.Shared.Config.Yard)

local SalvageSpots = {}

local SPACING = 12
local ROAD_CLEAR = 14
local WRECK_ROAD_MAX = 70 -- a wreck spot is never further than this from a road edge
local GROUND_TOLERANCE = 0.3
local LAKE_CENTER = Vector3.new(-260, 0, 780)
local LAKE_KEEP_OUT = 112 -- lake radius 90 plus the shore props

export type Zone = {
	id: string, -- the Region attribute: a Config/Regions id, "OpenCountry" or "LakeRust"
	count: number,
	wreckShare: number, -- 0..1, share of the spots that are Wreck spots
	seed: number,
	pick: (x: number, z: number, random: Random) -> boolean,
	bounds: { number }, -- minX, maxX, minZ, maxZ the sampler draws from
	levels: { number }?, -- ground heights a spot may sit at (default { 0 }); the Quarry also has its pit floor
}

-- Counts are the planner's model (ECONOMY_CHECK E2). Westfield's 45 includes the 18 spots WorldService places in
-- the starter field, so this module adds 27 outside the field's ring.
local function regionZone(id: string, count: number, seed: number, levels: { number }?): Zone
	local region = assert(Regions.get(id))
	return {
		id = id,
		count = count,
		wreckShare = RegionLoot.share(id, "CarWreck"),
		seed = seed,
		levels = levels,
		bounds = {
			region.center.X - region.width / 2 + 20,
			region.center.X + region.width / 2 - 20,
			region.center.Z - region.depth / 2 + 20,
			region.center.Z + region.depth / 2 - 20,
		},
		pick = function(x: number, z: number)
			local at = Regions.at(x, z)
			if not at or at.id ~= id then
				return false
			end
			if id == "Westfield" then
				-- The starter field (radius 160) already holds 18 spots; keep clear of it.
				return Vector3.new(x, 0, z).Magnitude >= 185
			end
			return true
		end,
	}
end

SalvageSpots.ZONES = {
	regionZone("Westfield", 27, 4501),
	{
		id = "OpenCountry",
		count = 30,
		wreckShare = 0.3,
		seed = 4502,
		bounds = { -1250, 1250, -420, 3250 },
		pick = function(x: number, z: number)
			if Regions.at(x, z) then
				return false
			end
			for _, hole in Regions.HOLES do
				if
					x >= hole.minX - 30
					and x <= hole.maxX + 30
					and z >= hole.minZ - 30
					and z <= hole.maxZ + 30
				then
					return false
				end
			end
			-- Open country spots stay within reach of the road network.
			return Roads.clearance(Vector3.new(x, 0, z)) <= 160
		end,
	} :: Zone,
	regionZone("Ironworks", 35, 4503),
	regionZone("PineRidge", 30, 4504),
	regionZone("CrusherQuarry", 32, 4506, { 0, -48 }),
	regionZone("OldSmokey", 32, 4507),
	regionZone("Dustbowl", 32, 4508),
	{
		id = "LakeRust",
		count = 20,
		wreckShare = 0.4,
		seed = 4505,
		bounds = {
			LAKE_CENTER.X - 200,
			LAKE_CENTER.X + 200,
			LAKE_CENTER.Z - 200,
			LAKE_CENTER.Z + 200,
		},
		pick = function(x: number, z: number)
			local d = (Vector3.new(x, 0, z) - LAKE_CENTER).Magnitude
			return d >= LAKE_KEEP_OUT and d <= 190
		end,
	} :: Zone,
} :: { Zone }

-- Rectangles no spot may use: the eight yard plots at maximum size (with a margin) and the barn spots.
local function keepOut(x: number, z: number): boolean
	if math.abs(x) <= 70 and z >= -60 and z <= 40 then
		return true -- town centre, shop row, garage and office
	end
	local maxSize = Yard.cellsFor(Yard.MAX_EXPANSIONS) * Yard.CELL
	for slot = 1, Yard.SLOT_COUNT do
		local origin = Yard.slotOrigin(slot)
		if
			x >= origin.X - 14
			and x <= origin.X + maxSize + 14
			and z >= origin.Z - 14
			and z <= origin.Z + maxSize + 14
		then
			return true
		end
	end
	for _, spot in Barn.SPOTS do
		if (Vector3.new(x, 0, z) - spot).Magnitude < 28 then
			return true
		end
	end
	return false
end

local function groundY(map: Instance, x: number, z: number): number?
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	params.FilterDescendantsInstances = { map }
	local hit = Workspace:Raycast(Vector3.new(x, 400, z), Vector3.new(0, -800, 0), params)
	return if hit then hit.Position.Y else nil
end

-- The level (one of `levels`) the whole footprint sits on, or nil if any corner is off every level or on a different
-- one from the centre.
local function footprintLevel(
	map: Instance,
	x: number,
	z: number,
	half: number,
	levels: { number }
): number?
	local centre = groundY(map, x, z)
	if not centre then
		return nil
	end
	local level: number? = nil
	for _, candidate in levels do
		if math.abs(centre - candidate) <= GROUND_TOLERANCE then
			level = candidate
			break
		end
	end
	if not level then
		return nil
	end
	for _, corner in { { -half, -half }, { half, -half }, { -half, half }, { half, half } } do
		local y = groundY(map, x + corner[1], z + corner[2])
		if not y or math.abs(y - level) > GROUND_TOLERANCE then
			return nil
		end
	end
	return level
end

local function makeMarker(
	folder: Folder,
	zone: Zone,
	kind: string,
	index: number,
	x: number,
	z: number,
	level: number
)
	local size = if kind == "Wreck" then 8 else 3
	local marker = Instance.new("Part")
	marker.Name = "SalvageSpot"
	marker.Size = Vector3.new(size, 0.2, size)
	marker.Position = Vector3.new(x, level + 0.1, z)
	marker.Anchored = true
	marker.CanCollide = false
	marker.CanTouch = false
	marker.CanQuery = false
	marker.CastShadow = false
	marker.Transparency = 1
	marker:SetAttribute("Region", zone.id)
	marker:SetAttribute("Kind", kind)
	marker:SetAttribute("Level", level)
	marker:SetAttribute("SpotId", string.format("%s_%d", zone.id, index))
	CollectionService:AddTag(marker, "SalvageSpot")
	marker.Parent = folder
end

-- Builds every zone's spots under `map`. Returns the number made per zone id.
function SalvageSpots.build(map: Instance): { [string]: number }
	local folder = Instance.new("Folder")
	folder.Name = "SalvageSpots"
	folder.Parent = map

	local made: { [string]: number } = {}
	local placed: { Vector3 } = {}

	local function spaced(x: number, z: number): boolean
		for _, other in placed do
			local dx, dz = other.X - x, other.Z - z
			if dx * dx + dz * dz < SPACING * SPACING then
				return false
			end
		end
		return true
	end

	for _, zone in SalvageSpots.ZONES do
		local random = Random.new(zone.seed)
		local wrecks = math.floor(zone.count * zone.wreckShare + 0.5)
		local total = 0
		local tries = 0
		while total < zone.count and tries < zone.count * 80 do
			tries += 1
			local x = random:NextNumber(zone.bounds[1], zone.bounds[2])
			local z = random:NextNumber(zone.bounds[3], zone.bounds[4])
			local kind = if total < wrecks then "Wreck" else "Small"
			local point = Vector3.new(x, 0, z)
			local clearance = Roads.clearance(point)
			local roadOk = clearance >= ROAD_CLEAR
				and (kind == "Small" or clearance <= WRECK_ROAD_MAX)
			if roadOk and zone.pick(x, z, random) and not keepOut(x, z) and spaced(x, z) then
				local half = if kind == "Wreck" then 9 else 4
				local level = footprintLevel(map, x, z, half, zone.levels or { 0 })
				if level then
					total += 1
					table.insert(placed, point)
					makeMarker(folder, zone, kind, total, x, z, level)
				end
			end
		end
		made[zone.id] = total
	end
	return made
end

return SalvageSpots
