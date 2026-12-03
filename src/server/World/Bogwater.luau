--!strict
-- Bogwater (map lane, Session E): a swamp you only cross on planks. BogRoad runs up the west side of the Ironworks
-- and across the bog to a boardwalk grid (BogEast, BogNorth, BogPier). Off the boards the ground is mud (the region
-- overlay carries Surface = "Mud" for the build lane's grip and towing hook). Dark ponds with lily pads, dead
-- cypresses, stumps, a shack on stilts and fireflies that drift at night-ish pace. Boardwalk posts line the planks.
-- Docs: MAP_FUN_PLAN.md ("Bogwater boardwalk").

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Kit = require(script.Parent.Kit)
local LiveWorld = require(script.Parent.LiveWorld)
local Props = require(script.Parent.Props)
local Roads = require(ReplicatedStorage.Shared.Config.Roads)

local Bogwater = {}

local DARK = Color3.fromRGB(44, 46, 52)
local WOOD = Color3.fromRGB(110, 80, 52)
local WHITE = Color3.fromRGB(236, 234, 226)

local MIN_X, MAX_X, MIN_Z, MAX_Z = 770, 1430, 2170, 2830

local function pond(props: Folder, at: Vector3, random: Random)
	local diameter = random:NextNumber(30, 64)
	local water = Props.cylinder(
		props,
		"Pond",
		0.1,
		diameter,
		at + Vector3.new(0, 0.1, 0),
		Color3.fromRGB(52, 86, 82),
		{
			collide = false,
			query = false,
			shadow = false,
			material = Enum.Material.Glass,
		}
	)
	water.Transparency = 0.2
	for _ = 1, 7 do
		local angle = random:NextNumber(0, math.pi * 2)
		local r = random:NextNumber(0, diameter * 0.42)
		Props.cylinder(
			props,
			"LilyPad",
			0.12,
			random:NextNumber(2, 3.4),
			at + Vector3.new(math.cos(angle) * r, 0.2, math.sin(angle) * r),
			Color3.fromRGB(70, 130, 62),
			{
				collide = false,
				query = false,
				shadow = false,
			}
		)
	end
end

local function cypress(props: Folder, at: Vector3, random: Random)
	local height = random:NextNumber(16, 26)
	Props.cylinder(
		props,
		"CypressRoots",
		3,
		6,
		at,
		Color3.fromRGB(70, 56, 44),
		{ collide = true, query = false, shadow = false, material = Enum.Material.Wood }
	)
	Props.cylinder(
		props,
		"CypressTrunk",
		height,
		2.4,
		at,
		Color3.fromRGB(86, 66, 50),
		{ collide = true, query = false, shadow = false, material = Enum.Material.Wood }
	)
	for blob = 1, 2 do
		local size = random:NextNumber(10, 15)
		local canopy = Kit.decor(
			props,
			"Canopy",
			Vector3.new(size, size * 0.6, size),
			at
				+ Vector3.new(
					random:NextNumber(-3, 3),
					height + blob * 2 - 2,
					random:NextNumber(-3, 3)
				),
			Color3.fromRGB(52, 84, 54),
			Enum.Material.Grass
		)
		canopy.Shape = Enum.PartType.Ball
	end
end

local function stump(props: Folder, at: Vector3, random: Random)
	Props.cylinder(
		props,
		"Stump",
		random:NextNumber(1.5, 3.5),
		random:NextNumber(2, 3.4),
		at,
		Color3.fromRGB(80, 62, 48),
		{ collide = true, query = false, shadow = false, material = Enum.Material.Wood }
	)
end

local function buildScatter(props: Folder)
	Kit.scatter(7, 51, MIN_X, MAX_X, MIN_Z, MAX_Z, 34, nil, function(at, random)
		pond(props, at, random)
	end)
	Kit.scatter(34, 52, MIN_X, MAX_X, MIN_Z, MAX_Z, 18, nil, function(at, random)
		cypress(props, at, random)
	end)
	Kit.scatter(30, 53, MIN_X, MAX_X, MIN_Z, MAX_Z, 12, nil, function(at, random)
		stump(props, at, random)
	end)
end

local function buildShack(map: Instance)
	local c = Vector3.new(1290, 0, 2620)
	if not Kit.free("bog shack", c, 30) then
		return
	end
	local shack = Kit.building(map, "Building_BogShack", "BogShack", "BogShack")
	for _, dx in { -8, 8 } do
		for _, dz in { -6, 6 } do
			Kit.solid(
				shack,
				"Stilt",
				Vector3.new(1.2, 9, 1.2),
				c + Vector3.new(dx, 4.5, dz),
				Color3.fromRGB(80, 62, 48),
				Enum.Material.Wood
			)
		end
	end
	Kit.solid(
		shack,
		"Platform",
		Vector3.new(20, 1, 16),
		c + Vector3.new(0, 9.5, 0),
		WOOD,
		Enum.Material.WoodPlanks
	)
	Kit.solid(
		shack,
		"Hut",
		Vector3.new(14, 8, 10),
		c + Vector3.new(0, 14, 0),
		Color3.fromRGB(120, 96, 70),
		Enum.Material.WoodPlanks
	)
	Kit.solid(
		shack,
		"HutRoof",
		Vector3.new(16, 0.8, 12),
		c + Vector3.new(0, 18.4, 0),
		Color3.fromRGB(70, 60, 54),
		Enum.Material.Metal
	)
	Props.sign(
		shack,
		"ShackSign",
		"SWAMP RAT'S\nBAIT & TACKLE",
		Vector3.new(12, 3.2, 0.3),
		c + Vector3.new(0, 15, -5.2),
		Vector3.new(0, 0, -1),
		Color3.fromRGB(70, 90, 60),
		WHITE
	)
	-- A ramp of planks from the ground up to the platform.
	for i = 1, 8 do
		Kit.solid(
			shack,
			"Step",
			Vector3.new(4, i * 1.2, 2),
			c + Vector3.new(-13 - (8 - i) * 2 - 1, i * 0.6, 0),
			WOOD,
			Enum.Material.WoodPlanks
		)
	end
	Props.lamp(shack, c + Vector3.new(0, 11, -9))
end

local function buildSigns(props: Folder)
	Props.sign(
		props,
		"BogSign",
		"BOGWATER\nSTAY ON THE BOARDS",
		Vector3.new(18, 4, 0.3),
		Vector3.new(1040, 5, 2486),
		Vector3.new(-1, 0, 0),
		Color3.fromRGB(70, 90, 60),
		WHITE
	)
	Kit.decor(
		props,
		"BogSignPost",
		Vector3.new(0.8, 5, 0.8),
		Vector3.new(1040, 2.5, 2486),
		DARK,
		Enum.Material.Wood
	)
end

-- Posts on both edges of the boardwalk grid, every ~30 studs.
local function buildPosts(props: Folder)
	for _, id in { "BogEast", "BogNorth", "BogPier" } do
		local road = Roads.get(id)
		if road then
			for _, seg in Roads.segments() do
				if seg.roadId == id then
					local delta = seg.b - seg.a
					local length = delta.Magnitude
					local direction = delta.Unit
					local side = Vector3.new(-direction.Z, 0, direction.X)
					local steps = math.max(1, math.floor(length / 30))
					for i = 0, steps do
						local at = seg.a + direction * (length * i / steps)
						for _, s in { -1, 1 } do
							local post = at + side * s * (seg.width / 2 + 0.5)
							Kit.decor(
								props,
								"BoardPost",
								Vector3.new(0.6, 2.6, 0.6),
								Vector3.new(post.X, 1.3, post.Z),
								WOOD,
								Enum.Material.Wood
							)
						end
					end
				end
			end
		end
	end
end

local function buildFireflies(props: Folder)
	for i = 1, 16 do
		local fly = Kit.decor(
			props,
			"Firefly",
			Vector3.new(0.6, 0.6, 0.6),
			Vector3.new(1100, 4, 2500),
			Color3.fromRGB(230, 255, 110),
			Enum.Material.Neon
		)
		fly.Shape = Enum.PartType.Ball
		local home =
			Vector3.new(MIN_X + (i * 137) % (MAX_X - MIN_X), 4, MIN_Z + (i * 211) % (MAX_Z - MIN_Z))
		LiveWorld.addMover({
			position = home,
			radius = 400,
			update = function(t: number)
				fly.Position = home
					+ Vector3.new(
						math.sin(t * 0.7 + i) * 9,
						2 + math.sin(t * 1.3 + i * 2) * 2,
						math.cos(t * 0.5 + i) * 9
					)
			end,
		})
	end
end

function Bogwater.build(map: Instance)
	local props = Kit.folder(map, "Bogwater")
	buildScatter(props)
	buildShack(map)
	buildSigns(props)
	buildPosts(props)
	buildFireflies(props)
end

return Bogwater
