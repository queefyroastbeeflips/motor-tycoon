--!strict
-- CuriosityDetail (map lane art pass): small odd things to find while driving, one or two per region, nothing to
-- collect and nothing to read: a crashed plane, a sofa and lamp in the middle of nowhere, a giant wrench stuck in the
-- ground, a mushroom ring, a tower of squashed cars, a snow cairn with a lantern, a saucer on stilts, a giant tyre
-- and a rubber duck on the lake. They are the "one surprise per minute" from GAME_LOOPS_AND_FUN. Decor only (no
-- collide, no query, no shadow) under Map.Props; each one skips itself if a road is close.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Kit = require(script.Parent.Kit)
local Props = require(script.Parent.Props)
local Roads = require(ReplicatedStorage.Shared.Config.Roads)

local CuriosityDetail = {}

local DARK = Color3.fromRGB(36, 36, 40)
local STEEL = Color3.fromRGB(150, 154, 160)
local WHITE = Color3.fromRGB(240, 240, 234)
local RED = Color3.fromRGB(200, 56, 48)
local YELLOW = Color3.fromRGB(240, 200, 60)
local ORANGE = Color3.fromRGB(236, 120, 36)

local function d(
	parent: Instance,
	name: string,
	size: Vector3,
	at: CFrame | Vector3,
	color: Color3,
	material: Enum.Material?
)
	return Kit.decor(parent, name, size, at, color, material)
end

local function cyl(
	parent: Instance,
	name: string,
	length: number,
	diameter: number,
	at: CFrame,
	color: Color3,
	material: Enum.Material?
)
	local p = Kit.decor(parent, name, Vector3.new(length, diameter, diameter), at, color, material)
	p.Shape = Enum.PartType.Cylinder
	return p
end

local function crashedPlane(parent: Instance, x: number, z: number)
	local base = CFrame.new(x, 2.6, z) * CFrame.Angles(math.rad(-6), math.rad(30), math.rad(14))
	cyl(
		parent,
		"Fuselage",
		22,
		5,
		base * CFrame.Angles(0, math.rad(90), 0),
		WHITE,
		Enum.Material.Metal
	)
	d(
		parent,
		"Nose",
		Vector3.new(3, 4.6, 4.6),
		base * CFrame.new(0, 0, -11.4),
		RED,
		Enum.Material.Metal
	)
	d(
		parent,
		"WingL",
		Vector3.new(15, 0.5, 4.5),
		base * CFrame.new(-8, -0.6, -1) * CFrame.Angles(0, 0, math.rad(8)),
		STEEL,
		Enum.Material.Metal
	)
	d(
		parent,
		"WingR",
		Vector3.new(11, 0.5, 4.5),
		base * CFrame.new(7, -1.4, -1) * CFrame.Angles(0, 0, math.rad(-22)),
		STEEL,
		Enum.Material.Metal
	)
	d(
		parent,
		"Tail",
		Vector3.new(0.5, 5, 3.4),
		base * CFrame.new(0, 3.4, 10),
		RED,
		Enum.Material.Metal
	)
	d(
		parent,
		"TailWing",
		Vector3.new(7, 0.4, 2.4),
		base * CFrame.new(0, 1.2, 10),
		STEEL,
		Enum.Material.Metal
	)
	d(
		parent,
		"Prop",
		Vector3.new(0.3, 6, 0.7),
		base * CFrame.new(0, 0, -13.4) * CFrame.Angles(0, 0, math.rad(35)),
		DARK,
		Enum.Material.Metal
	)
	for i = 1, 5 do
		Props.cylinder(
			parent,
			"Scorch",
			0.05,
			4 + i,
			Vector3.new(x + i * 3.4, 0.1, z - 8 + i * 1.2),
			Color3.fromRGB(40, 36, 32),
			{ collide = false, query = false, shadow = false }
		)
	end
end

local function sofa(parent: Instance, x: number, z: number)
	local base = CFrame.new(x, 0, z) * CFrame.Angles(0, math.rad(-20), 0)
	d(
		parent,
		"SofaSeat",
		Vector3.new(7, 1.6, 3),
		base * CFrame.new(0, 1.5, 0),
		Color3.fromRGB(150, 60, 56),
		Enum.Material.Fabric
	)
	d(
		parent,
		"SofaBack",
		Vector3.new(7, 2.6, 0.9),
		base * CFrame.new(0, 2.9, 1.2),
		Color3.fromRGB(130, 50, 48),
		Enum.Material.Fabric
	)
	for _, sx in { -3.7, 3.7 } do
		d(
			parent,
			"SofaArm",
			Vector3.new(0.9, 2.2, 3),
			base * CFrame.new(sx, 2, 0),
			Color3.fromRGB(130, 50, 48),
			Enum.Material.Fabric
		)
	end
	d(
		parent,
		"SideTable",
		Vector3.new(2, 2, 2),
		base * CFrame.new(5.6, 1, -0.5),
		Color3.fromRGB(110, 78, 52),
		Enum.Material.Wood
	)
	d(
		parent,
		"LampStem",
		Vector3.new(0.25, 2.4, 0.25),
		base * CFrame.new(5.6, 3.2, -0.5),
		DARK,
		Enum.Material.Metal
	)
	d(
		parent,
		"LampShade",
		Vector3.new(1.6, 1.2, 1.6),
		base * CFrame.new(5.6, 4.7, -0.5),
		Color3.fromRGB(255, 226, 150),
		Enum.Material.Neon
	)
	d(
		parent,
		"Rug",
		Vector3.new(9, 0.1, 6),
		base * CFrame.new(0, 0.12, -3),
		Color3.fromRGB(60, 90, 120),
		Enum.Material.Fabric
	)
end

local function wrench(parent: Instance, x: number, z: number)
	local base = CFrame.new(x, 0, z) * CFrame.Angles(0, math.rad(40), math.rad(-12))
	d(
		parent,
		"WrenchHandle",
		Vector3.new(2.6, 30, 1.2),
		base * CFrame.new(0, 14, 0),
		STEEL,
		Enum.Material.Metal
	)
	d(
		parent,
		"WrenchHeadA",
		Vector3.new(7, 5, 1.2),
		base * CFrame.new(0, 31, 0),
		STEEL,
		Enum.Material.Metal
	)
	d(
		parent,
		"WrenchJawL",
		Vector3.new(2.2, 4, 1.2),
		base * CFrame.new(-2.6, 35, 0),
		STEEL,
		Enum.Material.Metal
	)
	d(
		parent,
		"WrenchJawR",
		Vector3.new(2.2, 4, 1.2),
		base * CFrame.new(2.6, 35, 0),
		STEEL,
		Enum.Material.Metal
	)
	d(
		parent,
		"WrenchGrip",
		Vector3.new(2.8, 9, 1.4),
		base * CFrame.new(0, 6, 0),
		YELLOW,
		Enum.Material.Plastic
	)
end

local function mushrooms(parent: Instance, x: number, z: number)
	local rng = Random.new(77)
	for i = 0, 9 do
		local a = i / 10 * math.pi * 2
		local r = 9 + rng:NextNumber(-1, 1)
		local h = rng:NextNumber(2, 5)
		local px, pz = x + math.cos(a) * r, z + math.sin(a) * r
		Props.cylinder(
			parent,
			"Stalk",
			h,
			1.2,
			Vector3.new(px, 0, pz),
			Color3.fromRGB(236, 230, 214),
			{ collide = false, query = false, shadow = false }
		)
		Props.cylinder(
			parent,
			"Cap",
			0.9,
			h * 1.4,
			Vector3.new(px, h, pz),
			if i % 3 == 0 then Color3.fromRGB(70, 200, 190) else Color3.fromRGB(190, 60, 70),
			{ collide = false, query = false, shadow = false }
		)
		d(
			parent,
			"Glow",
			Vector3.new(0.5, 0.5, 0.5),
			Vector3.new(px, h + 1.2, pz),
			Color3.fromRGB(150, 255, 220),
			Enum.Material.Neon
		)
	end
end

local function carTower(parent: Instance, x: number, z: number)
	local colors = {
		RED,
		Color3.fromRGB(52, 98, 150),
		YELLOW,
		Color3.fromRGB(70, 128, 84),
		Color3.fromRGB(190, 120, 50),
		WHITE,
	}
	for i = 0, 5 do
		local yaw = math.rad((i * 37) % 30 - 15)
		d(
			parent,
			"SquashedCar",
			Vector3.new(6, 2.2, 10),
			CFrame.new(x, 1.1 + i * 2.25, z) * CFrame.Angles(0, yaw, 0),
			colors[i + 1],
			Enum.Material.Metal
		)
		d(
			parent,
			"SquashedRoof",
			Vector3.new(4.6, 0.7, 5),
			CFrame.new(x, 2.5 + i * 2.25, z - 0.4) * CFrame.Angles(0, yaw, 0),
			colors[i + 1]:Lerp(DARK, 0.3),
			Enum.Material.Metal
		)
	end
	d(
		parent,
		"TowerFlag",
		Vector3.new(0.2, 3, 4),
		Vector3.new(x, 16.5, z),
		ORANGE,
		Enum.Material.Fabric
	)
end

local function cairn(parent: Instance, x: number, z: number)
	local sizes = { 5, 4, 3.2, 2.4, 1.6 }
	local y = 0
	for i, s in sizes do
		local p = d(
			parent,
			"CairnStone",
			Vector3.new(s * 1.3, s * 0.6, s),
			CFrame.new(x + (i % 2) * 0.3, y + s * 0.3, z) * CFrame.Angles(0, i, 0),
			Color3.fromRGB(176, 178, 182),
			Enum.Material.Slate
		)
		p.Shape = Enum.PartType.Ball
		y += s * 0.55
	end
	d(
		parent,
		"Lantern",
		Vector3.new(1, 1.4, 1),
		Vector3.new(x, y + 0.9, z),
		Color3.fromRGB(255, 190, 90),
		Enum.Material.Neon
	)
	Props.cylinder(
		parent,
		"SnowPatch",
		0.2,
		14,
		Vector3.new(x, 0.1, z),
		WHITE,
		{ collide = false, query = false, shadow = false }
	)
end

local function saucer(parent: Instance, x: number, z: number)
	for _, a in { 0, 120, 240 } do
		local rad = math.rad(a)
		d(
			parent,
			"SaucerLeg",
			Vector3.new(0.7, 8, 0.7),
			CFrame.new(x + math.cos(rad) * 5, 4, z + math.sin(rad) * 5)
				* CFrame.Angles(math.sin(rad) * 0.15, 0, -math.cos(rad) * 0.15),
			DARK,
			Enum.Material.Metal
		)
	end
	Props.cylinder(
		parent,
		"SaucerDisc",
		1.6,
		18,
		Vector3.new(x, 8, z),
		Color3.fromRGB(150, 160, 170),
		{ collide = false, query = false, shadow = false, material = Enum.Material.Metal }
	)
	Props.cylinder(
		parent,
		"SaucerDome",
		3,
		8,
		Vector3.new(x, 9.6, z),
		Color3.fromRGB(120, 230, 200),
		{ collide = false, query = false, shadow = false, material = Enum.Material.Glass }
	)
	for i = 0, 7 do
		local a = i / 8 * math.pi * 2
		d(
			parent,
			"SaucerLight",
			Vector3.new(0.6, 0.6, 0.6),
			Vector3.new(x + math.cos(a) * 8.4, 8.2, z + math.sin(a) * 8.4),
			Color3.fromRGB(150, 255, 200),
			Enum.Material.Neon
		)
	end
end

local function giantTyre(parent: Instance, x: number, z: number)
	cyl(
		parent,
		"GiantTyre",
		6,
		22,
		CFrame.new(x, 11, z) * CFrame.Angles(0, math.rad(25), 0),
		Color3.fromRGB(26, 26, 28),
		Enum.Material.Rubber
	)
	cyl(
		parent,
		"GiantHub",
		6.4,
		11,
		CFrame.new(x, 11, z) * CFrame.Angles(0, math.rad(25), 0),
		STEEL,
		Enum.Material.Metal
	)
	for i = 0, 4 do
		local a = i / 5 * math.pi * 2
		d(
			parent,
			"Lug",
			Vector3.new(0.8, 0.8, 6.6),
			CFrame.new(x, 11, z)
				* CFrame.Angles(0, math.rad(25), 0)
				* CFrame.new(math.cos(a) * 3.2, math.sin(a) * 3.2, 0),
			DARK,
			Enum.Material.Metal
		)
	end
end

local function duck(parent: Instance, x: number, z: number)
	local c = Color3.fromRGB(250, 214, 50)
	d(
		parent,
		"DuckBody",
		Vector3.new(7, 4.4, 5),
		Vector3.new(x, 2.4, z),
		c,
		Enum.Material.SmoothPlastic
	).Shape =
		Enum.PartType.Ball
	d(
		parent,
		"DuckHead",
		Vector3.new(3.4, 3.4, 3.4),
		Vector3.new(x + 2.8, 5.4, z),
		c,
		Enum.Material.SmoothPlastic
	).Shape =
		Enum.PartType.Ball
	d(
		parent,
		"DuckBeak",
		Vector3.new(2, 0.8, 2),
		Vector3.new(x + 4.8, 5.1, z),
		ORANGE,
		Enum.Material.SmoothPlastic
	)
	d(
		parent,
		"DuckTail",
		Vector3.new(2, 2, 1.6),
		Vector3.new(x - 3.4, 3.4, z),
		c,
		Enum.Material.SmoothPlastic
	)
	for _, dz in { -0.9, 0.9 } do
		d(
			parent,
			"DuckEye",
			Vector3.new(0.5, 0.5, 0.5),
			Vector3.new(x + 3.9, 6.2, z + dz),
			DARK,
			Enum.Material.SmoothPlastic
		)
	end
end

function CuriosityDetail.build(props: Instance)
	local folder = Instance.new("Folder")
	folder.Name = "CuriosityDetail"
	-- Each curiosity tries its spots in order and settles on the first one with no road close by.
	local list: { { label: string, build: (Instance, number, number) -> (), spots: { { number } } } } =
		{
			{
				label = "crashed plane",
				build = crashedPlane,
				spots = { { -1900, 300 }, { -1850, 380 }, { -1960, 240 } },
			},
			{
				label = "sofa",
				build = sofa,
				spots = { { 420, -140 }, { 360, -200 }, { 480, -90 } },
			},
			{
				label = "giant wrench",
				build = wrench,
				spots = {
					{ 700, 1180 },
					{ 640, 1160 },
					{ 760, 1240 },
					{ 560, 1240 },
					{ 1040, 1180 },
				},
			},
			{
				label = "mushroom ring",
				build = mushrooms,
				spots = { { -980, 1250 }, { -1020, 1180 }, { -940, 1300 } },
			},
			{
				label = "car tower",
				build = carTower,
				spots = { { 1180, 2420 }, { 1240, 2480 }, { 1120, 2380 } },
			},
			{
				label = "cairn",
				build = cairn,
				spots = { { 70, 2880 }, { 120, 2840 }, { -60, 2900 } },
			},
			{
				label = "saucer",
				build = saucer,
				spots = { { 1840, 470 }, { 1800, 540 }, { 1880, 400 } },
			},
			{
				label = "giant tyre",
				build = giantTyre,
				spots = {
					{ -160, -210 },
					{ -260, -260 },
					{ -300, -180 },
					{ -200, -320 },
					{ -360, -300 },
				},
			},
			{
				label = "rubber duck",
				build = duck,
				spots = { { -285, 765 }, { -270, 800 }, { -240, 770 } },
			},
		}
	for _, item in list do
		for _, spot in item.spots do
			if Roads.inCorridor(Vector3.new(spot[1], 0, spot[2]), 16) == false then
				item.build(folder, spot[1], spot[2])
				break
			end
		end
	end
	folder.Parent = props
end

return CuriosityDetail
