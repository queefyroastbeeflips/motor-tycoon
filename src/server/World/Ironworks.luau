--!strict
-- Ironworks: the heavy industrial district (map lane M3), centred on (900, 1300), roughly x 450..1350, z 950..1650.
--   * a gate house and an arch over the avenue, a wide avenue north from the gate road (Config/Roads)
--   * two fenced scrapyards: one OPEN, one LOCKED (its gate part carries RequiresTier = 3 for the build lane to enforce)
--   * a warehouse row with loading docks along the dock road, a container yard, a foundry with smoking stacks
--   * the Industrial Materials Buyer office, and lamp posts that glow at night
-- Everything is decor and map props: no gameplay hooks beyond the attributes noted here. Buildings are Atomic
-- Models under Map.Buildings (MapAudit checks their solid parts against roads, yards and hubs).
-- The Cargo Spill anchor is not here: the spill site sits on Main Street (z -84), the road to this gate.

local Props = require(script.Parent.Props)
local IronworksDetail = require(script.Parent.IronworksDetail)

local Ironworks = {}

local CONCRETE = Color3.fromRGB(150, 152, 150)
local DARK = Color3.fromRGB(46, 50, 56)
local WHITE = Color3.fromRGB(240, 240, 235)
local RUST = Color3.fromRGB(150, 82, 52)
local SAFETY = Color3.fromRGB(240, 190, 40)
local WALL_COLORS = {
	Color3.fromRGB(120, 128, 138),
	Color3.fromRGB(104, 124, 150),
	Color3.fromRGB(160, 148, 120),
	Color3.fromRGB(132, 100, 84),
}
local CONTAINER_COLORS = {
	Color3.fromRGB(168, 70, 52),
	Color3.fromRGB(60, 96, 150),
	Color3.fromRGB(70, 120, 84),
	Color3.fromRGB(210, 205, 195),
	Color3.fromRGB(196, 150, 60),
}

local SOLID: Props.PartOptions = { collide = true, query = true }

local function newModel(parent: Instance, name: string): Model
	local model = Instance.new("Model")
	model.Name = name
	model.ModelStreamingMode = Enum.ModelStreamingMode.Atomic
	model:SetAttribute("Region", "Ironworks")
	model.Parent = parent
	return model
end

-- A thin axis-aligned wall between two points (fence panels). Collides and is queryable.
local function wall(
	parent: Instance,
	name: string,
	x0: number,
	z0: number,
	x1: number,
	z1: number,
	height: number,
	color: Color3
)
	local width = math.max(math.abs(x1 - x0), 0.8)
	local depth = math.max(math.abs(z1 - z0), 0.8)
	Props.part(
		parent,
		name,
		Vector3.new(width, height, depth),
		CFrame.new((x0 + x1) / 2, height / 2, (z0 + z1) / 2),
		color,
		{ collide = true, query = true, material = Enum.Material.Metal }
	)
end

-- Fenced yard: east, north and south walls, and a west wall (facing the avenue) with a gate gap when `open`.
local GATE_GAP = 30
local FENCE_HEIGHT = 4

local function fenceYard(
	model: Model,
	x0: number,
	z0: number,
	x1: number,
	z1: number,
	open: boolean,
	color: Color3
)
	wall(model, "FenceSouth", x0, z0, x1, z0, FENCE_HEIGHT, color)
	wall(model, "FenceNorth", x0, z1, x1, z1, FENCE_HEIGHT, color)
	wall(model, "FenceEast", x1, z0, x1, z1, FENCE_HEIGHT, color)
	local mid = (z0 + z1) / 2
	if open then
		wall(model, "FenceWestA", x0, z0, x0, mid - GATE_GAP / 2, FENCE_HEIGHT, color)
		wall(model, "FenceWestB", x0, mid + GATE_GAP / 2, x0, z1, FENCE_HEIGHT, color)
	else
		wall(model, "FenceWest", x0, z0, x0, z1, FENCE_HEIGHT, color)
	end
end

-- A stack of crushed cars (two or three slabs).
local function carStack(model: Model, x: number, z: number, count: number, seed: number)
	local colors = {
		Color3.fromRGB(128, 76, 56),
		Color3.fromRGB(96, 100, 108),
		Color3.fromRGB(60, 84, 120),
		Color3.fromRGB(150, 140, 100),
	}
	for i = 1, count do
		Props.part(
			model,
			"CrushedCar",
			Vector3.new(8, 2.4, 4.5),
			CFrame.new(x, 1.2 + (i - 1) * 2.4, z),
			colors[((seed + i) % #colors) + 1],
			{ collide = true, query = true, material = Enum.Material.Metal }
		)
	end
end

local function scrapHeap(model: Model, x: number, z: number)
	local rock = { collide = true, query = true, material = Enum.Material.Slate }
	Props.part(
		model,
		"Heap",
		Vector3.new(12, 4, 9),
		CFrame.new(x, 2, z),
		Color3.fromRGB(88, 70, 62),
		rock
	)
	Props.part(
		model,
		"HeapTop",
		Vector3.new(7, 3, 5),
		CFrame.new(x + 1, 5.5, z),
		Color3.fromRGB(110, 86, 70),
		rock
	)
end

-- The open scrapyard: gate faces the avenue, crushed cars, scrap heaps, a crane and a site shed.
local function buildOpenYard(buildings: Instance)
	local model = newModel(buildings, "Building_ScrapyardOpen")
	model:SetAttribute("ScrapyardId", "Open")
	local x0, z0, x1, z1 = 896, 1090, 996, 1170
	fenceYard(model, x0, z0, x1, z1, true, RUST)
	for i, x in { 930, 950, 970 } do
		carStack(model, x, 1102, 2 + (i % 2), i)
		carStack(model, x, 1158, 3 - (i % 2), i + 1)
	end
	scrapHeap(model, 942, 1130)
	scrapHeap(model, 976, 1130)
	-- Crane: mast, then a boom that reaches over the heaps (the boom is up out of the way, no collision).
	Props.cylinder(model, "CraneMast", 24, 2, Vector3.new(985, 0, 1105), SAFETY, SOLID)
	Props.part(model, "CraneBoom", Vector3.new(26, 1.2, 1.2), CFrame.new(972, 24.6, 1105), SAFETY)
	Props.part(model, "CraneCab", Vector3.new(3, 3, 3), CFrame.new(985, 22.5, 1105), DARK)
	-- Site shed in the north-east corner.
	Props.part(
		model,
		"Shed",
		Vector3.new(10, 7, 16),
		CFrame.new(989, 3.5, 1157),
		Color3.fromRGB(120, 124, 128),
		{ collide = true, query = true, material = Enum.Material.Metal }
	)
	-- Gate posts and the sign over the opening (text faces the avenue).
	for _, z in { 1113, 1147 } do
		Props.cylinder(model, "GatePost", 10, 1, Vector3.new(x0 + 1, 0, z), DARK, SOLID)
	end
	Props.sign(
		model,
		"Sign",
		"IRONWORKS SCRAPYARD - OPEN",
		Vector3.new(36, 4, 0.6),
		Vector3.new(x0 + 0.2, 10, 1130),
		Vector3.new(-1, 0, 0),
		DARK,
		SAFETY
	)
end

-- The locked scrapyard: the west wall is closed by a gate part with RequiresTier = 3 (the build lane can
-- enforce it later, for example by removing the gate once the tier is reached).
local function buildLockedYard(buildings: Instance)
	local model = newModel(buildings, "Building_ScrapyardLocked")
	model:SetAttribute("ScrapyardId", "Locked")
	model:SetAttribute("RequiresTier", 3)
	local x0, z0, x1, z1 = 896, 1190, 996, 1270
	fenceYard(model, x0, z0, x1, z1, false, Color3.fromRGB(96, 98, 104))
	local mid = (z0 + z1) / 2
	local gate = Props.part(
		model,
		"LockedGate",
		Vector3.new(1.2, 5, GATE_GAP),
		CFrame.new(x0 - 0.2, 2.5, mid),
		SAFETY,
		{ collide = true, query = true, material = Enum.Material.Metal }
	)
	gate:SetAttribute("RequiresTier", 3)
	Props.sign(
		model,
		"Sign",
		"SCRAPYARD 2 - CLOSED\nOPENS AT TIER 1",
		Vector3.new(24, 4, 0.4),
		Vector3.new(x0 - 0.9, 8, mid),
		Vector3.new(-1, 0, 0),
		DARK,
		SAFETY
	)
	-- Idle stock behind the fence: a few tarped crates and one stack.
	carStack(model, 940, 1215, 2, 2)
	carStack(model, 960, 1260, 2, 3)
	for i = 1, 4 do
		Props.part(
			model,
			"TarpCrate",
			Vector3.new(6, 4, 6),
			CFrame.new(918 + i * 14, 2, 1230 + (i % 2) * 14),
			Color3.fromRGB(70, 92, 76),
			{ collide = true, query = true }
		)
	end
end

local function buildWarehouse(buildings: Instance, index: number, x: number)
	local model = newModel(buildings, "Building_Warehouse" .. index)
	local cx = x + 45
	local color = WALL_COLORS[((index - 1) % #WALL_COLORS) + 1]
	-- Body z 1440..1504; the loading dock platform sits in front of it (z 1432..1440, 5 studs off the road: a truck
	-- that overshoots the turn onto the dock road clipped the first version, which was 1 stud off).
	Props.part(
		model,
		"Body",
		Vector3.new(90, 16, 64),
		CFrame.new(cx, 8, 1472),
		color,
		{ collide = true, query = true, material = Enum.Material.Metal }
	)
	Props.part(
		model,
		"Roof",
		Vector3.new(92, 1, 66),
		CFrame.new(cx, 16.5, 1472),
		DARK,
		{ collide = true, query = true, material = Enum.Material.Metal }
	)
	Props.part(
		model,
		"Dock",
		Vector3.new(90, 1.6, 8),
		CFrame.new(cx, 0.8, 1436),
		CONCRETE,
		{ collide = true, query = true, material = Enum.Material.Concrete }
	)
	for _, offset in { -28, 0, 28 } do
		Props.part(
			model,
			"RollerDoor",
			Vector3.new(12, 10, 0.3),
			CFrame.new(cx + offset, 6.6, 1439.8),
			Color3.fromRGB(70, 74, 80)
		)
		Props.part(
			model,
			"DockBumper",
			Vector3.new(2, 1.2, 0.6),
			CFrame.new(cx + offset, 0.9, 1431.7),
			Color3.fromRGB(20, 20, 20)
		)
	end
	Props.sign(
		model,
		"Sign",
		"WAREHOUSE " .. index,
		Vector3.new(18, 3, 0.4),
		Vector3.new(cx, 14, 1439.7),
		Vector3.new(0, 0, -1),
		DARK,
		WHITE
	)
end

local function buildContainerYard(buildings: Instance)
	local model = newModel(buildings, "Building_ContainerYard")
	local n = 0
	for col = 0, 3 do
		for row = 0, 2 do
			n += 1
			local x = 1060 + col * 16
			local z = 1340 + row * 12
			local color = CONTAINER_COLORS[(n % #CONTAINER_COLORS) + 1]
			local material = Enum.Material.Metal
			Props.part(
				model,
				"Container",
				Vector3.new(12, 5.2, 5),
				CFrame.new(x, 2.6, z),
				color,
				{ collide = true, query = true, material = material }
			)
			if (col + row) % 2 == 0 then
				Props.part(
					model,
					"Container",
					Vector3.new(12, 5.2, 5),
					CFrame.new(x, 7.8, z),
					CONTAINER_COLORS[((n + 2) % #CONTAINER_COLORS) + 1],
					{ collide = true, query = true, material = material }
				)
			end
		end
	end
end

local function buildFoundry(buildings: Instance)
	local model = newModel(buildings, "Building_Foundry")
	local x0, z0, x1, z1 = 1145, 1140, 1285, 1250
	local cx, cz = (x0 + x1) / 2, (z0 + z1) / 2
	Props.part(
		model,
		"Body",
		Vector3.new(x1 - x0, 20, z1 - z0),
		CFrame.new(cx, 10, cz),
		Color3.fromRGB(72, 76, 82),
		{ collide = true, query = true, material = Enum.Material.Concrete }
	)
	Props.part(
		model,
		"Roof",
		Vector3.new(x1 - x0 + 2, 1, z1 - z0 + 2),
		CFrame.new(cx, 20.5, cz),
		DARK,
		{ collide = true, query = true, material = Enum.Material.Metal }
	)
	-- Furnace glow through three tall openings on the west face.
	for _, z in { 1170, 1195, 1220 } do
		Props.part(
			model,
			"FurnaceGlow",
			Vector3.new(0.3, 8, 14),
			CFrame.new(x0 - 0.15, 8, z),
			Color3.fromRGB(255, 120, 30),
			{ material = Enum.Material.Neon }
		)
	end
	Props.sign(
		model,
		"Sign",
		"IRONWORKS FOUNDRY",
		Vector3.new(44, 4, 0.4),
		Vector3.new(x0 - 0.2, 16, cz),
		Vector3.new(-1, 0, 0),
		DARK,
		Color3.fromRGB(255, 160, 70)
	)
	-- Two stacks with a slow smoke trail (one emitter each, rate 4).
	for _, x in { 1165, 1190 } do
		local stack = Props.cylinder(
			model,
			"Smokestack",
			40,
			7,
			Vector3.new(x, 21, 1160),
			Color3.fromRGB(128, 70, 54),
			{ collide = true, material = Enum.Material.Brick }
		)
		Props.cylinder(model, "StackBand", 2, 7.6, Vector3.new(x, 56, 1160), DARK)
		local attachment = Instance.new("Attachment")
		attachment.Position = Vector3.new(20, 0, 0) -- the cylinder's X axis is world up
		attachment.Parent = stack
		local smoke = Instance.new("ParticleEmitter")
		smoke.Rate = 4
		smoke.Lifetime = NumberRange.new(5, 7)
		smoke.Speed = NumberRange.new(4, 6)
		smoke.SpreadAngle = Vector2.new(8, 8)
		smoke.EmissionDirection = Enum.NormalId.Right
		smoke.Size = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 3),
			NumberSequenceKeypoint.new(1, 11),
		})
		smoke.Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0.45),
			NumberSequenceKeypoint.new(1, 1),
		})
		smoke.Color = ColorSequence.new(Color3.fromRGB(96, 96, 98))
		smoke.LightEmission = 0
		smoke.Parent = attachment
	end
end

local function buildBuyer(buildings: Instance)
	local model = newModel(buildings, "Building_IndustrialMaterialsBuyer")
	local cx, cz = 833, 1325
	Props.part(
		model,
		"Body",
		Vector3.new(40, 11, 30),
		CFrame.new(cx, 5.5, cz),
		Color3.fromRGB(104, 118, 108),
		{ collide = true, query = true, material = Enum.Material.Brick }
	)
	Props.part(
		model,
		"Roof",
		Vector3.new(42, 1, 32),
		CFrame.new(cx, 11.5, cz),
		DARK,
		{ collide = true, query = true, material = Enum.Material.Concrete }
	)
	local face = cx + 20 -- east face, toward the avenue
	Props.part(model, "Door", Vector3.new(0.3, 6.5, 4), CFrame.new(face + 0.1, 3.25, cz), DARK)
	Props.part(
		model,
		"Window",
		Vector3.new(0.3, 3, 6),
		CFrame.new(face + 0.1, 5, cz - 9),
		Color3.fromRGB(150, 190, 210),
		{ material = Enum.Material.Glass }
	)
	Props.part(
		model,
		"Window",
		Vector3.new(0.3, 3, 6),
		CFrame.new(face + 0.1, 5, cz + 9),
		Color3.fromRGB(150, 190, 210),
		{ material = Enum.Material.Glass }
	)
	Props.sign(
		model,
		"Sign",
		"Industrial Materials Buyer",
		Vector3.new(28, 2.6, 0.4),
		Vector3.new(face + 0.2, 9, cz),
		Vector3.new(1, 0, 0),
		DARK,
		WHITE
	)
end

-- The gate house beside the feeder road and the arch over the avenue.
local function buildGate(buildings: Instance)
	local model = newModel(buildings, "Building_Gate")
	Props.part(
		model,
		"GateHouse",
		Vector3.new(6, 8, 6),
		CFrame.new(809, 4, 1048),
		Color3.fromRGB(150, 146, 120),
		{ collide = true, query = true, material = Enum.Material.Brick }
	)
	Props.part(
		model,
		"GateHouseRoof",
		Vector3.new(7.4, 0.8, 7.4),
		CFrame.new(809, 8.4, 1048),
		DARK,
		{ collide = true, query = true }
	)
	Props.part(
		model,
		"GateHouseWindow",
		Vector3.new(4, 2.4, 0.3),
		CFrame.new(809, 5, 1044.85),
		Color3.fromRGB(150, 190, 210),
		{ material = Enum.Material.Glass }
	)
	-- Arch over the avenue at z 1066. The pillars stand 16 studs clear of the road edges because trucks swing wide on
	-- the 73 degree turn from the gate feeder (DevMapDrive hit the first version, 7 studs clear).
	for _, x in { 856, 904 } do
		Props.part(model, "ArchPillar", Vector3.new(2, 14, 2), CFrame.new(x, 7, 1066), DARK, SOLID)
	end
	Props.part(model, "ArchBeam", Vector3.new(56, 3, 2), CFrame.new(880, 15.5, 1066), DARK)
	Props.sign(
		model,
		"Sign",
		"IRONWORKS DISTRICT",
		Vector3.new(30, 2.6, 0.4),
		Vector3.new(880, 15.5, 1064.8),
		Vector3.new(0, 0, -1),
		SAFETY,
		DARK
	)
end

local function buildLamps(props: Instance)
	-- Avenue west side (the yards' fences are on the east side), then the dock road's south side.
	for _, z in { 1100, 1200, 1260, 1340, 1400 } do
		Props.lamp(props, Vector3.new(866, 0, z))
	end
	for _, x in { 640, 740, 840, 940, 1040, 1140, 1240 } do
		Props.lamp(props, Vector3.new(x, 0, 1408))
	end
end

function Ironworks.build(map: Instance)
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

	buildGate(b)
	buildOpenYard(b)
	buildLockedYard(b)
	local warehouseXs = { 670, 770, 900, 1000, 1100, 1200 }
	for i, x in warehouseXs do
		buildWarehouse(b, i, x)
	end
	IronworksDetail.warehouses(p, warehouseXs)
	buildContainerYard(b)
	buildFoundry(b)
	buildBuyer(b)
	buildLamps(p)
	Props.startNightLights()
end

return Ironworks
