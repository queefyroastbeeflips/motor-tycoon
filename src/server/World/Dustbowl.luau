--!strict
-- Dustbowl (map lane, Session E): the dry west. Widowmaker Pass climbs a ridge in two hairpins (about 17 percent) and
-- drops into a sun-baked ghost town: eight false-front buildings along DustMain, a chapel, a water tower, a windmill
-- pump that turns, dead trees, boulders and tumbleweeds that roll by. The pass is a causeway on pillars; boulders crowd
-- the ridge. Docs: MAP_FUN_PLAN.md ("Dustbowl", "Widowmaker Pass").

local Kit = require(script.Parent.Kit)
local LiveWorld = require(script.Parent.LiveWorld)
local Props = require(script.Parent.Props)

local Dustbowl = {}

local DARK = Color3.fromRGB(44, 46, 52)
local WHITE = Color3.fromRGB(236, 234, 226)
local RED = Color3.fromRGB(176, 52, 44)
local WEATHERED = Color3.fromRGB(150, 122, 90)
local TAN = Color3.fromRGB(176, 148, 104)

local TOWN_Y = 400
local NORTH = { "SALOON", "GENERAL STORE", "JAIL", "BANK" }
local SOUTH = { "HOTEL", "BARBER", "LIVERY", "ASSAY OFFICE" }
local BODY_COLORS = {
	Color3.fromRGB(168, 128, 88),
	Color3.fromRGB(150, 110, 78),
	Color3.fromRGB(184, 150, 108),
	Color3.fromRGB(132, 100, 74),
}

local function buildTown(map: Instance)
	for column = 0, 3 do
		local x = -2090 - column * 55
		for _, side in { 1, -1 } do
			local name = if side == 1 then NORTH[column + 1] else SOUTH[column + 1]
			local z = TOWN_Y + side * 30
			local building = Kit.building(map, "Building_Ghost_" .. name, "GhostTown", "GhostTown")
			local color = BODY_COLORS[(column + (if side == 1 then 0 else 2)) % 4 + 1]
			local front = z - side * 8.2 -- the wall that faces the street
			Kit.solid(
				building,
				"Body",
				Vector3.new(26, 9, 16),
				Vector3.new(x, 4.5, z),
				color,
				Enum.Material.WoodPlanks
			)
			Kit.solid(
				building,
				"FalseFront",
				Vector3.new(26, 4.5, 0.8),
				Vector3.new(x, 11.2, front),
				WEATHERED,
				Enum.Material.WoodPlanks
			)
			Kit.solid(
				building,
				"Roof",
				Vector3.new(28, 0.6, 18),
				Vector3.new(x, 9.3, z),
				Color3.fromRGB(96, 78, 62),
				Enum.Material.Wood
			)
			Kit.decor(
				building,
				"Door",
				Vector3.new(4, 6.5, 0.3),
				Vector3.new(x, 3.3, front - side * 0.15),
				DARK,
				Enum.Material.Wood
			)
			for _, wx in { -8.5, 8.5 } do
				Kit.decor(
					building,
					"Window",
					Vector3.new(4, 3.4, 0.3),
					Vector3.new(x + wx, 5.2, front - side * 0.15),
					Color3.fromRGB(60, 52, 48),
					Enum.Material.Glass
				)
			end
			Props.sign(
				building,
				"Sign",
				name,
				Vector3.new(18, 3, 0.3),
				Vector3.new(x, 11.2, front - side * 0.6),
				Vector3.new(0, 0, -side),
				Color3.fromRGB(96, 70, 48),
				WHITE
			)
		end
	end
	-- The chapel at the end of the street, a steeple and a cross.
	local chapel = Kit.building(map, "Building_Chapel", "GhostTown", "GhostTown")
	Kit.solid(
		chapel,
		"Nave",
		Vector3.new(18, 12, 26),
		Vector3.new(-2350, 6, TOWN_Y),
		Color3.fromRGB(214, 206, 190),
		Enum.Material.Concrete
	)
	Kit.solid(
		chapel,
		"Roof",
		Vector3.new(20, 0.8, 28),
		Vector3.new(-2350, 12.4, TOWN_Y),
		Color3.fromRGB(96, 78, 62),
		Enum.Material.Wood
	)
	Kit.solid(
		chapel,
		"Steeple",
		Vector3.new(6, 12, 6),
		Vector3.new(-2350, 18.8, TOWN_Y - 8),
		Color3.fromRGB(214, 206, 190),
		Enum.Material.Concrete
	)
	Kit.decor(
		chapel,
		"CrossUp",
		Vector3.new(0.6, 5, 0.6),
		Vector3.new(-2350, 27, TOWN_Y - 8),
		DARK,
		Enum.Material.Wood
	)
	Kit.decor(
		chapel,
		"CrossAcross",
		Vector3.new(3, 0.6, 0.6),
		Vector3.new(-2350, 28, TOWN_Y - 8),
		DARK,
		Enum.Material.Wood
	)
	Props.sign(
		chapel,
		"ChapelSign",
		"OLD CHAPEL",
		Vector3.new(10, 2.4, 0.3),
		Vector3.new(-2340.6, 8, TOWN_Y),
		Vector3.new(1, 0, 0),
		DARK,
		WHITE
	)
end

local function buildTower(map: Instance)
	local tower = Kit.building(map, "Building_DustTower", "GhostTown", "WaterTower")
	local c = Vector3.new(-2120, 0, 470)
	for _, dx in { -4, 4 } do
		for _, dz in { -4, 4 } do
			Kit.solid(
				tower,
				"Leg",
				Vector3.new(1.2, 26, 1.2),
				c + Vector3.new(dx, 13, dz),
				WEATHERED,
				Enum.Material.Wood
			)
		end
	end
	Props.cylinder(
		tower,
		"Tank",
		11,
		14,
		c + Vector3.new(0, 26, 0),
		Color3.fromRGB(150, 110, 78),
		{ collide = true, query = true, material = Enum.Material.Wood }
	)
	Kit.solid(
		tower,
		"TankLid",
		Vector3.new(15, 0.8, 15),
		c + Vector3.new(0, 37.4, 0),
		DARK,
		Enum.Material.Metal
	)
	Props.sign(
		tower,
		"TowerSign",
		"DUSTBOWL",
		Vector3.new(12, 3, 0.3),
		c + Vector3.new(0, 31, -7.2),
		Vector3.new(0, 0, -1),
		RED,
		WHITE
	)
end

local function buildWindmill(map: Instance, props: Folder)
	local base = Vector3.new(-2000, 0, 470)
	local mill = Kit.building(map, "Building_Windmill", "GhostTown", "Windmill")
	for _, dx in { -2.5, 2.5 } do
		for _, dz in { -2.5, 2.5 } do
			Kit.solid(
				mill,
				"MillLeg",
				Vector3.new(0.7, 20, 0.7),
				base + Vector3.new(dx, 10, dz),
				Color3.fromRGB(110, 112, 118),
				Enum.Material.Metal
			)
		end
	end
	Kit.solid(
		mill,
		"MillHead",
		Vector3.new(3, 3, 5),
		base + Vector3.new(0, 21.5, 0),
		Color3.fromRGB(110, 112, 118),
		Enum.Material.Metal
	)
	local rotor = Instance.new("Model")
	rotor.Name = "WindmillRotor"
	rotor.Parent = props
	local hub = base + Vector3.new(0, 21.5, -3.4)
	Kit.decor(rotor, "Hub", Vector3.new(1.6, 1.6, 1.6), hub, DARK, Enum.Material.Metal)
	for blade = 0, 7 do
		local angle = math.rad(blade * 45)
		local b = Kit.decor(
			rotor,
			"Blade",
			Vector3.new(1.8, 8, 0.3),
			hub + Vector3.new(math.sin(angle) * 4.6, math.cos(angle) * 4.6, -0.3),
			Color3.fromRGB(190, 190, 194),
			Enum.Material.Metal
		)
		b.CFrame = CFrame.new(b.Position) * CFrame.Angles(0, 0, -angle)
	end
	rotor.WorldPivot = CFrame.new(hub)
	LiveWorld.addMover({
		position = base,
		radius = 700,
		update = function(t: number)
			rotor:PivotTo(CFrame.new(hub) * CFrame.Angles(0, 0, t * 1.3))
		end,
	})
end

local function buildSigns(props: Folder)
	Props.sign(
		props,
		"PassSign",
		"WIDOWMAKER PASS\n4X4 ONLY",
		Vector3.new(15, 4, 0.3),
		Vector3.new(-1088, 5, 264),
		Vector3.new(1, 0, 0),
		RED,
		WHITE
	)
	Kit.decor(
		props,
		"PassSignPost",
		Vector3.new(0.8, 5, 0.8),
		Vector3.new(-1088, 2.5, 264),
		DARK,
		Enum.Material.Metal
	)
	Props.sign(
		props,
		"TownWelcome",
		"WELCOME TO DUSTBOWL\nPOP. 0",
		Vector3.new(18, 4, 0.3),
		Vector3.new(-2030, 5, 366),
		Vector3.new(1, 0, 0),
		Color3.fromRGB(96, 70, 48),
		WHITE
	)
	Kit.decor(
		props,
		"TownWelcomePost",
		Vector3.new(0.8, 5, 0.8),
		Vector3.new(-2030, 2.5, 366),
		DARK,
		Enum.Material.Wood
	)
end

local function deadTree(props: Folder, at: Vector3, random: Random)
	local height = random:NextNumber(9, 16)
	Props.cylinder(
		props,
		"DeadTrunk",
		height,
		random:NextNumber(1.2, 1.8),
		at,
		Color3.fromRGB(96, 78, 62),
		{ collide = true, query = false, shadow = false, material = Enum.Material.Wood }
	)
	for _, side in { -1, 1 } do
		local branch = Kit.decor(
			props,
			"DeadBranch",
			Vector3.new(0.6, random:NextNumber(4, 7), 0.6),
			CFrame.new(at + Vector3.new(side * 1.6, height * random:NextNumber(0.6, 0.85), 0))
				* CFrame.Angles(
					0,
					random:NextNumber(0, 6),
					side * math.rad(random:NextNumber(30, 55))
				),
			Color3.fromRGB(96, 78, 62),
			Enum.Material.Wood
		)
		branch.Name = "DeadBranch"
	end
end

local function boulder(props: Folder, at: Vector3, random: Random, scale: number)
	local s = random:NextNumber(0.6, 1) * scale
	Kit.mass(
		props,
		"Boulder",
		Vector3.new(s, s * 0.7, s * 0.85),
		CFrame.new(at + Vector3.new(0, s * 0.25, 0))
			* CFrame.Angles(
				random:NextNumber(0, 0.4),
				random:NextNumber(0, 6),
				random:NextNumber(0, 0.4)
			),
		TAN:Lerp(Color3.fromRGB(120, 100, 82), random:NextNumber(0, 1)),
		Enum.Material.Rock
	)
end

local function buildScatter(props: Folder)
	local townBand = { { -2400, -2060, 360, 440 }, { -2400, -2060, 455, 485 } }
	Kit.scatter(40, 41, -2380, -1620, -30, 830, 22, townBand, function(at, random)
		deadTree(props, at, random)
	end)
	Kit.scatter(34, 43, -2380, -1620, -30, 830, 20, townBand, function(at, random)
		boulder(props, at, random, 16)
	end)
	-- The ridge: bigger boulders crowd the hairpins, never on the road.
	Kit.scatter(26, 47, -1450, -1070, 150, 600, 26, nil, function(at, random)
		boulder(props, at, random, 26)
	end)
end

local function buildTumbleweeds(props: Folder)
	for i = 1, 8 do
		local weed = Kit.decor(
			props,
			"Tumbleweed",
			Vector3.new(5, 5, 5),
			Vector3.new(-2000, 3, 400),
			Color3.fromRGB(150, 124, 80),
			Enum.Material.Fabric
		)
		weed.Shape = Enum.PartType.Ball
		local laneZ = 40 + i * 95
		LiveWorld.addMover({
			position = Vector3.new(-2000, 0, 400),
			radius = 800,
			update = function(t: number)
				local x = -2380 + ((t * 9 + i * 97) % 740)
				local z = laneZ + math.sin(t * 0.6 + i) * 14
				weed.CFrame = CFrame.new(x, 3 + math.abs(math.sin(t * 3 + i)) * 1.6, z)
					* CFrame.Angles(t * 2, 0, 0)
			end,
		})
	end
end

function Dustbowl.build(map: Instance)
	local props = Kit.folder(map, "Dustbowl")
	Kit.pillarsUnder(props, "WidowmakerPass", 36, 3.5)
	buildTown(map)
	buildTower(map)
	buildWindmill(map, props)
	buildSigns(props)
	buildScatter(props)
	buildTumbleweeds(props)
end

return Dustbowl
