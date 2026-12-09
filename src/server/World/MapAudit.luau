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
local LandmarkConfig = require(ReplicatedStorage.Shared.Config.Landmarks)
local MapBudget = require(ReplicatedStorage.Shared.Config.MapBudget)
local Regions = require(ReplicatedStorage.Shared.Config.Regions)
local RegionLoot = require(ReplicatedStorage.Shared.Config.RegionLoot)
local SalvageObjects = require(ReplicatedStorage.Shared.Config.SalvageObjects)
local RoadsConfig = require(ReplicatedStorage.Shared.Config.Roads)
local Terrain = require(ReplicatedStorage.Shared.Config.Terrain)
local Yard = require(ReplicatedStorage.Shared.Config.Yard)
local SalvageSpots = require(script.Parent.SalvageSpots)
local CivicBoards = require(script.Parent.CivicBoards)
local SellPadCrane = require(script.Parent.SellPadCrane)
local QuestObjects = require(script.Parent.QuestObjects)
local TeardownSpot = require(script.Parent.TeardownSpot)
local RoadShoulders = require(script.Parent.RoadShoulders)
local Winch = require(ReplicatedStorage.Shared.Config.Winch)
local TownSquare = require(script.Parent.TownSquare)
local RegionTaglines = require(ReplicatedStorage.Shared.Config.RegionTaglines)
local StuntPark = require(script.Parent.StuntPark)
local TimeTrials = require(ReplicatedStorage.Shared.Config.TimeTrials)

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
local HUB_ROAD_REACH = 25 -- every hub must have a road edge within this many studs
local BARN_TRAIL_REACH = 40 -- every barn spot must have a road edge within this many studs (MAP_LANE M4)
local FOREST_TRUNK_CLEAR = 3 -- no tree trunk closer than this to any road edge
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
	{ "Parts Sell Pad", 27, 29 },
	{ "Parts Stash", 27, 43 },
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
			offsets({
				{ -h, -h },
				{ h, -h },
				{ -h, h },
				{ h, h },
				{ 0, -h },
				{ 0, h },
				{ -h, 0 },
				{ h, 0 },
			})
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
			offsets({
				{ -hw, -hd },
				{ hw, -hd },
				{ -hw, hd },
				{ hw, hd },
				{ 0, -hd },
				{ 0, hd },
				{ -hw, 0 },
				{ hw, 0 },
			})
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

	-- Update 1 props: the leaderboard boards (east edge of the square), the job board and the Sell Pad crane mast.
	for index, board in CivicBoards.LEADERBOARDS do
		local z = TownSquare.CENTER.Z + (index - 2.5) * CivicBoards.BOARD_PITCH
		add(
			"Leaderboard " .. board.id .. " viewing spot",
			flat(TownSquare.CENTER.X + CivicBoards.BOARD_X_OFFSET - 4, z),
			false,
			offsets({ { 0, -3 }, { 0, 3 } })
		)
	end
	add(
		"Job board viewing spot",
		flat(CivicBoards.JOB_BOARD.X + 4, CivicBoards.JOB_BOARD.Z),
		false,
		offsets({ { 0, -4 }, { 0, 4 } })
	)
	add(
		"Sell Pad crane service spot",
		flat(SellPadCrane.MAST.X + 6, SellPadCrane.MAST.Z),
		false,
		offsets({ { 0, -3 }, { 0, 3 } })
	)
	-- Update 2.5 props: the Car Show pads (parking box must sit on bare paving) and each Garage Beacon's approach spot.
	for _, pad in CollectionService:GetTagged("ShowPad") do
		if pad:IsA("BasePart") then
			add(
				"Show pad " .. tostring(pad:GetAttribute("PadId")),
				flat(pad.Position.X, pad.Position.Z),
				true,
				offsets({ { -2, -4 }, { 2, 4 } })
			)
		end
	end
	-- Quest objects: the rusted car's site on the Slag Flats and a spot beside the jump weight (the weight itself
	-- sits under a ramp, so the audit stands to its side).
	add(
		"Rusted car approach",
		flat(QuestObjects.FLATS_CAR.X + 8, QuestObjects.FLATS_CAR.Z),
		false,
		offsets({ { 0, -4 }, { 0, 4 } })
	)
	add(
		"Jump weight approach",
		flat(QuestObjects.jumpSpot().X + 8, QuestObjects.jumpSpot().Z),
		true,
		offsets({ { 0, -2 }, { 0, 2 } })
	)
	-- Teardown press: the yard approach beside the west heap and the six stand spots on the pad.
	add("Teardown press approach", flat(943, 1120), false, offsets({ { 0, -2 }, { 0, 2 } }))
	for index = 1, 6 do
		local spot = TeardownSpot.standSpot(index)
		add(
			"Teardown stand spot " .. index,
			flat(spot.X, spot.Z),
			false,
			offsets({ { 0, -1 }, { 0, 1 } })
		)
	end
	-- Winch posts: the person working the drum stands on bare ground (the mud patch audit covers the trucks).
	for _, site in Winch.SITES do
		add(
			"Winch post " .. site.id,
			flat(site.postX, site.postZ),
			false,
			offsets({ { -2, -2 }, { 2, 2 } })
		)
	end
	for _, neon in QuestObjects.NEON do
		add(
			"Neon letter " .. neon.letter .. " site",
			flat(neon.at.X, neon.at.Z - 4),
			false,
			offsets({ { -2, 0 }, { 2, 0 } })
		)
	end
	-- Off-road time trial boxes (the Lake Rust shore lap) must sit on bare, flat ground.
	for _, route in TimeTrials.routes do
		if route.offRoad == true then
			for index, box in route.boxes do
				add(
					route.id .. " box " .. index,
					flat(box.center.X, box.center.Z),
					true,
					offsets({ { -3, -3 }, { 3, 3 } })
				)
			end
		end
	end
	for _, plinth in CollectionService:GetTagged("GarageBeacon") do
		add(
			"Beacon approach " .. tostring(plinth:GetAttribute("RegionId")),
			flat(plinth:GetAttribute("ViewX") :: number, plinth:GetAttribute("ViewZ") :: number),
			true,
			offsets({ { 0, -2 }, { 0, 2 } })
		)
	end

	-- Salvage spots (SalvageSpots.luau): each marker must sit on bare ground with its footprint clear of roads.
	for _, spot in CollectionService:GetTagged("SalvageSpot") do
		-- Pit-floor spots (Level below 0) were checked against their own level when placed; the audit ground rule is y = 0.
		if spot:IsA("BasePart") and spot:GetAttribute("Level") == 0 then
			local half = if spot:GetAttribute("Kind") == "Wreck" then 8 else 3
			add(
				"Salvage spot " .. tostring(spot:GetAttribute("SpotId")),
				flat(spot.Position.X, spot.Position.Z),
				false,
				offsets({ { -half, -half }, { half, -half }, { -half, half }, { half, half } })
			)
		end
	end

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

local function rectOf(part: BasePart): (number, number, number, number)
	-- Axis-aligned footprint; every map building is built unrotated.
	local half = part.Size / 2
	return part.Position.X - half.X,
		part.Position.Z - half.Z,
		part.Position.X + half.X,
		part.Position.Z + half.Z
end

local function footprintPoints(x0: number, z0: number, x1: number, z1: number): { Vector3 }
	local points = {}
	local nx = math.max(1, math.ceil((x1 - x0) / 4))
	local nz = math.max(1, math.ceil((z1 - z0) / 4))
	for i = 0, nx do
		for j = 0, nz do
			if i == 0 or i == nx or j == 0 or j == nz then
				table.insert(
					points,
					Vector3.new(x0 + (x1 - x0) * i / nx, 0, z0 + (z1 - z0) * j / nz)
				)
			end
		end
	end
	return points
end

-- Every child of Map.Buildings: its solid parts (CanQuery true) may not sit on a road, on a player yard pad
-- (maximum size) or over a hub.
local function checkBuildings(map: Instance?, record: (string, Vector3, { string }) -> ())
	local buildings = map and map:FindFirstChild("Buildings")
	if not buildings then
		return
	end
	local maxSize = Yard.cellsFor(Yard.MAX_EXPANSIONS) * Yard.CELL
	for _, building in buildings:GetChildren() do
		local reasons: { string } = {}
		local seen: { [string]: boolean } = {}
		local function add(text: string)
			if not seen[text] then
				seen[text] = true
				table.insert(reasons, text)
			end
		end
		local parts: { BasePart } = {}
		if building:IsA("BasePart") then
			table.insert(parts, building)
		end
		for _, descendant in building:GetDescendants() do
			if descendant:IsA("BasePart") then
				table.insert(parts, descendant)
			end
		end
		local center = Vector3.zero
		for _, part in parts do
			if not part.CanQuery then
				continue -- signs, windows and other thin decor
			end
			center = part.Position
			local x0, z0, x1, z1 = rectOf(part)
			for _, point in footprintPoints(x0, z0, x1, z1) do
				local clearance, roadId = RoadsConfig.clearance(point)
				if clearance < 0 then
					add(string.format("%s sits on road %s", part.Name, tostring(roadId)))
					break
				end
			end
			for slot = 1, Yard.SLOT_COUNT do
				local origin = Yard.slotOrigin(slot)
				if
					x0 < origin.X + maxSize
					and x1 > origin.X
					and z0 < origin.Z + maxSize
					and z1 > origin.Z
				then
					add(string.format("%s overlaps the pad of yard slot %d", part.Name, slot))
				end
			end
			for _, hub in HUBS do
				local hx, hz = hub[2], hub[3]
				if hx >= x0 - 1 and hx <= x1 + 1 and hz >= z0 - 1 and hz <= z1 + 1 then
					add(string.format("%s covers hub %s", part.Name, tostring(hub[1])))
				end
			end
		end
		record("Building " .. building.Name, center, reasons)
	end
end

-- Every tree trunk in Map.Forest stays clear of every road; the MerchantSpot tag exists and has ground below it.
-- Every landmark (M5): its model exists and is tagged, it sits inside its region, a road is within ROAD_REACH, and
-- its footprint holds no solid part of any other model under Map.Buildings.
local function checkLandmarks(map: Instance?, record: (string, Vector3, { string }) -> ())
	local buildings = map and map:FindFirstChild("Buildings")
	local tagged: { [string]: Instance } = {}
	for _, instance in CollectionService:GetTagged("Landmark") do
		local id = instance:GetAttribute("LandmarkId")
		if typeof(id) == "string" then
			tagged[id] = instance
		end
	end
	for _, landmark in LandmarkConfig.list do
		local reasons: { string } = {}
		local position = landmark.position
		local model = tagged[landmark.id]
		if not model then
			table.insert(reasons, "model missing or not tagged Landmark")
		end
		local region = Regions.get(landmark.region)
		if region then
			if
				math.abs(position.X - region.center.X) > region.width / 2
				or math.abs(position.Z - region.center.Z) > region.depth / 2
			then
				table.insert(reasons, "outside region " .. landmark.region)
			end
		else
			table.insert(reasons, "unknown region " .. landmark.region)
		end
		local clearance, roadId = RoadsConfig.clearance(flat(position.X, position.Z))
		if clearance > LandmarkConfig.ROAD_REACH then
			table.insert(
				reasons,
				string.format(
					"nearest road %s is %.0f studs away (max %d)",
					tostring(roadId),
					clearance,
					LandmarkConfig.ROAD_REACH
				)
			)
		end
		if model and buildings then
			local params = OverlapParams.new()
			params.FilterType = Enum.RaycastFilterType.Include
			params.FilterDescendantsInstances = { buildings }
			local box = Vector3.new(landmark.footprint * 2, 60, landmark.footprint * 2)
			local seen: { [string]: boolean } = {}
			for _, part in
				Workspace:GetPartBoundsInBox(CFrame.new(position.X, 30, position.Z), box, params)
			do
				if part.CanQuery and not part:IsDescendantOf(model) then
					local owner = part:FindFirstAncestorWhichIsA("Model")
					local name = if owner then owner.Name else part.Name
					if not seen[name] then
						seen[name] = true
						table.insert(reasons, "footprint overlaps " .. name)
					end
				end
			end
		end
		record("Landmark " .. landmark.id, position, reasons)
	end
end

-- Region loot tables (item Z): every id is a real salvage object, every region has a table, and 200 seeded draws
-- land within 15 percent of each id's share, or three binomial standard deviations when that is wider (at 200 draws
-- 15 percent of a small share is inside plain sampling noise).
local function checkRegionLoot(record: (string, Vector3, { string }) -> ())
	local SAMPLE = 200
	for _, region in Regions.list do
		local reasons: { string } = {}
		local tableForRegion = RegionLoot.tables[region.id]
		if not tableForRegion then
			table.insert(reasons, "no loot table")
		else
			for id, weight in tableForRegion do
				if not SalvageObjects[id] then
					table.insert(reasons, "unknown salvage id " .. id)
				end
				if weight <= 0 then
					table.insert(reasons, "non-positive weight for " .. id)
				end
			end
			local counts = RegionLoot.sample(region.id, SAMPLE, 7)
			for id in tableForRegion do
				local want = RegionLoot.share(region.id, id)
				local got = (counts[id] or 0) / SAMPLE
				local allowed = math.max(want * 0.15, 3 * math.sqrt(want * (1 - want) / SAMPLE))
				if math.abs(got - want) > allowed then
					table.insert(
						reasons,
						string.format(
							"%s drew %.0f%% of %d, table says %.0f%%",
							id,
							got * 100,
							SAMPLE,
							want * 100
						)
					)
				end
			end
		end
		record("RegionLoot " .. region.id, region.center, reasons)
	end
end

-- Salvage spot counts per region (ECONOMY_CHECK E2): at least the planner's number, 12 studs apart, wreck spots
-- within reach of a road. Westfield's 45 includes the 18 spots WorldService makes in the starter field, so 27 here.
local function checkSalvageSpots(record: (string, Vector3, { string }) -> ())
	local counts: { [string]: number } = {}
	local wrecks: { [string]: number } = {}
	local spots: { BasePart } = {}
	for _, spot in CollectionService:GetTagged("SalvageSpot") do
		if spot:IsA("BasePart") then
			table.insert(spots, spot)
			local region = tostring(spot:GetAttribute("Region"))
			counts[region] = (counts[region] or 0) + 1
			if spot:GetAttribute("Kind") == "Wreck" then
				wrecks[region] = (wrecks[region] or 0) + 1
			end
		end
	end
	for _, zone in SalvageSpots.ZONES do
		local reasons: { string } = {}
		local have = counts[zone.id] or 0
		if have < zone.count then
			table.insert(reasons, string.format("%d spots (need %d)", have, zone.count))
		end
		record(
			string.format("Salvage spots %s %d (%d wreck)", zone.id, have, wrecks[zone.id] or 0),
			Vector3.zero,
			reasons
		)
	end
	local tooClose: { string } = {}
	for i = 1, #spots do
		for j = i + 1, #spots do
			if (spots[i].Position - spots[j].Position).Magnitude < 11.5 then
				table.insert(tooClose, tostring(spots[i]:GetAttribute("SpotId")))
			end
		end
	end
	record("Salvage spots 12 studs apart", Vector3.zero, tooClose)
end

-- Arrival banner taglines: every region has one that fits a phone line. Timing boxes: every Speedway box is on the
-- oval road, the lap ends where it starts, and the Stunt Park lanes match the park the way it was built.
local function checkTimingAndTaglines(record: (string, Vector3, { string }) -> ())
	for _, region in Regions.list do
		local reasons: { string } = {}
		local line = RegionTaglines.get(region.id)
		if not line then
			table.insert(reasons, "no tagline")
		elseif #line.tagline > 48 then
			table.insert(reasons, string.format("tagline is %d characters (max 48)", #line.tagline))
		end
		record("Tagline " .. region.id, region.center, reasons)
	end

	for _, route in TimeTrials.routes do
		local reasons: { string } = {}
		local boxes = route.boxes
		if #boxes < 3 then
			table.insert(reasons, "fewer than 3 boxes")
		end
		for _, box in boxes do
			local clearance = RoadsConfig.clearance(Vector3.new(box.center.X, 0, box.center.Z))
			if clearance > 1 and route.offRoad ~= true then
				table.insert(
					reasons,
					string.format("%s is %.1f studs off the road", box.name, clearance)
				)
			end
			if not TimeTrials.contains(box, box.center) then
				table.insert(reasons, box.name .. " does not contain its own centre")
			end
		end
		if route.kind == "lap" and boxes[1] and boxes[#boxes] then
			local gap = (boxes[1].center - boxes[#boxes].center).Magnitude
			if gap > 1 then
				table.insert(
					reasons,
					string.format("lap ends %.1f studs from where it starts", gap)
				)
			end
		end
		record(
			"Time trial route " .. route.id,
			boxes[1] and boxes[1].center or Vector3.zero,
			reasons
		)
	end

	local laneReasons: { string } = {}
	for index, data in TimeTrials.laneData do
		local built = StuntPark.LANES[index]
		if not built then
			table.insert(laneReasons, "no built lane " .. index)
		elseif
			built.x ~= TimeTrials.STUNT_CENTER_X + data.dx
			or built.angle ~= data.angle
			or built.length ~= data.length
			or built.gap ~= data.gap
			or built.landAngle ~= data.landAngle
		then
			table.insert(laneReasons, "lane " .. index .. " differs from StuntPark.LANES")
		end
	end
	if StuntPark.START_Z ~= TimeTrials.STUNT_START_Z then
		table.insert(laneReasons, "START_Z differs from StuntPark")
	end
	record("Stunt jump zones match the park", Vector3.zero, laneReasons)
end

-- Winch recovery sites (Config/Winch, UPDATE25_AND_3_SPECS B1): the stuck truck must start inside its mud patch, the
-- post must stand on the patch edge (at most 1 stud inside it, so the drum is workable on foot), and the cable must
-- reach (at most MAX_LENGTH minus 5 between post and truck).
local function checkWinchSites(record: (string, Vector3, { string }) -> ())
	for _, site in Winch.SITES do
		local reasons: { string } = {}
		local wreck = Vector3.new(site.wreckX, 0, site.wreckZ)
		local post = Vector3.new(site.postX, 0, site.postZ)
		if not Terrain.inMud(wreck.X, wreck.Z) then
			table.insert(reasons, "the stuck truck starts outside every mud patch")
		end
		if
			Terrain.inMud(post.X, post.Z)
			and Terrain.inMud(post.X + (if post.X > wreck.X then 1 else -1), post.Z)
		then
			table.insert(reasons, "the post stands more than 1 stud inside the mud")
		end
		if (post - wreck).Magnitude > Winch.MAX_LENGTH - 5 then
			table.insert(reasons, "the post is too far for the cable")
		end
		record("Winch site " .. site.id, post, reasons)
	end
end

-- Road shoulders for happenings (UPDATE25_AND_3_SPECS B3): every road that sits at ground level needs enough bare
-- verge for a broken-down car or spilled scrap. Checks the candidate spots every 40 studs on both sides (RoadShoulders);
-- a road passes with at least 6 usable spots (or a quarter of its candidates on a short road).
local MIN_SHOULDER_SPOTS = 6

local function checkShoulders(map: Instance?, record: (string, Vector3, { string }) -> ())
	if not map then
		return
	end
	for _, road in RoadsConfig.list do
		local spots = RoadShoulders.spots(road)
		-- Short town streets (fewer than 6 candidates, under about 120 studs) cannot host a spawn 150 studs ahead and
		-- happenings never spawn in a town centre, so they are skipped.
		if #spots >= MIN_SHOULDER_SPOTS then
			local usable = 0
			local reasonCount: { [string]: number } = {}
			for _, spot in spots do
				local problem = RoadShoulders.problem(spot, map)
				if problem == nil then
					usable += 1
				else
					local key = string.gsub(problem, "[%d%.%-]+", "#")
					reasonCount[key] = (reasonCount[key] or 0) + 1
				end
			end
			local need = math.min(MIN_SHOULDER_SPOTS, math.ceil(#spots / 4))
			local reasons: { string } = {}
			if usable < need then
				local parts = {}
				for key, count in reasonCount do
					table.insert(parts, string.format("%s x%d", key, count))
				end
				table.insert(
					reasons,
					string.format(
						"only %d of %d shoulder spots usable (need %d): %s",
						usable,
						#spots,
						need,
						table.concat(parts, ", ")
					)
				)
			end
			record("Shoulders " .. road.id, spots[1].position, reasons)
		end
	end
end

-- The Sell Pad lift path (UPDATE1_SPECS U3): a ray dropped from just under the crane boom (y 17) over the pad centre
-- and its four corners must reach the ground without touching anything, so the magnet can lift parts out of a bed.
local function checkSellPadLiftPath(map: Instance?, record: (string, Vector3, { string }) -> ())
	local reasons: { string } = {}
	if map then
		local params = RaycastParams.new()
		params.FilterType = Enum.RaycastFilterType.Include
		params.FilterDescendantsInstances = { map }
		local pad = SellPadCrane.PAD
		for _, o in { { 0, 0 }, { -5, -5 }, { 5, -5 }, { -5, 5 }, { 5, 5 } } do
			local hit = Workspace:Raycast(
				Vector3.new(pad.X + o[1], 17, pad.Z + o[2]),
				Vector3.new(0, -30, 0),
				params
			)
			if hit and hit.Position.Y > GROUND_TOLERANCE then
				table.insert(
					reasons,
					string.format(
						"%s at height %.1f over the pad",
						hit.Instance.Name,
						hit.Position.Y
					)
				)
			end
		end
	end
	record("Sell Pad lift path clear", SellPadCrane.PAD, reasons)
end

local function checkForest(map: Instance?, record: (string, Vector3, { string }) -> ())
	local forest = map and map:FindFirstChild("Forest")
	if not forest then
		return
	end
	local reasons: { string } = {}
	local trunks = 0
	local worst = math.huge
	for _, descendant in forest:GetDescendants() do
		if descendant.Name == "Trunk" and descendant:IsA("BasePart") then
			trunks += 1
			local clearance, roadId =
				RoadsConfig.clearance(Vector3.new(descendant.Position.X, 0, descendant.Position.Z))
			worst = math.min(worst, clearance)
			if clearance < FOREST_TRUNK_CLEAR and #reasons < 5 then
				table.insert(
					reasons,
					string.format(
						"trunk at (%.0f, %.0f) is %.1f studs from road %s",
						descendant.Position.X,
						descendant.Position.Z,
						clearance,
						tostring(roadId)
					)
				)
			end
		end
	end
	if trunks == 0 then
		table.insert(reasons, "no trees were built")
	end
	record(
		string.format(
			"Forest trunks %d (closest to a road %.1f)",
			trunks,
			if trunks > 0 then worst else 0
		),
		Vector3.zero,
		reasons
	)

	local spots = CollectionService:GetTagged("MerchantSpot")
	local spotReasons: { string } = {}
	if #spots == 0 then
		table.insert(spotReasons, "no part tagged MerchantSpot")
	end
	for _, spot in spots do
		if spot:IsA("BasePart") then
			local params = RaycastParams.new()
			params.FilterType = Enum.RaycastFilterType.Include
			params.FilterDescendantsInstances = if map then { map } else {}
			local hit = Workspace:Raycast(
				spot.Position + Vector3.new(0, 20, 0),
				Vector3.new(0, -60, 0),
				params
			)
			if not hit or math.abs(hit.Position.Y) > 1 then
				table.insert(spotReasons, "no ground under " .. spot:GetFullName())
			end
		end
	end
	record(
		"Merchant spot",
		if #spots > 0 and spots[1]:IsA("BasePart")
			then (spots[1] :: BasePart).Position
			else Vector3.zero,
		spotReasons
	)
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
		local turn = if road.straight then 0 else maxTurnDegrees(RoadsConfig.polyline(road))
		if turn > MAX_TURN_DEGREES then
			table.insert(
				reasons,
				string.format("sharpest turn %.1f degrees (max %d)", turn, MAX_TURN_DEGREES)
			)
		end
		record("Road shape " .. road.id, road.points[1], reasons)
	end

	-- Road grade: no segment steeper than RoadsConfig.GRADE_LIMIT (rise over flat run).
	local steepest: { [string]: number } = {}
	for _, seg in RoadsConfig.segments() do
		local run = math.sqrt((seg.b.X - seg.a.X) ^ 2 + (seg.b.Z - seg.a.Z) ^ 2)
		if run > 0.5 then
			local grade = math.abs(seg.b.Y - seg.a.Y) / run
			if grade > (steepest[seg.roadId] or 0) then
				steepest[seg.roadId] = grade
			end
		end
	end
	for _, road in RoadsConfig.list do
		local reasons: { string } = {}
		local grade = steepest[road.id] or 0
		if grade > RoadsConfig.GRADE_LIMIT then
			table.insert(
				reasons,
				string.format(
					"steepest grade %.0f%% (max %.0f%%)",
					grade * 100,
					RoadsConfig.GRADE_LIMIT * 100
				)
			)
		end
		if verbose and grade > 0.03 then
			print(string.format("[MapAudit] grade %s: steepest %.1f%%", road.id, grade * 100))
		end
		record("Road grade " .. road.id, road.points[1], reasons)
	end

	-- Every hub must be reachable by road.
	for _, hub in HUBS do
		local reasons: { string } = {}
		local position = flat(hub[2], hub[3])
		local clearance, roadId = RoadsConfig.clearance(position)
		if clearance > HUB_ROAD_REACH then
			table.insert(
				reasons,
				string.format(
					"nearest road %s is %.0f studs away (max %d)",
					tostring(roadId),
					clearance,
					HUB_ROAD_REACH
				)
			)
		end
		record("Road access " .. tostring(hub[1]), position, reasons)
	end

	-- Every barn spot must have a trail close by.
	for i, spot in Barn.SPOTS do
		local reasons: { string } = {}
		local clearance, roadId = RoadsConfig.clearance(flat(spot.X, spot.Z))
		if clearance > BARN_TRAIL_REACH then
			table.insert(
				reasons,
				string.format(
					"nearest road %s is %.0f studs away (max %d)",
					tostring(roadId),
					clearance,
					BARN_TRAIL_REACH
				)
			)
		end
		record(string.format("Barn trail reach %d", i), spot, reasons)
	end

	checkBuildings(map, record)
	checkForest(map, record)
	checkLandmarks(map, record)
	checkRegionLoot(record)
	checkSalvageSpots(record)
	checkSellPadLiftPath(map, record)
	checkWinchSites(record)
	checkShoulders(map, record)
	checkTimingAndTaglines(record)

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
