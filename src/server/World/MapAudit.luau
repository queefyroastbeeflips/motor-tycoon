--!strict
-- MapAudit: the acceptance test of the map lane (docs/MAP_LANE.md). Studio hook: DevMapAudit.
-- For every existing anchor (hubs, yards, barns, mud, event sites, wreck spots, salvage rings, ghost route) it
-- raycasts down onto Workspace.Map and checks: inside the map, on flat ground, not inside a building, not in a
-- lake, and (unless the anchor may sit on a road) not on or touching a road. Then it checks the budgets and
-- the road shape. Prints PASS or FAIL with the name and position for every line.
--
--   game.ServerStorage.DevMapAudit:Fire()      -- full list
-- MapService also runs it once, failures only, a few seconds after start in Studio.

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")
local Workspace = game:GetService("Workspace")

local Barn = require(ReplicatedStorage.Shared.Config.Barn)
local MapBudget = require(ReplicatedStorage.Shared.Config.MapBudget)
local Regions = require(ReplicatedStorage.Shared.Config.Regions)
local RoadsConfig = require(ReplicatedStorage.Shared.Config.Roads)
local Terrain = require(ReplicatedStorage.Shared.Config.Terrain)
local Yard = require(ReplicatedStorage.Shared.Config.Yard)

export type Anchor = {
	name: string,
	position: Vector3,
	samples: { Vector3 }, -- flat offsets from position that must also pass (footprint corners)
	allowRoad: boolean,
}

export type Result = {
	name: string,
	position: Vector3,
	ok: boolean,
	reasons: { string },
}

local MapAudit = {}

local GROUND_TOLERANCE = 0.5 -- road tops are at 0.2, plates at 0
local ROAD_MARGIN = 1 -- anchors that may not sit on a road must stay this far from its edge
local MAX_TURN_DEGREES = 25
local STORM_MUD_SCALE = 1.5 -- weather grows mud patches up to this much (Config/Weather)

local function flat(x: number, z: number): Vector3
	return Vector3.new(x, 0, z)
end

local function offsets(list: { { number } }): { Vector3 }
	local out = {}
	for _, o in list do
		table.insert(out, Vector3.new(o[1], 0, o[2]))
	end
	return out
end

-- Hubs and fixed objects around the origin (WorldService makeX calls and the service constants).
local HUBS: { { any } } = {
	{ "Spawn (origin)", 0, 0 },
	{ "Local Scrap Dealer", 0, -30 },
	{ "Ironworks Equipment", -25, -30 },
	{ "County Trailer Sales", 25, -30 },
	{ "Westfield Motors", 50, -30 },
	{ "Miller's Hardware", -50, -30 },
	{ "Starter Garage", 45, 0 },
	{ "Yard Office", -45, 0 },
	{ "Contract Board", 0, -55 },
	{ "Convoy Board", 14, -55 },
	{ "Sorting Station", -12, 20 },
	{ "Pickup delivery", 45, 22 },
	{ "Radio table", -37, 5 },
}

local WRECK_ANGLES_DAY = { 20, 100, 160, 215 } -- WorldService.WRECK_SPOTS, radius 105
local WRECK_ANGLES_CONDITIONAL = { 50, 130, 190, 320, 350 } -- ConditionalWreckService, radius 105
local WRECK_ANGLES_NIGHT = { 20, 100, 160, 215 } -- NightWreckService, radius 119

function MapAudit.anchors(): { Anchor }
	local list: { Anchor } = {}
	local function add(name: string, position: Vector3, allowRoad: boolean, extra: { Vector3 }?)
		local samples = { Vector3.zero }
		for _, o in extra or {} do
			table.insert(samples, o)
		end
		table.insert(
			list,
			{ name = name, position = position, samples = samples, allowRoad = allowRoad }
		)
	end

	for _, hub in HUBS do
		add(hub[1], flat(hub[2], hub[3]), false)
	end

	-- Player yards: the pad can grow to 64 studs, so all four corners of the maximum pad must be clear.
	for slot = 1, Yard.SLOT_COUNT do
		local origin = Yard.slotOrigin(slot)
		local maxSize = Yard.cellsFor(Yard.MAX_EXPANSIONS) * Yard.CELL
		local center = origin + Vector3.new(maxSize / 2, 0, maxSize / 2)
		local h = maxSize / 2
		add(
			string.format("Yard slot %d", slot),
			center,
			false,
			offsets({ { -h, -h }, { h, -h }, { -h, h }, { h, h } })
		)
	end

	for i, spot in Barn.SPOTS do
		add(
			string.format("Barn spot %d", i),
			spot,
			false,
			offsets({ { -14, -10 }, { 14, -10 }, { -14, 10 }, { 14, 10 } })
		)
	end

	-- Mud patches, grown to the storm scale: mud must never reach a road.
	for _, patch in Terrain.mudPatches do
		local hw = patch.width * STORM_MUD_SCALE / 2
		local hd = patch.depth * STORM_MUD_SCALE / 2
		add(
			"Mud " .. patch.name,
			flat(patch.x, patch.z),
			false,
			offsets({ { -hw, -hd }, { hw, -hd }, { -hw, hd }, { hw, hd } })
		)
	end

	-- Event anchors (EventService): near a road is fine, they just must be reachable on ground.
	add("Cargo Spill anchor", flat(110, -70), true)
	add("Highway Pileup anchor", flat(-110, -70), true)

	local function ring(prefix: string, radius: number, degrees: { number })
		for _, deg in degrees do
			local a = math.rad(deg)
			add(
				string.format("%s %d deg", prefix, deg),
				flat(math.cos(a) * radius, math.sin(a) * radius),
				true
			)
		end
	end
	ring("Wreck spot (day)", 105, WRECK_ANGLES_DAY)
	ring("Wreck spot (conditional)", 105, WRECK_ANGLES_CONDITIONAL)
	ring("Wreck spot (night)", 119, WRECK_ANGLES_NIGHT)

	local every30 = {}
	for deg = 0, 330, 30 do
		table.insert(every30, deg)
	end
	ring("Salvage ring 105", 105, every30)
	ring("Salvage ring 160", 160, every30)

	-- Ghost car route points (GhostCarService), if the service is loaded.
	local ok, ghost = pcall(function()
		return require(script.Parent.Parent.Services.GhostCarService)
	end)
	if ok and typeof(ghost) == "table" and typeof(ghost.route) == "function" then
		for i, point in ghost.route() do
			add(string.format("Ghost route %d", i), point, true)
		end
	end

	return list
end

local function groundHeight(x: number, z: number, map: Instance?): number?
	if not map then
		return nil
	end
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	params.FilterDescendantsInstances = { map }
	local hit = Workspace:Raycast(Vector3.new(x, 400, z), Vector3.new(0, -800, 0), params)
	return if hit then hit.Position.Y else nil
end

local function insideBuilding(point: Vector3, map: Instance?): boolean
	local buildings = map and map:FindFirstChild("Buildings")
	if not buildings then
		return false
	end
	local params = OverlapParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	params.FilterDescendantsInstances = { buildings }
	return #Workspace:GetPartBoundsInRadius(Vector3.new(point.X, 3, point.Z), 2, params) > 0
end

local function insideLake(point: Vector3): boolean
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

local function checkSample(point: Vector3, allowRoad: boolean, map: Instance?, reasons: { string })
	if not Regions.inMap(point.X, point.Z, 10) then
		table.insert(reasons, string.format("outside the map at (%.0f, %.0f)", point.X, point.Z))
		return
	end
	local y = groundHeight(point.X, point.Z, map)
	if y == nil then
		table.insert(reasons, string.format("no ground at (%.0f, %.0f)", point.X, point.Z))
	elseif math.abs(y) > GROUND_TOLERANCE then
		table.insert(
			reasons,
			string.format("ground height %.2f at (%.0f, %.0f)", y, point.X, point.Z)
		)
	end
	if not allowRoad then
		local clearance, roadId = RoadsConfig.clearance(point)
		if clearance < ROAD_MARGIN then
			table.insert(
				reasons,
				string.format(
					"%.1f studs from road %s at (%.0f, %.0f)",
					clearance,
					tostring(roadId),
					point.X,
					point.Z
				)
			)
		end
	end
	if insideBuilding(point, map) then
		table.insert(reasons, string.format("inside a building at (%.0f, %.0f)", point.X, point.Z))
	end
	if insideLake(point) then
		table.insert(reasons, string.format("in a lake at (%.0f, %.0f)", point.X, point.Z))
	end
end

-- Part counts: total, busiest 128-stud chunk, and the road Part count.
function MapAudit.budget(): (number, number, string, number)
	local map = Workspace:FindFirstChild("Map")
	if not map then
		return 0, 0, "", 0
	end
	local total = 0
	local chunks: { [string]: number } = {}
	local maxCount, maxKey = 0, ""
	for _, inst in map:GetDescendants() do
		if inst:IsA("BasePart") then
			total += 1
			local key = string.format(
				"%d,%d",
				math.floor(inst.Position.X / MapBudget.CHUNK_SIZE),
				math.floor(inst.Position.Z / MapBudget.CHUNK_SIZE)
			)
			local n = (chunks[key] or 0) + 1
			chunks[key] = n
			if n > maxCount then
				maxCount, maxKey = n, key
			end
		end
	end
	local roadParts = 0
	local roads = map:FindFirstChild("Roads")
	if roads then
		roadParts = #roads:GetChildren()
	end
	return total, maxCount, maxKey, roadParts
end

local function maxTurnDegrees(line: { Vector3 }): number
	local worst = 0
	for i = 2, #line - 1 do
		local a = line[i] - line[i - 1]
		local b = line[i + 1] - line[i]
		if a.Magnitude > 0.1 and b.Magnitude > 0.1 then
			local cos = math.clamp(a.Unit:Dot(b.Unit), -1, 1)
			worst = math.max(worst, math.deg(math.acos(cos)))
		end
	end
	return worst
end

function MapAudit.run(verbose: boolean?): { passed: number, failed: number, results: { Result } }
	local map = Workspace:FindFirstChild("Map")
	local results: { Result } = {}

	local function record(name: string, position: Vector3, reasons: { string })
		table.insert(
			results,
			{ name = name, position = position, ok = #reasons == 0, reasons = reasons }
		)
	end

	for _, anchor in MapAudit.anchors() do
		local reasons: { string } = {}
		for _, offset in anchor.samples do
			checkSample(anchor.position + offset, anchor.allowRoad, map, reasons)
		end
		record(anchor.name, anchor.position, reasons)
	end

	-- Road shape: gentle curves only (trailer safe).
	for _, road in RoadsConfig.list do
		local reasons: { string } = {}
		local turn = maxTurnDegrees(RoadsConfig.polyline(road))
		if turn > MAX_TURN_DEGREES then
			table.insert(
				reasons,
				string.format("sharpest turn %.1f degrees (max %d)", turn, MAX_TURN_DEGREES)
			)
		end
		record("Road shape " .. road.id, road.points[1], reasons)
	end

	-- Budgets.
	local total, chunkMax, chunkKey, roadParts = MapAudit.budget()
	local budgetReasons: { string } = {}
	if total > MapBudget.MAX_PARTS_TOTAL then
		table.insert(
			budgetReasons,
			string.format("%d parts (max %d)", total, MapBudget.MAX_PARTS_TOTAL)
		)
	end
	record(string.format("Budget total parts %d", total), Vector3.zero, budgetReasons)
	local chunkReasons: { string } = {}
	if chunkMax > MapBudget.MAX_PARTS_PER_CHUNK then
		table.insert(
			chunkReasons,
			string.format(
				"chunk %s has %d parts (max %d)",
				chunkKey,
				chunkMax,
				MapBudget.MAX_PARTS_PER_CHUNK
			)
		)
	end
	record(string.format("Budget busiest chunk %d", chunkMax), Vector3.zero, chunkReasons)
	local roadReasons: { string } = {}
	if roadParts > MapBudget.MAX_ROAD_SEGMENT_PARTS then
		table.insert(
			roadReasons,
			string.format("%d road parts (max %d)", roadParts, MapBudget.MAX_ROAD_SEGMENT_PARTS)
		)
	end
	record(string.format("Budget road parts %d", roadParts), Vector3.zero, roadReasons)

	local passed, failed = 0, 0
	for _, r in results do
		if r.ok then
			passed += 1
			if verbose then
				print(
					string.format(
						"[MapAudit] PASS %s (%.0f, %.0f)",
						r.name,
						r.position.X,
						r.position.Z
					)
				)
			end
		else
			failed += 1
			warn(
				string.format(
					"[MapAudit] FAIL %s (%.0f, %.0f): %s",
					r.name,
					r.position.X,
					r.position.Z,
					table.concat(r.reasons, "; ")
				)
			)
		end
	end
	print(
		string.format(
			"[MapAudit] SUMMARY %s: pass %d, fail %d, parts %d, busiest chunk %d, road parts %d",
			if failed == 0 then "ALL PASS" else "FAILED",
			passed,
			failed,
			total,
			chunkMax,
			roadParts
		)
	)
	return { passed = passed, failed = failed, results = results }
end

-- Studio only: game.ServerStorage.DevMapAudit:Fire()
function MapAudit.installHook()
	local hook = Instance.new("BindableEvent")
	hook.Name = "DevMapAudit"
	hook.Parent = ServerStorage
	hook.Event:Connect(function()
		MapAudit.run(true)
	end)
end

return MapAudit
