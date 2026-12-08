--!strict
-- RegionVariety (map lane art pass 2): GroundVariety only dressed Westfield and the Ironworks concrete, so every other
-- region read as one flat colour from the road. This gives each outer region its own ground patches and small props
-- (needle beds and fallen logs in Pine Ridge, gravel and rubble in the quarry, ash and cinders at Old Smokey, dry brush
-- in the Dustbowl, reeds in Bogwater, drifts and ice in Whiteout) plus colour patches and boulders over the open country.
-- Everything is a flat or tiny decor part (no collision, no query, no shadow) under Map.Props, placed with Kit.scatter
-- so nothing lands on a road. Pits, the gorge, Lake Rust and the town core are skipped.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Kit = require(script.Parent.Kit)
local Props = require(script.Parent.Props)
local Regions = require(ReplicatedStorage.Shared.Config.Regions)

local RegionVariety = {}

type Rect = { number }

-- Region ground is a 0.1 stud overlay (Ground.luau) over plates topped at y = 0, so flat decor has to sit above that.
local OVERLAY_TOP = 0.1

local function rgb(r: number, g: number, b: number): Color3
	return Color3.fromRGB(r, g, b)
end

local function pick(rng: Random, list: { Color3 }): Color3
	return list[rng:NextInteger(1, #list)] :: Color3
end

-- A flat oval colour patch, a hair above the ground (heights differ a little so overlaps do not shimmer).
local function patch(
	parent: Instance,
	at: Vector3,
	rng: Random,
	colors: { Color3 },
	material: Enum.Material,
	minR: number,
	maxR: number,
	name: string
)
	local radius = rng:NextNumber(minR, maxR)
	local part = Props.cylinder(
		parent,
		name,
		0.03,
		radius * 2,
		Vector3.new(at.X, OVERLAY_TOP + 0.03, at.Z),
		pick(rng, colors),
		{ material = material }
	)
	part.Size = Vector3.new(0.03, radius * 2, radius * rng:NextNumber(1.2, 1.8))
	part.CFrame = CFrame.new(at.X, OVERLAY_TOP + 0.03 + rng:NextNumber(0, 0.012), at.Z)
		* CFrame.Angles(0, rng:NextNumber(0, math.pi), math.pi / 2)
end

local function rock(
	parent: Instance,
	at: Vector3,
	rng: Random,
	base: Color3,
	material: Enum.Material,
	big: number
)
	local s = rng:NextNumber(1.5, math.max(1.6, big))
	Kit.decor(
		parent,
		"Rock",
		Vector3.new(s * 1.3, s * 0.8, s),
		CFrame.new(at.X, s * 0.25, at.Z)
			* CFrame.Angles(0, rng:NextNumber(0, 6), math.rad(rng:NextNumber(-8, 8))),
		base:Lerp(rgb(160, 150, 130), rng:NextNumber(0, 0.4)),
		material
	)
end

local function rockPile(
	parent: Instance,
	at: Vector3,
	rng: Random,
	base: Color3,
	material: Enum.Material,
	big: number
)
	for k = 1, rng:NextInteger(2, 4) do
		rock(
			parent,
			Vector3.new(at.X + rng:NextNumber(-3, 3), 0, at.Z + rng:NextNumber(-3, 3)),
			rng,
			base,
			material,
			big / k
		)
	end
end

-- A fallen log lying flat (a cylinder's long axis is X before it is turned).
local function fallenLog(parent: Instance, at: Vector3, rng: Random)
	local len = rng:NextNumber(5, 10)
	local d = rng:NextNumber(0.9, 1.5)
	Kit.decor(
		parent,
		"FallenLog",
		Vector3.new(len, d, d),
		CFrame.new(at.X, d / 2, at.Z) * CFrame.Angles(0, rng:NextNumber(0, math.pi), 0),
		rgb(96, 70, 46),
		Enum.Material.Wood
	).Shape =
		Enum.PartType.Cylinder
end

local function stump(parent: Instance, at: Vector3, rng: Random)
	local part = Props.cylinder(
		parent,
		"Stump",
		rng:NextNumber(1, 1.8),
		rng:NextNumber(1.6, 2.6),
		Vector3.new(at.X, 0, at.Z),
		rgb(104, 78, 52),
		{ material = Enum.Material.Wood }
	)
	part.CanCollide = false
	part.CanQuery = false
	part.CastShadow = false
end

-- A few thin leaf blades leaning out from one point (ferns, reeds, dry grass).
local function tuft(parent: Instance, at: Vector3, rng: Random, color: Color3, height: number)
	for _ = 1, 5 do
		local h = height * rng:NextNumber(0.6, 1.1)
		local lean = math.rad(rng:NextNumber(-22, 22))
		Kit.decor(
			parent,
			"Blade",
			Vector3.new(0.18, h, 0.5),
			CFrame.new(at.X + rng:NextNumber(-0.8, 0.8), h / 2, at.Z + rng:NextNumber(-0.8, 0.8))
				* CFrame.Angles(0, rng:NextNumber(0, math.pi), lean),
			color:Lerp(rgb(255, 255, 255), rng:NextNumber(0, 0.12)),
			Enum.Material.Grass
		)
	end
end

local function drift(parent: Instance, at: Vector3, rng: Random)
	local d = rng:NextNumber(5, 14)
	local part = Kit.decor(
		parent,
		"Drift",
		Vector3.new(d, d * 0.6, d),
		CFrame.new(at.X, 0, at.Z),
		rgb(240, 244, 248),
		Enum.Material.Snow
	)
	part.Shape = Enum.PartType.Ball
end

local function bush(parent: Instance, at: Vector3, rng: Random)
	local d = rng:NextNumber(1.6, 3)
	local part = Kit.decor(
		parent,
		"DryBush",
		Vector3.new(d, d * 0.8, d),
		CFrame.new(at.X, d * 0.3, at.Z),
		pick(rng, { rgb(150, 124, 78), rgb(132, 108, 66), rgb(166, 140, 92) }),
		Enum.Material.Grass
	)
	part.Shape = Enum.PartType.Ball
end

-- A flat pool of water, ice or similar.
local function pool(
	parent: Instance,
	name: string,
	at: Vector3,
	rng: Random,
	color: Color3,
	material: Enum.Material,
	transparency: number,
	minD: number,
	maxD: number
)
	local d = rng:NextNumber(minD, maxD)
	local part = Props.cylinder(
		parent,
		name,
		0.04,
		d,
		Vector3.new(at.X, OVERLAY_TOP + 0.06, at.Z),
		color,
		{ material = material, transparency = transparency }
	)
	part.Size = Vector3.new(0.04, d, d * rng:NextNumber(0.6, 1))
end

-- True when nothing solid from the buildings folder is within `radius` of the spot (so props never end up in a wall).
local function clearOfBuildings(buildings: Instance?, at: Vector3, radius: number): boolean
	if not buildings then
		return true
	end
	local params = OverlapParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	params.FilterDescendantsInstances = { buildings }
	return #workspace:GetPartBoundsInRadius(Vector3.new(at.X, 3, at.Z), radius, params) == 0
end

local function barrels(parent: Instance, at: Vector3, rng: Random)
	local colors = { rgb(176, 58, 46), rgb(52, 96, 160), rgb(200, 150, 40), rgb(72, 76, 82) }
	local color = pick(rng, colors)
	for k = 1, rng:NextInteger(3, 5) do
		local part = Props.cylinder(
			parent,
			"Barrel",
			3,
			2,
			Vector3.new(at.X + (k % 3) * 2.3, 0.1, at.Z + math.floor(k / 3) * 2.3),
			color,
			{ material = Enum.Material.Metal }
		)
		part.CanCollide = false
		part.CanQuery = false
		part.CastShadow = false
	end
end

local function palletStack(parent: Instance, at: Vector3, rng: Random)
	local wood = rgb(150, 112, 74)
	local n = rng:NextInteger(2, 4)
	local angle = CFrame.Angles(0, rng:NextNumber(0, math.pi), 0)
	for i = 1, n do
		Kit.decor(
			parent,
			"Pallet",
			Vector3.new(4, 0.5, 4),
			CFrame.new(at.X, 0.35 + (i - 1) * 0.55, at.Z) * angle,
			wood:Lerp(rgb(110, 84, 56), rng:NextNumber(0, 0.5)),
			Enum.Material.Wood
		)
	end
	if rng:NextNumber() > 0.4 then
		local s = rng:NextNumber(2.2, 3)
		Kit.decor(
			parent,
			"PalletCrate",
			Vector3.new(s, s, s),
			CFrame.new(at.X, 0.35 + n * 0.55 + s / 2, at.Z) * angle,
			rgb(176, 140, 90),
			Enum.Material.Wood
		)
	end
end

local function cones(parent: Instance, at: Vector3, rng: Random)
	for k = 1, 3 do
		local part = Props.cylinder(
			parent,
			"Cone",
			1.6,
			0.9,
			Vector3.new(at.X + k * 1.8, 0.1, at.Z + rng:NextNumber(-0.5, 0.5)),
			rgb(236, 110, 36),
			{ material = Enum.Material.Plastic }
		)
		part.CanCollide = false
		part.CanQuery = false
		part.CastShadow = false
	end
end

local function hazardStripes(parent: Instance, at: Vector3, rng: Random)
	local angle = CFrame.Angles(0, rng:NextNumber(0, math.pi), 0)
	for k = 0, 5 do
		Kit.decor(
			parent,
			"HazardStripe",
			Vector3.new(1.2, 0.03, 5),
			CFrame.new(at.X, OVERLAY_TOP + 0.04, at.Z)
				* angle
				* CFrame.new(k * 2.4 - 6, 0, 0)
				* CFrame.Angles(0, math.rad(35), 0),
			if k % 2 == 0 then rgb(240, 190, 40) else rgb(34, 34, 38)
		)
	end
end

local function drain(parent: Instance, at: Vector3, rng: Random)
	local angle = CFrame.Angles(0, rng:NextNumber(0, math.pi), 0)
	Kit.decor(
		parent,
		"Drain",
		Vector3.new(4, 0.03, 2.4),
		CFrame.new(at.X, OVERLAY_TOP + 0.04, at.Z) * angle,
		rgb(34, 36, 40),
		Enum.Material.Metal
	)
	for k = -2, 2 do
		Kit.decor(
			parent,
			"DrainBar",
			Vector3.new(0.18, 0.05, 2.2),
			CFrame.new(at.X, OVERLAY_TOP + 0.06, at.Z) * angle * CFrame.new(k * 0.7, 0, 0),
			rgb(92, 94, 100),
			Enum.Material.Metal
		)
	end
end

local function tireStack(parent: Instance, at: Vector3, rng: Random)
	for k = 1, rng:NextInteger(2, 4) do
		local part = Props.cylinder(
			parent,
			"Tire",
			0.8,
			2.6,
			Vector3.new(at.X + rng:NextNumber(-0.15, 0.15), 0.1 + (k - 1) * 0.8, at.Z),
			rgb(28, 28, 30),
			{ material = Enum.Material.Rubber }
		)
		part.CanCollide = false
		part.CanQuery = false
		part.CastShadow = false
	end
end
local function insetRect(region: Regions.Region, inset: number): Rect
	local hw, hd = region.width / 2 - inset, region.depth / 2 - inset
	return {
		region.center.X - hw,
		region.center.X + hw,
		region.center.Z - hd,
		region.center.Z + hd,
	}
end

-- Places that must stay clear: pits, the gorge, Lake Rust and the town core.
local function avoidList(): { Rect }
	local list: { Rect } = {
		{ -380, -140, 660, 900 }, -- Lake Rust and its banks
		{ -150, 350, -280, 140 }, -- town core
	}
	for _, hole in Regions.HOLES do
		table.insert(list, { hole.minX - 12, hole.maxX + 12, hole.minZ - 12, hole.maxZ + 12 })
	end
	return list
end

function RegionVariety.build(props: Instance)
	local folder = Instance.new("Folder")
	folder.Name = "RegionVariety"
	local avoid = avoidList()

	local function scatter(id: string, count: number, seed: number, place: (Vector3, Random) -> ())
		local region = Regions.get(id)
		if not region then
			return
		end
		local r = insetRect(region, 20)
		Kit.scatter(count, seed, r[1], r[2], r[3], r[4], 14, avoid, place)
	end

	-- Pine Ridge: needle beds, moss, ferns, logs, stumps, mossy rocks.
	local needles = { rgb(46, 78, 44), rgb(96, 74, 48), rgb(70, 100, 58), rgb(84, 64, 44) }
	scatter("PineRidge", 70, 2101, function(at, rng)
		patch(folder, at, rng, needles, Enum.Material.Grass, 10, 32, "NeedleBed")
	end)
	scatter("PineRidge", 40, 2102, function(at, rng)
		tuft(folder, at, rng, rgb(60, 112, 58), 2.4)
	end)
	scatter("PineRidge", 14, 2103, function(at, rng)
		fallenLog(folder, at, rng)
	end)
	scatter("PineRidge", 14, 2104, function(at, rng)
		stump(folder, at, rng)
	end)
	scatter("PineRidge", 16, 2105, function(at, rng)
		rockPile(folder, at, rng, rgb(104, 112, 98), Enum.Material.Slate, 5)
	end)

	-- Crusher Quarry: gravel and dust patches, rubble.
	local gravel =
		{ rgb(150, 144, 134), rgb(124, 118, 108), rgb(164, 150, 124), rgb(110, 106, 100) }
	scatter("CrusherQuarry", 40, 2111, function(at, rng)
		patch(folder, at, rng, gravel, Enum.Material.Pebble, 6, 20, "GravelPatch")
	end)
	scatter("CrusherQuarry", 18, 2112, function(at, rng)
		rockPile(folder, at, rng, rgb(132, 126, 116), Enum.Material.Slate, 4.5)
	end)

	-- Old Smokey: ash, cinders, scorched ground.
	local ash = { rgb(38, 36, 36), rgb(66, 62, 60), rgb(84, 80, 78), rgb(46, 40, 38) }
	scatter("OldSmokey", 56, 2121, function(at, rng)
		patch(folder, at, rng, ash, Enum.Material.Slate, 8, 26, "AshPatch")
	end)
	scatter("OldSmokey", 26, 2122, function(at, rng)
		rockPile(folder, at, rng, rgb(54, 48, 46), Enum.Material.Basalt, 4)
	end)

	-- Dustbowl: dune colour bands, dry brush, sandstone.
	local sand = { rgb(210, 182, 124), rgb(184, 154, 100), rgb(222, 196, 140), rgb(170, 138, 92) }
	scatter("Dustbowl", 70, 2131, function(at, rng)
		patch(folder, at, rng, sand, Enum.Material.Sand, 12, 40, "DunePatch")
	end)
	scatter("Dustbowl", 40, 2132, function(at, rng)
		bush(folder, at, rng)
	end)
	scatter("Dustbowl", 16, 2133, function(at, rng)
		rockPile(folder, at, rng, rgb(176, 138, 98), Enum.Material.Sandstone, 5)
	end)

	-- Bogwater: dark mud, standing water, reeds, rotting logs.
	local mud = { rgb(56, 58, 40), rgb(78, 70, 48), rgb(46, 52, 38), rgb(90, 84, 58) }
	scatter("Bogwater", 56, 2141, function(at, rng)
		patch(folder, at, rng, mud, Enum.Material.Mud, 8, 26, "MudPatch")
	end)
	scatter("Bogwater", 22, 2142, function(at, rng)
		pool(folder, "BogPool", at, rng, rgb(70, 88, 78), Enum.Material.Glass, 0.3, 5, 12)
	end)
	scatter("Bogwater", 36, 2143, function(at, rng)
		tuft(folder, at, rng, rgb(104, 124, 66), 4.2)
	end)
	scatter("Bogwater", 10, 2144, function(at, rng)
		fallenLog(folder, at, rng)
	end)

	-- Whiteout Valley: blue-white snow patches, ice sheets, drifts, dark rocks poking through.
	local snow = { rgb(226, 234, 242), rgb(246, 248, 250), rgb(206, 220, 236), rgb(236, 240, 244) }
	scatter("WhiteoutValley", 70, 2151, function(at, rng)
		patch(folder, at, rng, snow, Enum.Material.Snow, 12, 40, "SnowPatch")
	end)
	scatter("WhiteoutValley", 24, 2152, function(at, rng)
		pool(folder, "IceSheet", at, rng, rgb(170, 204, 226), Enum.Material.Ice, 0.15, 8, 20)
	end)
	scatter("WhiteoutValley", 34, 2153, function(at, rng)
		drift(folder, at, rng)
	end)
	scatter("WhiteoutValley", 14, 2154, function(at, rng)
		rockPile(folder, at, rng, rgb(74, 76, 84), Enum.Material.Slate, 5)
	end)

	-- Ironworks concrete: slab patches, hazard paint, drains, and yard clutter kept clear of the buildings.
	local buildings = props.Parent and props.Parent:FindFirstChild("Buildings")
	local slab = { rgb(110, 112, 116), rgb(96, 98, 102), rgb(104, 106, 108), rgb(90, 92, 96) }
	scatter("Ironworks", 120, 2171, function(at, rng)
		-- Poured concrete slabs: square-edged, axis-aligned, only a shade off the ground colour.
		Kit.decor(
			folder,
			"Slab",
			Vector3.new(rng:NextNumber(10, 34), 0.03, rng:NextNumber(10, 34)),
			CFrame.new(at.X, OVERLAY_TOP + 0.03 + rng:NextNumber(0, 0.012), at.Z),
			pick(rng, slab),
			Enum.Material.Concrete
		)
	end)
	scatter("Ironworks", 22, 2172, function(at, rng)
		if clearOfBuildings(buildings, at, 8) then
			hazardStripes(folder, at, rng)
		end
	end)
	scatter("Ironworks", 30, 2173, function(at, rng)
		if clearOfBuildings(buildings, at, 5) then
			drain(folder, at, rng)
		end
	end)
	scatter("Ironworks", 40, 2174, function(at, rng)
		if clearOfBuildings(buildings, at, 8) then
			barrels(folder, at, rng)
		end
	end)
	scatter("Ironworks", 34, 2175, function(at, rng)
		if clearOfBuildings(buildings, at, 8) then
			palletStack(folder, at, rng)
		end
	end)
	scatter("Ironworks", 26, 2176, function(at, rng)
		if clearOfBuildings(buildings, at, 8) then
			cones(folder, at, rng)
		end
	end)
	scatter("Ironworks", 20, 2177, function(at, rng)
		if clearOfBuildings(buildings, at, 6) then
			tireStack(folder, at, rng)
		end
	end)
	-- Open country between the regions: big soft patches and the odd boulder clump.
	local wild = { rgb(118, 134, 84), rgb(138, 148, 92), rgb(108, 124, 78), rgb(142, 126, 88) }
	local map = Regions.MAP
	Kit.scatter(
		120,
		2161,
		map.minX + 40,
		map.maxX - 40,
		map.minZ + 40,
		map.maxZ - 40,
		16,
		avoid,
		function(at, rng)
			if Regions.at(at.X, at.Z) == nil then
				patch(folder, at, rng, wild, Enum.Material.Grass, 14, 44, "FieldPatch")
			end
		end
	)
	Kit.scatter(
		60,
		2162,
		map.minX + 40,
		map.maxX - 40,
		map.minZ + 40,
		map.maxZ - 40,
		16,
		avoid,
		function(at, rng)
			if Regions.at(at.X, at.Z) == nil then
				rockPile(folder, at, rng, rgb(124, 120, 110), Enum.Material.Slate, 6)
			end
		end
	)

	folder.Parent = props
end

return RegionVariety
