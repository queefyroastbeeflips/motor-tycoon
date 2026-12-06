--!strict
-- TownSquare (map lane, Session B): the place Mayor Delphine Cho and Nell the Newsie stand. East of the Westfield
-- ponds at (170, 80), reached by SquareRoad off the end of GarageRoad. One Atomic Model Building_TownSquare under
-- Map.Buildings (solid parts: fountain, town hall, newsstand, board, pillars) and thin decor (paving, benches, flag)
-- under Map.Props. The Guild Board is a prop for now: its jobs are the build lane's (QUESTIONS.md Q9).

local CollectionService = game:GetService("CollectionService")

local Props = require(script.Parent.Props)

local TownSquare = {}

TownSquare.CENTER = Vector3.new(170, 0, 80)
TownSquare.SIZE = 56

local PAVING = Color3.fromRGB(176, 170, 158)
local STONE = Color3.fromRGB(150, 148, 142)
local BRICK = Color3.fromRGB(156, 98, 78)
local DARK = Color3.fromRGB(44, 46, 52)
local WOOD = Color3.fromRGB(110, 78, 52)
local WATER = Color3.fromRGB(80, 150, 200)

local function solid(
	model: Model,
	name: string,
	size: Vector3,
	position: Vector3,
	color: Color3,
	material: Enum.Material?
)
	return Props.part(
		model,
		name,
		size,
		CFrame.new(position),
		color,
		{ collide = true, query = true, material = material }
	)
end

local function decor(
	parent: Instance,
	name: string,
	size: Vector3,
	position: Vector3,
	color: Color3,
	material: Enum.Material?
)
	return Props.part(
		parent,
		name,
		size,
		CFrame.new(position),
		color,
		{ collide = false, query = false, shadow = false, material = material }
	)
end

function TownSquare.build(map: Instance)
	local buildings = map:FindFirstChild("Buildings") :: Instance
	local props = map:FindFirstChild("Props") :: Instance
	local c = TownSquare.CENTER

	local model = Instance.new("Model")
	model.Name = "Building_TownSquare"
	model.ModelStreamingMode = Enum.ModelStreamingMode.Atomic
	model:SetAttribute("Place", "TownSquare")
	CollectionService:AddTag(model, "TownSquare")
	model.Parent = buildings

	-- Paving: one slab with a darker ring road feel around the fountain.
	decor(
		props,
		"SquarePaving",
		Vector3.new(TownSquare.SIZE, 0.2, TownSquare.SIZE),
		Vector3.new(c.X, 0.1, c.Z),
		PAVING,
		Enum.Material.Cobblestone
	)
	decor(
		props,
		"SquareInlay",
		Vector3.new(30, 0.25, 30),
		Vector3.new(c.X, 0.12, c.Z),
		STONE,
		Enum.Material.Slate
	)

	-- Fountain, dry and a little green: a basin, a still blue pool, a pillar and a bowl.
	Props.cylinder(
		model,
		"FountainBasin",
		1.6,
		16,
		Vector3.new(c.X, 0, c.Z),
		STONE,
		{ collide = true, query = true, material = Enum.Material.Concrete }
	)
	Props.cylinder(
		model,
		"FountainPool",
		0.2,
		14,
		Vector3.new(c.X, 1.2, c.Z),
		WATER,
		{ collide = false, query = false, shadow = false, material = Enum.Material.Glass }
	)
	Props.cylinder(
		model,
		"FountainPillar",
		6,
		2.4,
		Vector3.new(c.X, 1.6, c.Z),
		STONE,
		{ collide = true, query = true, material = Enum.Material.Concrete }
	)
	Props.cylinder(
		model,
		"FountainBowl",
		0.8,
		6,
		Vector3.new(c.X, 7.6, c.Z),
		STONE,
		{ collide = false, query = false, shadow = false, material = Enum.Material.Concrete }
	)
	Props.cylinder(
		model,
		"FountainSpout",
		2.4,
		0.8,
		Vector3.new(c.X, 8.4, c.Z),
		WATER,
		{ collide = false, query = false, shadow = false, material = Enum.Material.Glass }
	)

	-- Town hall on the north side: brick box, a portico on two pillars, a flat roof and a sign.
	local hallZ = c.Z + 40
	solid(
		model,
		"HallBody",
		Vector3.new(34, 14, 16),
		Vector3.new(c.X, 7, hallZ),
		BRICK,
		Enum.Material.Brick
	)
	solid(
		model,
		"HallRoof",
		Vector3.new(36, 1.2, 18),
		Vector3.new(c.X, 14.6, hallZ),
		DARK,
		Enum.Material.Metal
	)
	solid(
		model,
		"HallPorchRoof",
		Vector3.new(14, 0.8, 5),
		Vector3.new(c.X, 11, hallZ - 10.5),
		DARK,
		Enum.Material.Metal
	)
	for _, dx in { -6, 6 } do
		solid(
			model,
			"HallPillar",
			Vector3.new(1.4, 11, 1.4),
			Vector3.new(c.X + dx, 5.5, hallZ - 12),
			Color3.fromRGB(226, 224, 214),
			Enum.Material.Concrete
		)
	end
	decor(
		model,
		"HallDoor",
		Vector3.new(4, 7, 0.3),
		Vector3.new(c.X, 3.5, hallZ - 8.1),
		WOOD,
		Enum.Material.Wood
	)
	for _, dx in { -11, -7, 7, 11 } do
		decor(
			model,
			"HallWindow",
			Vector3.new(2.6, 4, 0.3),
			Vector3.new(c.X + dx, 7.5, hallZ - 8.1),
			Color3.fromRGB(150, 190, 214),
			Enum.Material.Glass
		)
	end
	Props.sign(
		model,
		"HallSign",
		"WESTFIELD TOWN HALL",
		Vector3.new(20, 3, 0.4),
		Vector3.new(c.X, 13, hallZ - 8.3),
		Vector3.new(0, 0, -1),
		DARK,
		Color3.fromRGB(240, 226, 170)
	)
	-- Flagpole at the hall's east end.
	solid(
		model,
		"FlagPole",
		Vector3.new(0.5, 22, 0.5),
		Vector3.new(c.X + 20, 11, hallZ - 8),
		Color3.fromRGB(200, 200, 204),
		Enum.Material.Metal
	)
	decor(
		model,
		"Flag",
		Vector3.new(0.2, 3, 5),
		Vector3.new(c.X + 20, 20, hallZ - 5.4),
		Color3.fromRGB(70, 90, 160)
	)

	-- The Guild Board: two posts, a board and a roof, at the south-west of the fountain, reading to the south.
	local bx, bz = c.X - 18, c.Z - 14
	for _, dx in { -3, 3 } do
		solid(
			model,
			"BoardPost",
			Vector3.new(0.8, 8, 0.8),
			Vector3.new(bx + dx, 4, bz),
			WOOD,
			Enum.Material.Wood
		)
	end
	solid(
		model,
		"BoardFace",
		Vector3.new(8, 5, 0.6),
		Vector3.new(bx, 5.5, bz),
		Color3.fromRGB(150, 118, 80),
		Enum.Material.Wood
	)
	solid(
		model,
		"BoardRoof",
		Vector3.new(9.5, 0.6, 2.4),
		Vector3.new(bx, 8.4, bz),
		DARK,
		Enum.Material.Metal
	)
	Props.sign(
		model,
		"BoardSign",
		"GUILD BOARD\nJOBS COMING SOON",
		Vector3.new(7, 4, 0.2),
		Vector3.new(bx, 5.5, bz - 0.5),
		Vector3.new(0, 0, -1),
		Color3.fromRGB(150, 118, 80),
		Color3.fromRGB(40, 30, 20)
	)

	-- Nell's newsstand at the west edge: a booth, a striped awning and a headline sign.
	local kx, kz = c.X - 24, c.Z + 2
	solid(
		model,
		"StandCounter",
		Vector3.new(6, 4, 8),
		Vector3.new(kx, 2, kz),
		WOOD,
		Enum.Material.Wood
	)
	solid(
		model,
		"StandBack",
		Vector3.new(1, 8, 8),
		Vector3.new(kx - 3, 4, kz),
		WOOD,
		Enum.Material.Wood
	)
	decor(
		model,
		"StandAwning",
		Vector3.new(7, 0.5, 9),
		Vector3.new(kx, 8.4, kz),
		Color3.fromRGB(190, 60, 54)
	)
	for i = 0, 3 do
		decor(
			model,
			"AwningStripe",
			Vector3.new(7.1, 0.55, 1.1),
			Vector3.new(kx, 8.42, kz - 3.3 + 2.2 * i),
			Color3.fromRGB(240, 236, 226)
		)
	end
	for _, dz in { -4, 4 } do
		solid(
			model,
			"StandPost",
			Vector3.new(0.5, 8.4, 0.5),
			Vector3.new(kx + 3, 4.2, kz + dz),
			WOOD,
			Enum.Material.Wood
		)
	end
	Props.sign(
		model,
		"StandSign",
		"THE WESTFIELD WEEKLY",
		Vector3.new(8, 2.2, 0.3),
		Vector3.new(kx + 3.6, 7.2, kz),
		Vector3.new(1, 0, 0),
		Color3.fromRGB(240, 236, 226),
		DARK
	)

	-- Benches and two lamps (lamps are capped by Props, the cap simply stops adding).
	for _, spot in { { 14, -20 }, { 24, -20 }, { -22, 20 }, { 22, 20 } } do
		decor(
			props,
			"BenchSeat",
			Vector3.new(5, 0.5, 1.6),
			Vector3.new(c.X + spot[1], 1.5, c.Z + spot[2]),
			WOOD,
			Enum.Material.Wood
		)
		decor(
			props,
			"BenchBack",
			Vector3.new(5, 1.4, 0.4),
			Vector3.new(c.X + spot[1], 2.4, c.Z + spot[2] - 0.7),
			WOOD,
			Enum.Material.Wood
		)
		for _, dx in { -2, 2 } do
			decor(
				props,
				"BenchLeg",
				Vector3.new(0.4, 1.4, 1.4),
				Vector3.new(c.X + spot[1] + dx, 0.7, c.Z + spot[2]),
				DARK,
				Enum.Material.Metal
			)
		end
	end
	-- Art pass: a clock tower on the hall, steps and a cornice, flower beds round the fountain, corner trees.
	local tz = hallZ - 1
	local CREAM = Color3.fromRGB(226, 224, 214)
	solid(
		model,
		"ClockTower",
		Vector3.new(6, 9, 6),
		Vector3.new(c.X, 19.7, tz),
		BRICK,
		Enum.Material.Brick
	)
	decor(
		model,
		"TowerCornice",
		Vector3.new(7.4, 0.8, 7.4),
		Vector3.new(c.X, 24.6, tz),
		CREAM,
		Enum.Material.Concrete
	)
	solid(
		model,
		"TowerCapLow",
		Vector3.new(6, 2, 6),
		Vector3.new(c.X, 26, tz),
		DARK,
		Enum.Material.Metal
	)
	solid(
		model,
		"TowerCapMid",
		Vector3.new(3.6, 2, 3.6),
		Vector3.new(c.X, 28, tz),
		DARK,
		Enum.Material.Metal
	)
	decor(
		model,
		"TowerSpire",
		Vector3.new(0.6, 3, 0.6),
		Vector3.new(c.X, 30.5, tz),
		CREAM,
		Enum.Material.Metal
	)
	for _, face in { { 0, -1 }, { 0, 1 }, { 1, 0 }, { -1, 0 } } do
		local sign = Props.sign(
			model,
			"ClockFace",
			"12",
			Vector3.new(3.8, 3.8, 0.3),
			Vector3.new(c.X + face[1] * 3.1, 20.5, tz + face[2] * 3.1),
			Vector3.new(face[1], 0, face[2]),
			CREAM,
			DARK
		)
		sign.CanCollide = false
		sign.CanQuery = false
	end
	decor(
		model,
		"HallCornice",
		Vector3.new(37, 0.9, 1.6),
		Vector3.new(c.X, 13.6, hallZ - 8.9),
		CREAM,
		Enum.Material.Concrete
	)
	for i = 1, 3 do
		decor(
			props,
			"HallStep",
			Vector3.new(12 + (3 - i) * 2, 0.4, 1.2),
			Vector3.new(c.X, i * 0.4 - 0.2, hallZ - 13 - (3 - i) * 1.2),
			STONE,
			Enum.Material.Concrete
		)
	end
	-- Flower beds: four low brick planters on the inlay corners with bright blooms.
	local blooms =
		{ Color3.fromRGB(214, 80, 90), Color3.fromRGB(240, 200, 70), Color3.fromRGB(150, 110, 200) }
	local bedIndex = 0
	for _, corner in { { -11, -11 }, { 11, -11 }, { -11, 11 }, { 11, 11 } } do
		bedIndex += 1
		local bx0, bz0 = c.X + corner[1], c.Z + corner[2]
		decor(
			props,
			"BedWall",
			Vector3.new(5, 1, 5),
			Vector3.new(bx0, 0.7, bz0),
			BRICK,
			Enum.Material.Brick
		)
		decor(
			props,
			"BedSoil",
			Vector3.new(4.2, 0.4, 4.2),
			Vector3.new(bx0, 1.3, bz0),
			Color3.fromRGB(70, 50, 38)
		)
		for k = 1, 3 do
			decor(
				props,
				"Bloom",
				Vector3.new(1, 0.9, 1),
				Vector3.new(bx0 + (k - 2) * 1.3, 1.8, bz0 + ((k + bedIndex) % 2) * 1.2 - 0.6),
				blooms[(k + bedIndex) % 3 + 1] :: Color3
			)
		end
	end
	-- Corner trees: chunky trunk and a two-block canopy.
	for _, spot in { { -26, 26 }, { 26, 26 }, { -9, -25 }, { 9, -25 } } do
		local tx, tzz = c.X + spot[1], c.Z + spot[2]
		Props.cylinder(
			props,
			"TreeTrunk",
			5,
			1.4,
			Vector3.new(tx, 0, tzz),
			WOOD,
			{ collide = true }
		)
		decor(
			props,
			"TreeCanopy",
			Vector3.new(6, 4, 6),
			Vector3.new(tx, 6.5, tzz),
			Color3.fromRGB(70, 118, 58)
		)
		decor(
			props,
			"TreeTop",
			Vector3.new(3.6, 2.6, 3.6),
			Vector3.new(tx, 9, tzz),
			Color3.fromRGB(86, 138, 66)
		)
	end

	Props.lamp(props, Vector3.new(c.X - 26, 0, c.Z - 26))
	Props.lamp(props, Vector3.new(c.X + 26, 0, c.Z - 26))
end

return TownSquare
