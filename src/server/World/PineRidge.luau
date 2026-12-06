--!strict
-- Pine Ridge: the forest region (map lane M4), centred on (-850, 1350), roughly x -1350..-350, z 850..1850.
--   * a lumber camp beside RidgeTrail, an abandoned garage cluster at the end of OldGarageRoad
--   * the burnt barn clearing at the end of RidgeTrail, with a clue sign about where the REAL barn is
--   * a hidden merchant clearing at the end of HiddenPath (an invisible part tagged "MerchantSpot", empty for now)
--   * a forest of cheap trees (a trunk and two stacked cylinder crowns), built in chunked Models
-- The roads themselves (RidgeTrail, OldGarageRoad, HiddenPath, BarnTrailEast, BarnTrailWest) are data in
-- Config/Roads. Trees keep 12 studs off every road (4 off the hidden path) and out of every clearing, so a
-- truck never has to push through a trunk to reach a camp or a barn.

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local PineDetail = require(script.Parent.PineDetail)
local Props = require(script.Parent.Props)

local LandmarkConfig = require(ReplicatedStorage.Shared.Config.Landmarks)
local Regions = require(ReplicatedStorage.Shared.Config.Regions)
local RoadsConfig = require(ReplicatedStorage.Shared.Config.Roads)

local PineRidge = {}

-- Clue sign text lives here so the planner can reword it without touching any layout code.
PineRidge.CLUE_TEXT = "NOT THIS BARN.\nTHE RED ONE WAITS WHERE THE TRAIL RUNS OUT OF ROAD."

local TREE_SEED = 4104
local CELL = 30 -- candidate grid spacing for trees
local KEEP_CHANCE = 0.6
local ROAD_CLEAR = 12
local PATH_CLEAR = 4
local EDGE_MARGIN = 8
local CHUNK = 125 -- one Model per CHUNK x CHUNK studs of forest

local TRUNK = Color3.fromRGB(92, 64, 44)
local GREENS = {
	Color3.fromRGB(34, 78, 44),
	Color3.fromRGB(40, 90, 50),
	Color3.fromRGB(30, 68, 46),
	Color3.fromRGB(48, 98, 52),
}
local DARK = Color3.fromRGB(46, 50, 56)
local WHITE = Color3.fromRGB(240, 240, 235)
local WOOD = Color3.fromRGB(128, 94, 60)
local WEATHERED = Color3.fromRGB(104, 92, 80)
local SOLID: Props.PartOptions = { collide = true, query = true }

type Clearing = { x: number, z: number, radius: number }

-- No trees inside these circles (each one covers its buildings and the end of its trail).
local CLEARINGS: { Clearing } = {
	{ x = -868, z = 1385, radius = 44 }, -- lumber camp
	{ x = -1130, z = 1735, radius = 62 }, -- barn clearing
	{ x = -470, z = 1535, radius = 48 }, -- abandoned garages
	{ x = -1160, z = 1330, radius = 30 }, -- merchant clearing
	{ x = -352, z = 1368, radius = 24 }, -- entrance sign
}

local function newModel(parent: Instance, name: string): Model
	local model = Instance.new("Model")
	model.Name = name
	model.ModelStreamingMode = Enum.ModelStreamingMode.Atomic
	model:SetAttribute("Region", "PineRidge")
	model.Parent = parent
	return model
end

-- A log lying along X.
local function log(model: Model, x: number, y: number, z: number, length: number, diameter: number)
	local part = Props.part(
		model,
		"Log",
		Vector3.new(length, diameter, diameter),
		CFrame.new(x, y, z),
		Color3.fromRGB(116, 82, 52),
		{ collide = true, query = true, material = Enum.Material.Wood }
	)
	part.Shape = Enum.PartType.Cylinder
end

local function logPile(model: Model, x: number, z: number)
	-- Three on the ground, two on top, one on the peak: 6 studs wide.
	for i = -1, 1 do
		log(model, x, 1, z + i * 2, 12, 2)
	end
	log(model, x, 2.7, z - 1, 12, 2)
	log(model, x, 2.7, z + 1, 12, 2)
	log(model, x, 4.4, z, 12, 2)
end

local function buildSawmill(buildings: Instance)
	local model = newModel(buildings, "Building_Sawmill")
	-- Footprint x -880..-856, z 1364..1388; the door and sign face the trail (west).
	Props.part(
		model,
		"Body",
		Vector3.new(24, 12, 24),
		CFrame.new(-868, 6, 1376),
		WOOD,
		{ collide = true, query = true, material = Enum.Material.Wood }
	)
	Props.part(
		model,
		"Roof",
		Vector3.new(26, 1, 26),
		CFrame.new(-868, 12.5, 1376),
		DARK,
		{ collide = true, query = true, material = Enum.Material.Metal }
	)
	Props.part(model, "Door", Vector3.new(0.3, 8, 7), CFrame.new(-880.1, 4, 1376), DARK)
	Props.sign(
		model,
		"Sign",
		"PINE RIDGE LUMBER",
		Vector3.new(20, 2.4, 0.4),
		Vector3.new(-880.2, 10, 1376),
		Vector3.new(-1, 0, 0),
		DARK,
		WHITE
	)
	-- Log yard: x -884..-852, z 1396..1416.
	logPile(model, -868, 1402)
	logPile(model, -868, 1411)
end

local function buildGarages(buildings: Instance, props: Instance)
	local model = newModel(buildings, "Building_AbandonedGarages")
	-- Three 20 x 20 garages, fronts facing the road end at z 1526.
	for i, cx in { -500, -470, -440 } do
		Props.part(
			model,
			"Body",
			Vector3.new(20, 11, 20),
			CFrame.new(cx, 5.5, 1536),
			WEATHERED,
			{ collide = true, query = true, material = Enum.Material.Concrete }
		)
		-- A sagging roof: tilted a little, different for each garage.
		Props.part(
			model,
			"Roof",
			Vector3.new(22, 0.8, 22),
			CFrame.new(cx, 11.6, 1536) * CFrame.Angles(math.rad(2 + i * 2), 0, math.rad(i * 2 - 4)),
			Color3.fromRGB(70, 62, 56),
			{ collide = true, query = true, material = Enum.Material.Metal }
		)
		if i == 2 then
			-- The middle door is gone: a black opening.
			Props.part(
				model,
				"Opening",
				Vector3.new(14, 8.5, 0.3),
				CFrame.new(cx, 4.25, 1525.8),
				Color3.new(0, 0, 0)
			)
		else
			-- A door hanging off its rail.
			Props.part(
				model,
				"BrokenDoor",
				Vector3.new(14, 8.5, 0.4),
				CFrame.new(cx + (i - 2) * 3, 4.1, 1525.7)
					* CFrame.Angles(0, 0, math.rad((i - 2) * 6)),
				Color3.fromRGB(94, 86, 78)
			)
		end
	end
	Props.sign(
		model,
		"FadedSign",
		"GAR  GE",
		Vector3.new(16, 2.4, 0.4),
		Vector3.new(-470, 14.5, 1525.5),
		Vector3.new(0, 0, -1),
		Color3.fromRGB(72, 64, 56),
		Color3.fromRGB(190, 170, 120)
	)
	-- A rusted truck left in the weeds beside the lot.
	local rust = Color3.fromRGB(122, 70, 46)
	Props.part(model, "TruckBed", Vector3.new(7, 3, 10), CFrame.new(-520, 2.2, 1512), rust, SOLID)
	Props.part(model, "TruckCab", Vector3.new(7, 4, 5), CFrame.new(-520, 3.2, 1504.5), rust, SOLID)
	-- Gravel lot (thin and flat, no collision).
	Props.part(
		props,
		"GarageLot",
		Vector3.new(96, 0.1, 54),
		CFrame.new(-470, 0.05, 1538),
		Color3.fromRGB(104, 96, 84)
	)
end

local function buildBurntBarn(buildings: Instance, props: Instance)
	local model = newModel(buildings, "Building_BurntBarn")
	local char = Color3.fromRGB(38, 30, 28)
	-- Footprint x -1165..-1139, z 1730..1752: three walls (the front is open toward the trail) and a collapsed roof.
	local cx, cz = -1152, 1741
	Props.part(
		model,
		"WallBack",
		Vector3.new(26, 12, 1),
		CFrame.new(cx, 6, 1752),
		char,
		{ collide = true, query = true, material = Enum.Material.Wood }
	)
	Props.part(
		model,
		"WallWest",
		Vector3.new(1, 12, 22),
		CFrame.new(-1165, 6, cz),
		char,
		{ collide = true, query = true, material = Enum.Material.Wood }
	)
	Props.part(
		model,
		"WallEast",
		Vector3.new(1, 7, 22),
		CFrame.new(-1139, 3.5, cz),
		char,
		{ collide = true, query = true, material = Enum.Material.Wood }
	)
	Props.part(
		model,
		"CollapsedRoof",
		Vector3.new(24, 0.8, 12),
		CFrame.new(cx, 3.2, 1746) * CFrame.Angles(math.rad(-24), 0, math.rad(6)),
		char,
		{ material = Enum.Material.Wood }
	)
	Props.cylinder(
		props,
		"ScorchedGround",
		0.1,
		44,
		Vector3.new(cx, 0, cz),
		Color3.fromRGB(34, 38, 30)
	)

	-- The clue sign: two posts and a board, facing the people who arrive up the trail from the south-east.
	local board = Vector3.new(-1100, 7, 1726)
	local outward = Vector3.new(0.4, 0, -0.9)
	for _, offset in { -5, 5 } do
		local side = Vector3.new(0.9, 0, 0.4) * offset
		Props.cylinder(
			model,
			"SignPost",
			7,
			0.9,
			Vector3.new(board.X + side.X, 0, board.Z + side.Z),
			DARK,
			SOLID
		)
	end
	Props.sign(
		model,
		"ClueSign",
		PineRidge.CLUE_TEXT,
		Vector3.new(14, 5, 0.5),
		board,
		outward,
		Color3.fromRGB(70, 52, 38),
		Color3.fromRGB(235, 220, 190)
	)
end

-- The hidden merchant clearing. The invisible MerchantSpot part is where the build lane can later put a
-- travelling merchant; for now only the stage dressing exists.
local function buildMerchantClearing(props: Instance)
	local model = Instance.new("Model")
	model.Name = "MerchantClearing"
	model.Parent = props
	local cx, cz = -1160, 1330
	for i = 1, 8 do
		local angle = (i / 8) * math.pi * 2
		local size = 4 + (i % 3)
		Props.part(
			model,
			"Rock",
			Vector3.new(size, size * 0.8, size),
			CFrame.new(cx + math.cos(angle) * 14, size * 0.4, cz + math.sin(angle) * 14),
			Color3.fromRGB(104, 100, 94),
			{ collide = true, material = Enum.Material.Slate }
		)
	end
	-- A stump for a counter, two crates and a lantern post.
	Props.cylinder(model, "Stump", 1.4, 3.4, Vector3.new(cx, 0, cz), WOOD, { collide = true })
	Props.part(
		model,
		"Crate",
		Vector3.new(3, 3, 3),
		CFrame.new(cx + 4, 1.5, cz + 2),
		WOOD,
		{ collide = true }
	)
	Props.part(
		model,
		"Crate",
		Vector3.new(3, 3, 3),
		CFrame.new(cx + 4.5, 1.5, cz - 1.8),
		WOOD,
		{ collide = true }
	)
	Props.cylinder(
		model,
		"LanternPost",
		7,
		0.5,
		Vector3.new(cx - 5, 0, cz),
		DARK,
		{ collide = true }
	)
	Props.part(
		model,
		"Lantern",
		Vector3.new(1, 1.2, 1),
		CFrame.new(cx - 5, 7.4, cz),
		Color3.fromRGB(255, 190, 110),
		{ material = Enum.Material.Neon }
	)
	local spot = Props.part(
		model,
		"MerchantSpot",
		Vector3.new(6, 1, 6),
		CFrame.new(cx, 0.5, cz + 5),
		Color3.fromRGB(255, 255, 255),
		{ transparency = 1 }
	)
	spot:SetAttribute("SpotId", "PineRidgeMerchant")
	CollectionService:AddTag(spot, "MerchantSpot")
end

-- "PINE RIDGE" on two posts beside the forest highway, facing traffic that arrives from the east.
local function buildEntranceSign(props: Instance)
	for _, z in { 1356, 1380 } do
		Props.cylinder(props, "SignPost", 8, 1, Vector3.new(-352, 0, z), DARK, { collide = true })
	end
	Props.sign(
		props,
		"GateSign_PineRidge",
		"PINE RIDGE",
		Vector3.new(30, 5, 0.6),
		Vector3.new(-352.6, 9, 1368),
		Vector3.new(1, 0, 0),
		Color3.fromRGB(40, 70, 48),
		WHITE
	)
end

local function chunkModel(
	forest: Instance,
	chunks: { [string]: Model },
	region: Regions.Region,
	x: number,
	z: number
): Model
	local i = math.floor((x - (region.center.X - region.width / 2)) / CHUNK)
	local j = math.floor((z - (region.center.Z - region.depth / 2)) / CHUNK)
	local key = i .. "_" .. j
	local model = chunks[key]
	if not model then
		model = Instance.new("Model")
		model.Name = "Forest_" .. key
		model.ModelStreamingMode = Enum.ModelStreamingMode.Atomic
		model.Parent = forest
		chunks[key] = model
	end
	return model :: Model
end

local function plant(model: Model, x: number, z: number, rng: Random)
	local height = rng:NextNumber(14, 22)
	local trunkHeight = height * 0.4
	local trunkWidth = rng:NextNumber(1.3, 2)
	local green = GREENS[rng:NextInteger(1, #GREENS)]
	local crown = rng:NextNumber(8, 11)
	local lowerHeight = height * 0.42
	Props.cylinder(
		model,
		"Trunk",
		trunkHeight,
		trunkWidth,
		Vector3.new(x, 0, z),
		TRUNK,
		{ collide = true }
	)
	Props.cylinder(model, "Crown", lowerHeight, crown, Vector3.new(x, trunkHeight * 0.8, z), green)
	Props.cylinder(
		model,
		"CrownTop",
		height * 0.36,
		crown * 0.6,
		Vector3.new(x, trunkHeight * 0.8 + lowerHeight * 0.7, z),
		green
	)
end

-- Returns the number of trees planted.
local function buildForest(map: Instance, region: Regions.Region): number
	local forest = Instance.new("Folder")
	forest.Name = "Forest"
	forest.Parent = map
	local chunks: { [string]: Model } = {}
	local rng = Random.new(TREE_SEED)
	local minX = region.center.X - region.width / 2 + EDGE_MARGIN
	local maxX = region.center.X + region.width / 2 - EDGE_MARGIN
	local minZ = region.center.Z - region.depth / 2 + EDGE_MARGIN
	local maxZ = region.center.Z + region.depth / 2 - EDGE_MARGIN
	local count = 0
	local gx = minX
	while gx <= maxX do
		local gz = minZ
		while gz <= maxZ do
			-- Always draw the same numbers so the forest is the same on every server.
			local x = gx + rng:NextNumber(-10, 10)
			local z = gz + rng:NextNumber(-10, 10)
			local keep = rng:NextNumber() <= KEEP_CHANCE
			gz += CELL
			if not keep or x < minX or x > maxX or z < minZ or z > maxZ then
				continue
			end
			local clearance, roadId = RoadsConfig.clearance(Vector3.new(x, 0, z))
			local needed = if roadId == "HiddenPath" then PATH_CLEAR else ROAD_CLEAR
			if clearance < needed then
				continue
			end
			local inClearing = false
			for _, clearing in CLEARINGS do
				local dx, dz = x - clearing.x, z - clearing.z
				if dx * dx + dz * dz < clearing.radius * clearing.radius then
					inClearing = true
					break
				end
			end
			if not inClearing then
				for _, landmark in LandmarkConfig.list do
					if landmark.region == "PineRidge" then
						local dx, dz = x - landmark.position.X, z - landmark.position.Z
						local keepOut = landmark.footprint + 8
						if dx * dx + dz * dz < keepOut * keepOut then
							inClearing = true
							break
						end
					end
				end
			end
			if inClearing then
				continue
			end
			plant(chunkModel(forest, chunks, region, x, z), x, z, rng)
			count += 1
		end
		gx += CELL
	end
	return count
end

function PineRidge.build(map: Instance)
	local region = Regions.get("PineRidge")
	if not region then
		warn("[PineRidge] region missing from Config/Regions")
		return
	end
	local buildings = map:FindFirstChild("Buildings")
	if not buildings then
		local made = Instance.new("Folder")
		made.Name = "Buildings"
		made.Parent = map
		buildings = made
	end
	local props = map:FindFirstChild("Props")
	if not props then
		local made = Instance.new("Folder")
		made.Name = "Props"
		made.Parent = map
		props = made
	end
	local b = buildings :: Instance
	local p = props :: Instance

	buildSawmill(b)
	buildGarages(b, p)
	buildBurntBarn(b, p)
	buildMerchantClearing(p)
	buildEntranceSign(p)
	PineDetail.build(p)
	local trees = buildForest(map, region)
	map:SetAttribute("PineRidgeTrees", trees)
end

return PineRidge
