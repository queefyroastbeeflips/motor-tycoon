--!strict
-- PineDetail (map lane art pass): the two buildings people actually pass in Pine Ridge. The sawmill gets board
-- and batten siding, a stove chimney with smoke, a saw-blade hanging sign, a log ramp, a sawdust heap and cut
-- plank stacks. The abandoned garages get grime, weeds, a fallen sign board, tires and oil stains.
-- Decor only (no collision, no query, no shadow) under Map.Props, about 80 parts. Geometry matches PineRidge:
-- sawmill x -880..-856, z 1364..1388 with the door facing west; garages at z 1526..1546, fronts facing -Z.

local Kit = require(script.Parent.Kit)
local Props = require(script.Parent.Props)

local PineDetail = {}

local PLANK = Color3.fromRGB(176, 140, 92)
local BATTEN = Color3.fromRGB(86, 62, 44)
local DARK = Color3.fromRGB(46, 44, 42)
local STEEL = Color3.fromRGB(150, 154, 160)
local WEED = Color3.fromRGB(86, 120, 60)
local WEED_DRY = Color3.fromRGB(150, 140, 80)

local function sawmill(parent: Instance)
	-- Battens on the west face (the door side) and the north and south faces.
	for i = 0, 7 do
		Kit.decor(
			parent,
			"Batten",
			Vector3.new(0.3, 11, 0.7),
			Vector3.new(-880.15, 6, 1366 + i * 3.1),
			BATTEN,
			Enum.Material.Wood
		)
	end
	for i = 0, 5 do
		Kit.decor(
			parent,
			"BattenSouth",
			Vector3.new(0.7, 11, 0.3),
			Vector3.new(-878 + i * 4.4, 6, 1363.85),
			BATTEN,
			Enum.Material.Wood
		)
		Kit.decor(
			parent,
			"BattenNorth",
			Vector3.new(0.7, 11, 0.3),
			Vector3.new(-878 + i * 4.4, 6, 1388.15),
			BATTEN,
			Enum.Material.Wood
		)
	end
	-- Door frame and a roof overhang with two knee braces on the front.
	Kit.decor(
		parent,
		"DoorFrame",
		Vector3.new(0.4, 8.6, 8),
		Vector3.new(-880.05, 4.3, 1376),
		BATTEN,
		Enum.Material.Wood
	)
	Kit.decor(
		parent,
		"Overhang",
		Vector3.new(4, 0.6, 26),
		Vector3.new(-882.5, 13.2, 1376),
		DARK,
		Enum.Material.Metal
	)
	for _, dz in { -9, 9 } do
		Kit.decor(
			parent,
			"OverhangPost",
			Vector3.new(0.7, 12.6, 0.7),
			Vector3.new(-884, 6.3, 1376 + dz),
			BATTEN,
			Enum.Material.Wood
		)
	end
	-- Chimney on the back half of the roof, smoking.
	local stack = Kit.decor(
		parent,
		"Chimney",
		Vector3.new(2.4, 6, 2.4),
		Vector3.new(-862, 16, 1382),
		Color3.fromRGB(110, 86, 74),
		Enum.Material.Brick
	)
	Kit.smoke(stack, 4, 2, Color3.fromRGB(150, 150, 150))
	-- A big saw blade hung beside the door as the shop sign: a disc and a ring of teeth.
	local disc = Kit.decor(
		parent,
		"SawBlade",
		Vector3.new(0.3, 5, 5),
		Vector3.new(-881.4, 7.5, 1371),
		STEEL,
		Enum.Material.Metal
	)
	disc.Shape = Enum.PartType.Cylinder
	for i = 0, 9 do
		local a = i * math.pi / 5
		Kit.decor(
			parent,
			"SawTooth",
			Vector3.new(0.3, 0.7, 0.7),
			Vector3.new(-881.4, 7.5 + math.sin(a) * 2.6, 1371 + math.cos(a) * 2.6),
			STEEL,
			Enum.Material.Metal
		)
	end
	-- Log ramp up to the mill's south wall and a sawdust heap by the door.
	Kit.decor(
		parent,
		"LogRamp",
		Vector3.new(22, 0.6, 4),
		CFrame.new(-868, 1.6, 1393) * CFrame.Angles(math.rad(-8), 0, 0),
		BATTEN,
		Enum.Material.WoodPlanks
	)
	Kit.decor(
		parent,
		"Sawdust",
		Vector3.new(7, 1.4, 5),
		Vector3.new(-885, 0.7, 1382),
		Color3.fromRGB(214, 184, 130),
		Enum.Material.Sand
	)
	Kit.decor(
		parent,
		"SawdustTop",
		Vector3.new(4, 1, 3),
		Vector3.new(-885, 1.6, 1382),
		Color3.fromRGB(224, 196, 142),
		Enum.Material.Sand
	)
	-- Cut plank stacks beside the mill.
	for s = 0, 1 do
		for i = 0, 4 do
			Kit.decor(
				parent,
				"PlankStack",
				Vector3.new(8, 0.5, 2.4),
				Vector3.new(-851, 0.3 + i * 0.55, 1370 + s * 6),
				PLANK,
				Enum.Material.WoodPlanks
			)
		end
	end
end

local function weeds(
	parent: Instance,
	rng: Random,
	x0: number,
	x1: number,
	z: number,
	count: number
)
	for _ = 1, count do
		local h = rng:NextNumber(1.2, 3)
		Kit.decor(
			parent,
			"Weed",
			Vector3.new(0.4, h, 0.4),
			CFrame.new(rng:NextNumber(x0, x1), h / 2, z + rng:NextNumber(-1.5, 0))
				* CFrame.Angles(0, 0, math.rad(rng:NextNumber(-14, 14))),
			if rng:NextNumber() > 0.4 then WEED else WEED_DRY
		)
	end
end

local function garages(parent: Instance)
	local rng = Random.new(5503)
	-- Grime band and a stained apron in front of each door; door-top shadow strip.
	for _, cx in { -500, -470, -440 } do
		Kit.decor(
			parent,
			"Grime",
			Vector3.new(20.2, 2, 0.2),
			Vector3.new(cx, 1, 1525.9),
			Color3.fromRGB(70, 66, 58)
		)
		Kit.decor(
			parent,
			"DoorHeader",
			Vector3.new(15, 0.8, 0.5),
			Vector3.new(cx, 9.1, 1525.6),
			DARK
		)
		Kit.decor(
			parent,
			"OilStain",
			Vector3.new(7, 0.05, 5),
			Vector3.new(cx + rng:NextNumber(-2, 2), 0.12, 1522),
			Color3.fromRGB(34, 32, 30)
		)
	end
	weeds(parent, rng, -512, -428, 1525, 40)
	-- The fallen "R": a sign board lying face up on the gravel.
	Kit.decor(
		parent,
		"FallenLetter",
		Vector3.new(2.4, 0.3, 3),
		CFrame.new(-476, 0.3, 1519) * CFrame.Angles(0, math.rad(25), math.rad(4)),
		Color3.fromRGB(190, 170, 120),
		Enum.Material.Metal
	)
	-- Tires and a bent bucket.
	for i = 0, 2 do
		Props.cylinder(
			parent,
			"Tire",
			0.9,
			2.8,
			Vector3.new(-446, i * 0.9, 1522),
			Color3.fromRGB(30, 30, 32)
		)
	end
	Props.cylinder(
		parent,
		"Bucket",
		1.2,
		1.2,
		Vector3.new(-456, 0, 1521),
		Color3.fromRGB(150, 82, 52),
		{ material = Enum.Material.CorrodedMetal }
	)
	-- Boarded windows, rust streaks down the walls, a cracked apron and a rusty pickup left in front.
	for _, cx in { -500, -470, -440 } do
		for _, wx in { -8, 8 } do
			Kit.decor(
				parent,
				"WindowHole",
				Vector3.new(3.4, 3, 0.2),
				Vector3.new(cx + wx, 6.2, 1525.8),
				DARK
			)
			for k = -1, 1 do
				Kit.decor(
					parent,
					"Board",
					Vector3.new(3.8, 0.45, 0.3),
					CFrame.new(cx + wx, 6.2 + k * 0.9, 1525.5)
						* CFrame.Angles(0, 0, math.rad(rng:NextNumber(-8, 8))),
					PLANK,
					Enum.Material.Wood
				)
			end
		end
		for _ = 1, 3 do
			Kit.decor(
				parent,
				"RustStreak",
				Vector3.new(0.7, rng:NextNumber(3, 7), 0.15),
				Vector3.new(cx + rng:NextNumber(-9, 9), 8 - 2, 1525.85),
				Color3.fromRGB(120, 66, 40),
				Enum.Material.CorrodedMetal
			)
		end
		Kit.decor(
			parent,
			"CrackedApron",
			Vector3.new(20, 0.12, 10),
			Vector3.new(cx, 0.1, 1520),
			Color3.fromRGB(104, 102, 96),
			Enum.Material.Concrete
		)
	end
	local pickup = CFrame.new(-485, 0, 1508) * CFrame.Angles(0, math.rad(20), 0)
	Kit.decor(
		parent,
		"PickupBed",
		Vector3.new(5.4, 1.6, 7),
		pickup * CFrame.new(0, 2, 3.2),
		Color3.fromRGB(140, 70, 44),
		Enum.Material.CorrodedMetal
	)
	Kit.decor(
		parent,
		"PickupCab",
		Vector3.new(5.2, 2.4, 4.6),
		pickup * CFrame.new(0, 2.6, -2.3),
		Color3.fromRGB(150, 78, 50),
		Enum.Material.CorrodedMetal
	)
	Kit.decor(
		parent,
		"PickupGlass",
		Vector3.new(5.3, 1.2, 4),
		pickup * CFrame.new(0, 3.2, -2.3),
		Color3.fromRGB(110, 130, 120),
		Enum.Material.Glass
	)
	for _, sx in { -2.7, 2.7 } do
		for _, sz in { -2.5, 3.5 } do
			local w = Kit.decor(
				parent,
				"PickupWheel",
				Vector3.new(0.9, 2.2, 2.2),
				pickup * CFrame.new(sx, 1.1, sz),
				DARK,
				Enum.Material.Rubber
			)
			w.Shape = Enum.PartType.Cylinder
		end
	end
	-- Oil drums leaning together by the east garage.
	for i = 0, 3 do
		Props.cylinder(
			parent,
			"Drum",
			3.4,
			2.4,
			Vector3.new(-424 + (i % 2) * 2.6, 0, 1520 - (i // 2) * 2.6),
			if i % 2 == 0 then Color3.fromRGB(150, 66, 44) else Color3.fromRGB(60, 90, 120),
			{ material = Enum.Material.CorrodedMetal }
		)
	end
	-- Moss on the roof edge.
	for _, cx in { -500, -470, -440 } do
		Kit.decor(
			parent,
			"RoofMoss",
			Vector3.new(6, 0.3, 4),
			Vector3.new(cx + rng:NextNumber(-5, 5), 12.1, 1536 + rng:NextNumber(-5, 5)),
			Color3.fromRGB(78, 104, 56)
		)
	end
end

function PineDetail.build(props: Instance)
	local folder = Instance.new("Folder")
	folder.Name = "PineDetail"
	sawmill(folder)
	garages(folder)
	folder.Parent = props
end

return PineDetail
