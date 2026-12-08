--!strict
-- BiomeDetail (map lane art pass): each outer region gets the plants and props that say what it is, so the
-- Dustbowl, Bogwater, Whiteout Valley and Old Smokey stop looking like recolored grass.
-- Dustbowl: cacti, tumbleweeds, cattle skulls, dead trees, wagon wheels. Bogwater: cattails, mossy dead trees,
-- mushrooms. Whiteout Valley: snowy pines, snowmen, ice spikes. Old Smokey: charred trees and embers.
-- Decor only (no collision, no query, no shadow), scattered clear of roads, pits, the lake and the town core.

local Kit = require(script.Parent.Kit)
local Regions = require(game:GetService("ReplicatedStorage").Shared.Config.Regions)

local BiomeDetail = {}

type Rect = { number }

local function rgb(r: number, g: number, b: number): Color3
	return Color3.fromRGB(r, g, b)
end

local function ball(
	parent: Instance,
	name: string,
	diameter: number,
	at: Vector3,
	color: Color3,
	material: Enum.Material?
)
	local part =
		Kit.decor(parent, name, Vector3.new(diameter, diameter, diameter), at, color, material)
	part.Shape = Enum.PartType.Ball
	return part
end

local function column(
	parent: Instance,
	name: string,
	height: number,
	diameter: number,
	base: Vector3,
	color: Color3,
	material: Enum.Material?
)
	local part = Kit.decor(
		parent,
		name,
		Vector3.new(height, diameter, diameter),
		CFrame.new(base + Vector3.new(0, height / 2, 0)) * CFrame.Angles(0, 0, math.pi / 2),
		color,
		material
	)
	part.Shape = Enum.PartType.Cylinder
	return part
end

-- Dustbowl ------------------------------------------------------------------------------------------------------

local function cactus(parent: Instance, at: Vector3, rng: Random)
	local green = rgb(76, 118, 70)
	local h = rng:NextNumber(5, 9)
	column(parent, "CactusTrunk", h, 1.6, at, green, Enum.Material.Grass)
	for _, side in { -1, 1 } do
		if rng:NextNumber() < 0.75 then
			local armH = rng:NextNumber(1.8, 3.2)
			local y = rng:NextNumber(h * 0.35, h * 0.6)
			Kit.decor(
				parent,
				"CactusElbow",
				Vector3.new(1.6, 0.9, 0.9),
				at + Vector3.new(side * 1.1, y, 0),
				green,
				Enum.Material.Grass
			)
			column(
				parent,
				"CactusArm",
				armH,
				0.9,
				at + Vector3.new(side * 1.8, y - 0.2, 0),
				green,
				Enum.Material.Grass
			)
		end
	end
end

local function tumbleweed(parent: Instance, at: Vector3, rng: Random)
	local size = rng:NextNumber(2, 3.4)
	local part = ball(
		parent,
		"Tumbleweed",
		size,
		at + Vector3.new(0, size / 2, 0),
		rgb(150, 120, 74),
		Enum.Material.Wood
	)
	part.Transparency = 0.25
end

local function skull(parent: Instance, at: Vector3, rng: Random)
	local bone = rgb(226, 220, 200)
	local yaw = rng:NextNumber(0, math.pi * 2)
	local base = CFrame.new(at + Vector3.new(0, 0.5, 0)) * CFrame.Angles(0, yaw, 0)
	Kit.decor(parent, "SkullHead", Vector3.new(1.4, 1, 1.8), base, bone, Enum.Material.Slate)
	for _, side in { -1, 1 } do
		Kit.decor(
			parent,
			"SkullHorn",
			Vector3.new(1.8, 0.3, 0.3),
			base * CFrame.new(side * 1.3, 0.5, 0.2) * CFrame.Angles(0, 0, math.rad(side * 20)),
			bone,
			Enum.Material.Slate
		)
	end
end

local function deadTree(parent: Instance, at: Vector3, rng: Random, color: Color3)
	local h = rng:NextNumber(7, 12)
	column(parent, "DeadTrunk", h, 1.1, at, color, Enum.Material.Wood)
	for _ = 1, rng:NextInteger(2, 4) do
		local y = rng:NextNumber(h * 0.4, h * 0.9)
		local yaw = rng:NextNumber(0, math.pi * 2)
		local len = rng:NextNumber(2.5, 5)
		local c = CFrame.new(at + Vector3.new(0, y, 0))
			* CFrame.Angles(0, yaw, 0)
			* CFrame.Angles(0, 0, math.rad(rng:NextNumber(25, 55)))
		Kit.decor(
			parent,
			"DeadBranch",
			Vector3.new(len, 0.4, 0.4),
			c * CFrame.new(len / 2, 0, 0),
			color,
			Enum.Material.Wood
		)
	end
end

local function wagonWheel(parent: Instance, at: Vector3, rng: Random)
	local wood = rng:NextNumber() < 0.5 and rgb(120, 88, 60) or rgb(96, 70, 50)
	local yaw = rng:NextNumber(0, math.pi)
	local base = CFrame.new(at + Vector3.new(0, 2.2, 0))
		* CFrame.Angles(0, yaw, math.rad(rng:NextNumber(-12, 12)))
	local rim =
		Kit.decor(parent, "WheelRim", Vector3.new(0.5, 4.4, 4.4), base, wood, Enum.Material.Wood)
	rim.Shape = Enum.PartType.Cylinder
	rim.Transparency = 0.1
	for k = 0, 2 do
		Kit.decor(
			parent,
			"WheelSpoke",
			Vector3.new(0.4, 4.2, 0.35),
			base * CFrame.Angles(math.rad(k * 60), 0, 0),
			wood,
			Enum.Material.Wood
		)
	end
end

-- Bogwater --------------------------------------------------------------------------------------------------------

local function cattails(parent: Instance, at: Vector3, rng: Random)
	for _ = 1, rng:NextInteger(4, 7) do
		local off = Vector3.new(rng:NextNumber(-1.6, 1.6), 0, rng:NextNumber(-1.6, 1.6))
		local h = rng:NextNumber(4, 6.5)
		Kit.decor(
			parent,
			"Reed",
			Vector3.new(0.18, h, 0.18),
			at + off + Vector3.new(0, h / 2, 0),
			rgb(88, 118, 56),
			Enum.Material.Grass
		)
		Kit.decor(
			parent,
			"CattailHead",
			Vector3.new(0.4, 1.1, 0.4),
			at + off + Vector3.new(0, h + 0.2, 0),
			rgb(96, 62, 40),
			Enum.Material.Fabric
		)
	end
end

local function mushrooms(parent: Instance, at: Vector3, rng: Random)
	local caps = { rgb(196, 70, 60), rgb(220, 190, 130), rgb(150, 90, 150) }
	for _ = 1, rng:NextInteger(2, 4) do
		local off = Vector3.new(rng:NextNumber(-1.2, 1.2), 0, rng:NextNumber(-1.2, 1.2))
		local h = rng:NextNumber(0.9, 2)
		column(parent, "MushroomStem", h, 0.5, at + off, rgb(224, 216, 196), Enum.Material.Fabric)
		local cap = ball(
			parent,
			"MushroomCap",
			h * 1.1,
			at + off + Vector3.new(0, h, 0),
			caps[rng:NextInteger(1, #caps)],
			Enum.Material.Fabric
		)
		cap.Size = Vector3.new(h * 1.3, h * 0.6, h * 1.3)
	end
end

-- Whiteout Valley -----------------------------------------------------------------------------------------------------

local function snowPine(parent: Instance, at: Vector3, rng: Random)
	local h = rng:NextNumber(10, 16)
	column(parent, "PineTrunk", 3, 1, at, rgb(80, 58, 42), Enum.Material.Wood)
	local tiers = rng:NextInteger(3, 4)
	for i = 0, tiers - 1 do
		local w = (tiers - i) * 2.6 + 1.5
		local y = 2.5 + i * (h - 3) / tiers
		Kit.decor(
			parent,
			"PineTier",
			Vector3.new(w, 2.6, w),
			at + Vector3.new(0, y + 1.3, 0),
			rgb(40, 82, 60),
			Enum.Material.Grass
		)
		Kit.decor(
			parent,
			"PineSnow",
			Vector3.new(w * 0.8, 0.7, w * 0.8),
			at + Vector3.new(0, y + 2.7, 0),
			rgb(240, 244, 248),
			Enum.Material.Snow
		)
	end
end

local function snowman(parent: Instance, at: Vector3, rng: Random)
	local white = rgb(242, 246, 250)
	ball(parent, "SnowBase", 3.4, at + Vector3.new(0, 1.7, 0), white, Enum.Material.Snow)
	ball(parent, "SnowMid", 2.5, at + Vector3.new(0, 4.4, 0), white, Enum.Material.Snow)
	ball(parent, "SnowHead", 1.8, at + Vector3.new(0, 6.4, 0), white, Enum.Material.Snow)
	local yaw = rng:NextNumber(0, math.pi * 2)
	local c = CFrame.new(at + Vector3.new(0, 6.4, 0)) * CFrame.Angles(0, yaw, 0)
	Kit.decor(
		parent,
		"Carrot",
		Vector3.new(0.3, 0.3, 1),
		c * CFrame.new(0, -0.1, -1.2),
		rgb(236, 120, 40),
		Enum.Material.SmoothPlastic
	)
	Kit.decor(
		parent,
		"HatBrim",
		Vector3.new(1.8, 0.2, 1.8),
		c * CFrame.new(0, 0.9, 0),
		rgb(30, 30, 34),
		Enum.Material.Fabric
	)
	Kit.decor(
		parent,
		"HatTop",
		Vector3.new(1.1, 1, 1.1),
		c * CFrame.new(0, 1.5, 0),
		rgb(30, 30, 34),
		Enum.Material.Fabric
	)
	Kit.decor(
		parent,
		"Scarf",
		Vector3.new(2.2, 0.4, 2.2),
		at + Vector3.new(0, 5.5, 0),
		rgb(196, 50, 50),
		Enum.Material.Fabric
	)
end

local function iceSpikes(parent: Instance, at: Vector3, rng: Random)
	for _ = 1, rng:NextInteger(3, 5) do
		local off = Vector3.new(rng:NextNumber(-2, 2), 0, rng:NextNumber(-2, 2))
		local h = rng:NextNumber(3, 8)
		local tilt = CFrame.Angles(
			math.rad(rng:NextNumber(-12, 12)),
			rng:NextNumber(0, 6),
			math.rad(rng:NextNumber(-12, 12))
		)
		local p = Kit.decor(
			parent,
			"IceSpike",
			Vector3.new(1.1, h, 1.1),
			CFrame.new(at + off + Vector3.new(0, h / 2, 0)) * tilt,
			rgb(170, 214, 238),
			Enum.Material.Ice
		)
		p.Transparency = 0.2
	end
end

-- Old Smokey ----------------------------------------------------------------------------------------------------------

local function embers(parent: Instance, at: Vector3, rng: Random)
	for _ = 1, rng:NextInteger(2, 4) do
		local off = Vector3.new(rng:NextNumber(-1.5, 1.5), 0, rng:NextNumber(-1.5, 1.5))
		local p = Kit.decor(
			parent,
			"Ember",
			Vector3.new(0.7, 0.3, 0.7),
			at + off + Vector3.new(0, 0.2, 0),
			rgb(255, 120, 40),
			Enum.Material.Neon
		)
		p.Transparency = 0.15
	end
	Kit.decor(
		parent,
		"CinderBed",
		Vector3.new(4.5, 0.2, 4.5),
		at + Vector3.new(0, 0.12, 0),
		rgb(30, 28, 28),
		Enum.Material.Slate
	)
end

function BiomeDetail.build(props: Instance)
	local folder = Instance.new("Folder")
	folder.Name = "BiomeDetail"
	local avoid: { Rect } = {
		{ -380, -140, 660, 900 },
		{ -150, 350, -280, 140 },
	}
	for _, hole in Regions.HOLES do
		table.insert(avoid, { hole.minX - 12, hole.maxX + 12, hole.minZ - 12, hole.maxZ + 12 })
	end

	local function scatter(
		id: string,
		count: number,
		seed: number,
		margin: number,
		place: (Vector3, Random) -> ()
	)
		local region = Regions.get(id)
		if not region then
			return
		end
		local hw, hd = region.width / 2 - 20, region.depth / 2 - 20
		Kit.scatter(
			count,
			seed,
			region.center.X - hw,
			region.center.X + hw,
			region.center.Z - hd,
			region.center.Z + hd,
			margin,
			avoid,
			place
		)
	end

	scatter("Dustbowl", 44, 3101, 14, function(at, rng)
		cactus(folder, at, rng)
	end)
	scatter("Dustbowl", 18, 3102, 12, function(at, rng)
		tumbleweed(folder, at, rng)
	end)
	scatter("Dustbowl", 12, 3103, 12, function(at, rng)
		skull(folder, at, rng)
	end)
	scatter("Dustbowl", 14, 3104, 14, function(at, rng)
		deadTree(folder, at, rng, rgb(120, 100, 80))
	end)
	scatter("Dustbowl", 6, 3105, 14, function(at, rng)
		wagonWheel(folder, at, rng)
	end)

	scatter("Bogwater", 64, 3111, 12, function(at, rng)
		cattails(folder, at, rng)
	end)
	scatter("Bogwater", 16, 3112, 14, function(at, rng)
		deadTree(folder, at, rng, rgb(70, 78, 56))
	end)
	scatter("Bogwater", 30, 3113, 12, function(at, rng)
		mushrooms(folder, at, rng)
	end)

	scatter("WhiteoutValley", 54, 3121, 14, function(at, rng)
		snowPine(folder, at, rng)
	end)
	scatter("WhiteoutValley", 7, 3122, 14, function(at, rng)
		snowman(folder, at, rng)
	end)
	scatter("WhiteoutValley", 38, 3123, 12, function(at, rng)
		iceSpikes(folder, at, rng)
	end)

	scatter("OldSmokey", 22, 3131, 14, function(at, rng)
		deadTree(folder, at, rng, rgb(36, 32, 32))
	end)
	scatter("OldSmokey", 26, 3132, 12, function(at, rng)
		embers(folder, at, rng)
	end)

	folder.Parent = props
end

return BiomeDetail
