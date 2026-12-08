--!strict
-- SquareDetail (map lane art pass): the Town Square paving was nice but sat in a bare lawn. This wraps it: low hedges on
-- three sides, flower beds at the corners, picnic tables with umbrellas, a bike rack, bins, stepping stones off the east
-- side, and strings of warm lights between poles so the square reads at dusk. Decor only (no collide, no query, no
-- shadow) under Map.Props, roughly 300 parts. SquareRoad comes in at the south edge, so that side stays open.

local Kit = require(script.Parent.Kit)
local Props = require(script.Parent.Props)

local SquareDetail = {}

local CX, CZ, HALF = 170, 80, 28
local HEDGE = Color3.fromRGB(52, 100, 52)
local WOOD = Color3.fromRGB(142, 104, 66)
local DARK = Color3.fromRGB(40, 40, 44)
local WARM = Color3.fromRGB(255, 226, 150)
local FLOWERS = {
	Color3.fromRGB(226, 70, 80),
	Color3.fromRGB(240, 200, 60),
	Color3.fromRGB(230, 130, 190),
	Color3.fromRGB(250, 250, 244),
	Color3.fromRGB(150, 110, 220),
}

local function hedge(
	parent: Instance,
	x0: number,
	z0: number,
	x1: number,
	z1: number,
	gapFrom: number?,
	gapTo: number?
)
	local length = math.max(math.abs(x1 - x0), math.abs(z1 - z0))
	local horizontal = math.abs(x1 - x0) > math.abs(z1 - z0)
	local step = 6
	for t = 0, length - step, step do
		local mid = t + step / 2
		if not (gapFrom and gapTo and mid > gapFrom and mid < gapTo) then
			local x = if horizontal then x0 + mid else x0
			local z = if horizontal then z0 else z0 + mid
			Kit.decor(
				parent,
				"Hedge",
				if horizontal
					then Vector3.new(step - 0.4, 2.4, 2.2)
					else Vector3.new(2.2, 2.4, step - 0.4),
				Vector3.new(x, 1.2, z),
				HEDGE,
				Enum.Material.Grass
			)
		end
	end
end

local function flowerBed(parent: Instance, x: number, z: number, rng: Random)
	Kit.decor(
		parent,
		"BedSoil",
		Vector3.new(7, 0.5, 7),
		Vector3.new(x, 0.25, z),
		Color3.fromRGB(86, 62, 44),
		Enum.Material.Ground
	)
	for i = 0, 8 do
		Kit.decor(
			parent,
			"Flower",
			Vector3.new(0.9, 0.9, 0.9),
			Vector3.new(x - 2.4 + (i % 3) * 2.4, 0.95, z - 2.4 + (i // 3) * 2.4),
			FLOWERS[rng:NextInteger(1, #FLOWERS)],
			Enum.Material.SmoothPlastic
		)
	end
end

local function picnic(parent: Instance, x: number, z: number, color: Color3)
	Kit.decor(
		parent,
		"PicnicTop",
		Vector3.new(6, 0.4, 3),
		Vector3.new(x, 2.6, z),
		WOOD,
		Enum.Material.Wood
	)
	for _, dz in { -2.4, 2.4 } do
		Kit.decor(
			parent,
			"PicnicBench",
			Vector3.new(6, 0.3, 1.1),
			Vector3.new(x, 1.6, z + dz),
			WOOD,
			Enum.Material.Wood
		)
	end
	for _, dx in { -2.2, 2.2 } do
		Kit.decor(
			parent,
			"PicnicLeg",
			Vector3.new(0.4, 2.6, 4.8),
			Vector3.new(x + dx, 1.3, z),
			DARK,
			Enum.Material.Metal
		)
	end
	Kit.decor(
		parent,
		"UmbrellaPole",
		Vector3.new(0.3, 6.4, 0.3),
		Vector3.new(x, 3.2, z),
		DARK,
		Enum.Material.Metal
	)
	Props.cylinder(
		parent,
		"Umbrella",
		0.5,
		8,
		Vector3.new(x, 6.4, z),
		color,
		{ collide = false, query = false, shadow = false, material = Enum.Material.Fabric }
	)
end

local function lightString(parent: Instance, a: Vector3, b: Vector3)
	local count = 9
	for i = 1, count - 1 do
		local t = i / count
		local sag = -math.sin(t * math.pi) * 1.6
		Kit.decor(
			parent,
			"Bulb",
			Vector3.new(0.45, 0.45, 0.45),
			a:Lerp(b, t) + Vector3.new(0, sag, 0),
			WARM,
			Enum.Material.Neon
		)
	end
	Kit.decor(
		parent,
		"Wire",
		Vector3.new(0.08, 0.08, (b - a).Magnitude),
		CFrame.lookAt((a + b) / 2 + Vector3.new(0, -0.8, 0), b + Vector3.new(0, -0.8, 0)),
		DARK,
		Enum.Material.Metal
	)
end

local function pole(parent: Instance, x: number, z: number)
	Kit.decor(
		parent,
		"LightPole",
		Vector3.new(0.5, 11, 0.5),
		Vector3.new(x, 5.5, z),
		DARK,
		Enum.Material.Metal
	)
end

function SquareDetail.build(props: Instance)
	local folder = Instance.new("Folder")
	folder.Name = "SquareDetail"
	local rng = Random.new(1207)
	local x0, x1, z0, z1 = CX - HALF - 6, CX + HALF + 6, CZ - HALF - 6, CZ + HALF + 6

	-- Hedges: west, east and north. The south side is the road end.
	hedge(folder, x0, z0 + 6, x0, z1, nil, nil)
	hedge(folder, x1, z0 + 6, x1, z1, 30, 42)
	hedge(folder, x0, z1, x1, z1, nil, nil)

	for _, corner in
		{ { x0 - 2, z1 + 2 }, { x1 + 2, z1 + 2 }, { x0 - 2, z0 + 2 }, { x1 + 2, z0 + 2 } }
	do
		if Kit.free("square flower bed", Vector3.new(corner[1], 0, corner[2]), 6) then
			flowerBed(folder, corner[1], corner[2], rng)
		end
	end

	-- Picnic tables on the lawn flanks.
	local umbrellas = {
		Color3.fromRGB(200, 56, 48),
		Color3.fromRGB(52, 98, 150),
		Color3.fromRGB(226, 178, 40),
		Color3.fromRGB(70, 128, 84),
	}
	local spots =
		{ { x0 - 14, CZ + 10 }, { x0 - 14, CZ - 10 }, { x1 + 14, CZ + 14 }, { x1 + 14, CZ - 14 } }
	for i, s in spots do
		if Kit.free("square picnic", Vector3.new(s[1], 0, s[2]), 8) then
			picnic(folder, s[1], s[2], umbrellas[i])
		end
	end

	-- Stepping stones from the east gap out across the lawn.
	for i = 0, 8 do
		Kit.decor(
			folder,
			"Stepper",
			Vector3.new(3, 0.25, 2.4),
			Vector3.new(x1 + 3 + i * 4, 0.13, CZ - 5 + math.sin(i) * 1.5),
			Color3.fromRGB(150, 148, 142),
			Enum.Material.Slate
		)
	end

	-- Bike rack and bins on the paving's north edge.
	for i = 0, 5 do
		Kit.decor(
			folder,
			"RackLoop",
			Vector3.new(0.25, 1.8, 1.4),
			Vector3.new(CX - 14 + i * 1.8, 0.9, z1 - 4),
			DARK,
			Enum.Material.Metal
		)
	end
	for _, dx in { 10, 13 } do
		Props.cylinder(
			folder,
			"Bin",
			2.6,
			1.8,
			Vector3.new(CX + dx, 0, z1 - 4),
			Color3.fromRGB(60, 90, 70),
			{ collide = false, query = false, shadow = false }
		)
	end

	-- Light strings between poles round the paving.
	local ys = 10.6
	local corners = {
		Vector3.new(CX - HALF, ys, CZ - HALF),
		Vector3.new(CX + HALF, ys, CZ - HALF),
		Vector3.new(CX + HALF, ys, CZ + HALF),
		Vector3.new(CX - HALF, ys, CZ + HALF),
	}
	for _, c in corners do
		pole(folder, c.X, c.Z)
	end
	pole(folder, CX, CZ + HALF)
	pole(folder, CX - HALF, CZ)
	pole(folder, CX + HALF, CZ)
	lightString(folder, corners[4], Vector3.new(CX, ys, CZ + HALF))
	lightString(folder, Vector3.new(CX, ys, CZ + HALF), corners[3])
	lightString(folder, corners[4], Vector3.new(CX - HALF, ys, CZ))
	lightString(folder, Vector3.new(CX - HALF, ys, CZ), corners[1])
	lightString(folder, corners[3], Vector3.new(CX + HALF, ys, CZ))
	lightString(folder, Vector3.new(CX + HALF, ys, CZ), corners[2])

	folder.Parent = props
end

return SquareDetail
