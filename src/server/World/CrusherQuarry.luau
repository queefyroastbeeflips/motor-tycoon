--!strict
-- CrusherQuarry (map lane, Session E): the first place you drive DOWN into. A 360 x 360 pit, 48 studs deep, cut out of
-- the ground (Regions.HOLES "CrusherPit"). QuarryRoad enters over the east rim at y = 0 and winds down the inside of
-- the walls to the floor at about 6 percent. On the floor: a crusher plant with a conveyor and gravel stockpiles, an
-- office, dump trucks and a few lamps. A footbridge-width deck crosses the pit at x = 140.
-- Docs: MAP_FUN_PLAN.md ("Crusher Quarry"). Loot table: RegionLoot.CrusherQuarry.

local Kit = require(script.Parent.Kit)
local Props = require(script.Parent.Props)

local CrusherQuarry = {}

local X0, X1, Z0, Z1 = 70, 430, 520, 880
local DEPTH = 48
local CENTRE = Vector3.new(250, 0, 700)
local FLOOR_TOP = -DEPTH

local ROCK = Color3.fromRGB(128, 118, 106)
local STRATA =
	{ Color3.fromRGB(150, 138, 118), Color3.fromRGB(108, 100, 92), Color3.fromRGB(168, 150, 120) }
local STEEL = Color3.fromRGB(150, 154, 160)
local YELLOW = Color3.fromRGB(226, 178, 40)
local DARK = Color3.fromRGB(44, 46, 52)
local WHITE = Color3.fromRGB(236, 234, 226)

local function buildPit(props: Folder)
	local floorY = FLOOR_TOP - 4
	Kit.solid(
		props,
		"PitFloor",
		Vector3.new(X1 - X0, 8, Z1 - Z0),
		Vector3.new(CENTRE.X, floorY, CENTRE.Z),
		Color3.fromRGB(150, 142, 130),
		Enum.Material.Slate
	)
	local h = DEPTH + 8
	local mid = -h / 2
	Kit.mass(
		props,
		"PitWallW",
		Vector3.new(4, h, Z1 - Z0 + 8),
		Vector3.new(X0 - 2, mid, CENTRE.Z),
		ROCK,
		Enum.Material.Slate
	)
	Kit.mass(
		props,
		"PitWallE",
		Vector3.new(4, h, Z1 - Z0 + 8),
		Vector3.new(X1 + 2, mid, CENTRE.Z),
		ROCK,
		Enum.Material.Slate
	)
	Kit.mass(
		props,
		"PitWallN",
		Vector3.new(X1 - X0 + 8, h, 4),
		Vector3.new(CENTRE.X, mid, Z0 - 2),
		ROCK,
		Enum.Material.Slate
	)
	Kit.mass(
		props,
		"PitWallS",
		Vector3.new(X1 - X0 + 8, h, 4),
		Vector3.new(CENTRE.X, mid, Z1 + 2),
		ROCK,
		Enum.Material.Slate
	)
	-- Rock strata: thin coloured bands proud of every inner wall face.
	for band = 0, 3 do
		local y = -7 - band * 11
		local color = STRATA[band % 3 + 1]
		Kit.decor(
			props,
			"StrataW",
			Vector3.new(0.8, 4, Z1 - Z0),
			Vector3.new(X0 + 0.4, y, CENTRE.Z),
			color,
			Enum.Material.Slate
		)
		Kit.decor(
			props,
			"StrataE",
			Vector3.new(0.8, 4, Z1 - Z0),
			Vector3.new(X1 - 0.4, y, CENTRE.Z),
			color,
			Enum.Material.Slate
		)
		Kit.decor(
			props,
			"StrataN",
			Vector3.new(X1 - X0, 4, 0.8),
			Vector3.new(CENTRE.X, y, Z0 + 0.4),
			color,
			Enum.Material.Slate
		)
		Kit.decor(
			props,
			"StrataS",
			Vector3.new(X1 - X0, 4, 0.8),
			Vector3.new(CENTRE.X, y, Z1 - 0.4),
			color,
			Enum.Material.Slate
		)
	end
end

local function buildSigns(props: Folder)
	Props.sign(
		props,
		"QuarryWarning",
		"CRUSHER QUARRY\nWATCH THE EDGE",
		Vector3.new(16, 4, 0.3),
		Vector3.new(452, 5, 566),
		Vector3.new(1, 0, 0),
		YELLOW,
		DARK
	)
	Kit.decor(
		props,
		"WarningPost",
		Vector3.new(0.8, 5, 0.8),
		Vector3.new(452, 2.5, 566),
		DARK,
		Enum.Material.Metal
	)
end

-- The crusher plant: pad, jaw crusher, hopper, engine house with a smoking stack, conveyor and stockpile.
local function buildPlant(map: Instance, props: Folder)
	local plant = Kit.building(map, "Building_CrusherPlant", "CrusherPlant", "Crusher")
	local px, pz = 190, 700
	local padTop = FLOOR_TOP + 1.2
	Kit.solid(
		plant,
		"Pad",
		Vector3.new(60, 1.2, 50),
		Vector3.new(px, FLOOR_TOP + 0.6, pz),
		Color3.fromRGB(130, 128, 122),
		Enum.Material.Concrete
	)
	Kit.solid(
		plant,
		"Jaw",
		Vector3.new(24, 16, 22),
		Vector3.new(px, padTop + 8, pz),
		YELLOW,
		Enum.Material.Metal
	)
	Kit.solid(
		plant,
		"Hopper",
		Vector3.new(30, 6, 30),
		Vector3.new(px - 2, padTop + 19, pz),
		DARK,
		Enum.Material.Metal
	)
	Kit.solid(
		plant,
		"EngineHouse",
		Vector3.new(14, 10, 12),
		Vector3.new(px + 22, padTop + 5, pz + 18),
		STEEL,
		Enum.Material.Metal
	)
	local stack = Props.cylinder(
		plant,
		"Stack",
		22,
		3,
		Vector3.new(px + 22, padTop + 10, pz + 18),
		Color3.fromRGB(110, 70, 52),
		{ collide = true, query = true, material = Enum.Material.Brick }
	)
	Kit.smoke(stack, 8, 3)
	Props.sign(
		plant,
		"PlantSign",
		"CRUSHER",
		Vector3.new(14, 3, 0.3),
		Vector3.new(px, padTop + 23, pz - 15.4),
		Vector3.new(0, 0, -1),
		YELLOW,
		DARK
	)
	Props.lamp(plant, Vector3.new(px - 24, padTop + 6, pz - 22))
	Props.lamp(plant, Vector3.new(px + 28, padTop + 6, pz - 22))

	-- Conveyor belt from the jaw up to the stockpile (decor), on legs.
	local a = Vector3.new(px + 12, FLOOR_TOP + 14, pz)
	local b = Vector3.new(268, FLOOR_TOP + 26, pz)
	local mid = (a + b) / 2
	local belt = Kit.decor(
		props,
		"Conveyor",
		Vector3.new(3, 1.2, (b - a).Magnitude),
		CFrame.lookAt(mid, b),
		DARK,
		Enum.Material.Metal
	)
	belt.Name = "Conveyor"
	for _, t in { 0.25, 0.55, 0.85 } do
		local at = a:Lerp(b, t)
		Props.cylinder(
			props,
			"ConveyorLeg",
			at.Y - FLOOR_TOP - 0.6,
			1,
			Vector3.new(at.X, FLOOR_TOP, at.Z),
			STEEL,
			{ collide = false, query = false, shadow = false }
		)
	end
	-- Stockpiles: stacked rings (solid but invisible to the road audit).
	local piles = {
		{ Vector3.new(268, FLOOR_TOP, pz), 40, Color3.fromRGB(150, 146, 138) },
		{ Vector3.new(300, FLOOR_TOP, 640), 36, Color3.fromRGB(176, 154, 112) },
		{ Vector3.new(330, FLOOR_TOP, 770), 34, Color3.fromRGB(120, 116, 110) },
		{ Vector3.new(240, FLOOR_TOP, 800), 30, Color3.fromRGB(164, 130, 96) },
	}
	for index, pile in piles do
		local base, diameter, color = pile[1] :: Vector3, pile[2] :: number, pile[3] :: Color3
		for ring = 0, 4 do
			Props.cylinder(
				props,
				"Pile" .. index,
				5,
				diameter * (1 - ring * 0.2),
				base + Vector3.new(0, ring * 5, 0),
				color,
				{
					collide = true,
					query = false,
					shadow = false,
					material = Enum.Material.Pebble,
				}
			)
		end
	end
end

local function dumpTruck(props: Folder, at: Vector3, yaw: number)
	local base = CFrame.new(at) * CFrame.Angles(0, math.rad(yaw), 0)
	Kit.decor(
		props,
		"TruckChassis",
		Vector3.new(16, 1.4, 8),
		base * CFrame.new(0, 2.8, 0),
		DARK,
		Enum.Material.Metal
	)
	Kit.decor(
		props,
		"TruckCab",
		Vector3.new(5, 6, 8),
		base * CFrame.new(6, 6, 0),
		YELLOW,
		Enum.Material.Metal
	)
	Kit.decor(
		props,
		"TruckBed",
		Vector3.new(11, 5, 8.4),
		base * CFrame.new(-2.5, 6, 0),
		YELLOW,
		Enum.Material.Metal
	)
	for _, wx in { -5, 5 } do
		for _, wz in { -4.4, 4.4 } do
			local wheel = Kit.decor(
				props,
				"TruckWheel",
				Vector3.new(2.6, 4.4, 4.4),
				base * CFrame.new(wx, 2.2, wz) * CFrame.Angles(0, math.pi / 2, 0),
				DARK,
				nil
			)
			wheel.Shape = Enum.PartType.Cylinder
		end
	end
end

local function buildOffice(map: Instance)
	local office = Kit.building(map, "Building_QuarryOffice", "QuarryOffice", "QuarryOffice")
	local c = Vector3.new(150, FLOOR_TOP, 812)
	Kit.solid(
		office,
		"Hut",
		Vector3.new(16, 9, 12),
		c + Vector3.new(0, 4.5, 0),
		Color3.fromRGB(196, 150, 70),
		Enum.Material.Metal
	)
	Kit.solid(
		office,
		"HutRoof",
		Vector3.new(18, 0.8, 14),
		c + Vector3.new(0, 9.4, 0),
		DARK,
		Enum.Material.Metal
	)
	Props.sign(
		office,
		"OfficeSign",
		"QUARRY OFFICE",
		Vector3.new(12, 2.4, 0.3),
		c + Vector3.new(0, 7, -6.2),
		Vector3.new(0, 0, -1),
		WHITE,
		DARK
	)
end

local function buildBridge(props: Folder)
	Kit.mass(
		props,
		"QuarryBridge",
		Vector3.new(12, 1, 388),
		Vector3.new(140, -0.5, 700),
		Color3.fromRGB(120, 124, 130),
		Enum.Material.Metal
	)
	for _, dx in { -5.8, 5.8 } do
		Kit.mass(
			props,
			"BridgeRail",
			Vector3.new(0.4, 2, 388),
			Vector3.new(140 + dx, 1, 700),
			STEEL,
			Enum.Material.Metal
		)
	end
	for _, z in { 610, 700, 790 } do
		Props.cylinder(
			props,
			"BridgePier",
			DEPTH - 1,
			4,
			Vector3.new(140, FLOOR_TOP, z),
			Color3.fromRGB(110, 106, 100),
			{ collide = false, query = false, shadow = false, material = Enum.Material.Concrete }
		)
	end
end

function CrusherQuarry.build(map: Instance)
	local props = Kit.folder(map, "CrusherQuarry")
	buildPit(props)
	buildSigns(props)
	buildPlant(map, props)
	buildOffice(map)
	buildBridge(props)
	dumpTruck(props, Vector3.new(330, FLOOR_TOP, 600), 20)
	dumpTruck(props, Vector3.new(320, FLOOR_TOP, 690), 200)
end

return CrusherQuarry
