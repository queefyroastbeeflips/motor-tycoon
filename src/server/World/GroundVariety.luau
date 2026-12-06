--!strict
-- GroundVariety (map lane art pass): the big flat ground plates read as one colour from any distance. This adds
-- soft colour patches, wildflower clusters and boulder clumps round Westfield, and oil stains and puddles across
-- the Ironworks concrete. Everything is a flat or tiny decor part (no collision, no query, no shadow) under
-- Map.Props, about 330 parts, placed with Kit.scatter so nothing lands on a road.
-- Patches sit 0.03 studs above the 0.1 ground overlay (so at y 0.13) and differ by a hair in height so overlapping ones do not shimmer.

local Kit = require(script.Parent.Kit)
local Props = require(script.Parent.Props)

local GroundVariety = {}

local GRASS_PATCHES = {
	Color3.fromRGB(100, 134, 78), -- darker, lush
	Color3.fromRGB(132, 158, 92), -- lighter
	Color3.fromRGB(148, 150, 92), -- dry yellow-green
	Color3.fromRGB(128, 112, 80), -- bare earth
}
local FLOWERS = {
	Color3.fromRGB(240, 220, 90),
	Color3.fromRGB(226, 120, 130),
	Color3.fromRGB(236, 236, 230),
	Color3.fromRGB(150, 120, 200),
}
local STONE = Color3.fromRGB(122, 118, 110)

local function patch(
	parent: Instance,
	at: Vector3,
	rng: Random,
	colors: { Color3 },
	material: Enum.Material
)
	local radius = rng:NextNumber(8, 30)
	local part = Props.cylinder(
		parent,
		"GroundPatch",
		0.03,
		radius * 2,
		Vector3.new(at.X, 0.1 + rng:NextNumber(0, 0.012), at.Z),
		colors[rng:NextInteger(1, #colors)] :: Color3,
		{ material = material }
	)
	part.Size = Vector3.new(0.03, radius * 2, radius * rng:NextNumber(1.2, 1.8))
	part.CFrame = CFrame.new(at.X, 0.13 + rng:NextNumber(0, 0.012), at.Z)
		* CFrame.Angles(0, rng:NextNumber(0, math.pi), math.pi / 2)
end

local function flowers(parent: Instance, at: Vector3, rng: Random)
	local colors = FLOWERS
	local main = colors[rng:NextInteger(1, #colors)] :: Color3
	for _ = 1, 4 do
		local fx, fz = at.X + rng:NextNumber(-2.5, 2.5), at.Z + rng:NextNumber(-2.5, 2.5)
		Kit.decor(
			parent,
			"Flower",
			Vector3.new(0.5, 0.5, 0.5),
			Vector3.new(fx, 0.9, fz),
			if rng:NextNumber() > 0.25 then main else colors[rng:NextInteger(1, #colors)] :: Color3
		)
		Kit.decor(
			parent,
			"Stem",
			Vector3.new(0.12, 0.8, 0.12),
			Vector3.new(fx, 0.4, fz),
			Color3.fromRGB(80, 120, 60)
		)
	end
end

local function boulders(parent: Instance, at: Vector3, rng: Random)
	for k = 1, rng:NextInteger(2, 3) do
		local s = rng:NextNumber(2.5, 6) / k
		Kit.decor(
			parent,
			"Boulder",
			Vector3.new(s * 1.3, s * 0.85, s),
			CFrame.new(at.X + k * 2.2, s * 0.3, at.Z + rng:NextNumber(-2, 2))
				* CFrame.Angles(0, rng:NextNumber(0, 6), math.rad(rng:NextNumber(-10, 10))),
			STONE:Lerp(Color3.fromRGB(150, 140, 120), rng:NextNumber(0, 0.5)),
			Enum.Material.Slate
		)
	end
end

local function stain(parent: Instance, at: Vector3, rng: Random)
	local w = rng:NextNumber(3, 9)
	local part = Kit.decor(
		parent,
		"OilStain",
		Vector3.new(w, 0.03, w * rng:NextNumber(0.6, 1)),
		CFrame.new(at.X, 0.13 + rng:NextNumber(0, 0.012), at.Z)
			* CFrame.Angles(0, rng:NextNumber(0, math.pi), 0),
		Color3.fromRGB(58, 58, 62),
		Enum.Material.Concrete
	)
	part.Transparency = rng:NextNumber(0.2, 0.5)
end

local function puddle(parent: Instance, at: Vector3, rng: Random)
	local d = rng:NextNumber(4, 10)
	local part = Props.cylinder(
		parent,
		"Puddle",
		0.04,
		d,
		Vector3.new(at.X, 0.15 + rng:NextNumber(0, 0.01), at.Z),
		Color3.fromRGB(96, 110, 124),
		{ material = Enum.Material.Glass, transparency = 0.35 }
	)
	part.Size = Vector3.new(0.04, d, d * rng:NextNumber(0.6, 1))
end

function GroundVariety.build(props: Instance)
	local folder = Instance.new("Folder")
	folder.Name = "GroundVariety"
	-- Town core (shops, yards, square, fuel station) is left to its own paving and stays out of these scatters.
	local townCore = { { -150, 350, -280, 140 } }
	Kit.scatter(70, 1101, -420, 420, -420, 420, 18, townCore, function(at, rng)
		patch(folder, at, rng, GRASS_PATCHES, Enum.Material.Grass)
	end)
	Kit.scatter(34, 1102, -420, 420, -420, 420, 14, townCore, function(at, rng)
		flowers(folder, at, rng)
	end)
	Kit.scatter(22, 1103, -480, 480, -450, 450, 20, townCore, function(at, rng)
		boulders(folder, at, rng)
	end)
	-- Ironworks concrete: stains and puddles over the district rectangle (roads excluded by the scatter).
	Kit.scatter(60, 1104, 470, 1330, 980, 1620, 12, nil, function(at, rng)
		stain(folder, at, rng)
	end)
	Kit.scatter(22, 1105, 470, 1330, 980, 1620, 14, nil, function(at, rng)
		puddle(folder, at, rng)
	end)
	folder.Parent = props
end

return GroundVariety
