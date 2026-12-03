--!strict
-- RegionExtras (map lane, Session E): more to look at and climb in the two outer regions.
-- Pine Ridge: fire lookout tower, Ridge Sawmill with a smoking chimney and log piles, a small herd of deer.
-- Ironworks: a tower crane whose jib slowly swings, and a row of smokestacks that puff.
-- Sites are checked against the road corridors and skipped (with a warning) if a road runs through them.

local CollectionService = game:GetService("CollectionService")

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Props = require(script.Parent.Props)
local Roads = require(ReplicatedStorage.Shared.Config.Roads)
local LiveWorld = require(script.Parent.LiveWorld)

local RegionExtras = {}

local DARK = Color3.fromRGB(44, 46, 52)
local WOOD = Color3.fromRGB(110, 78, 52)
local PINE = Color3.fromRGB(86, 60, 40)
local WHITE = Color3.fromRGB(236, 234, 226)
local RED = Color3.fromRGB(176, 52, 44)
local YELLOW = Color3.fromRGB(226, 178, 40)

local function free(label: string, at: Vector3, margin: number): boolean
	if Roads.inCorridor(at, margin) then
		warn("[RegionExtras] skipped " .. label .. ": road in the way")
		return false
	end
	return true
end

local function solid(
	model: Model,
	name: string,
	size: Vector3,
	position: Vector3,
	color: Color3,
	material: Enum.Material?
): Part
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
): Part
	return Props.part(
		parent,
		name,
		size,
		CFrame.new(position),
		color,
		{ collide = false, query = false, shadow = false, material = material }
	)
end

local function newBuilding(map: Instance, name: string, place: string, tag: string): Model
	local model = Instance.new("Model")
	model.Name = name
	model.ModelStreamingMode = Enum.ModelStreamingMode.Atomic
	model:SetAttribute("Place", place)
	CollectionService:AddTag(model, tag)
	model.Parent = map:FindFirstChild("Buildings")
	return model
end

local function smoke(part: Part, rate: number)
	local attachment = Instance.new("Attachment")
	attachment.Position = Vector3.new(0, part.Size.Y / 2, 0)
	attachment.Parent = part
	local emitter = Instance.new("ParticleEmitter")
	emitter.Rate = rate
	emitter.Lifetime = NumberRange.new(5, 8)
	emitter.Speed = NumberRange.new(4, 7)
	emitter.SpreadAngle = Vector2.new(12, 12)
	emitter.Acceleration = Vector3.new(3, 1, 0)
	emitter.Color = ColorSequence.new(Color3.fromRGB(120, 120, 124))
	emitter.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.5),
		NumberSequenceKeypoint.new(1, 1),
	})
	emitter.Size = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 3),
		NumberSequenceKeypoint.new(1, 12),
	})
	emitter.LightEmission = 0
	emitter.Parent = attachment
end

-- Pine Ridge --------------------------------------------------------------------------------------------------------

local function buildLookout(map: Instance)
	local c = Vector3.new(-1180, 0, 1640)
	if not free("fire lookout", c, 30) then
		return
	end
	local model = newBuilding(map, "Building_FireLookout", "FireLookout", "FireLookout")
	local h = 46
	for _, dx in { -5, 5 } do
		for _, dz in { -5, 5 } do
			solid(
				model,
				"Leg",
				Vector3.new(1.4, h, 1.4),
				c + Vector3.new(dx, h / 2, dz),
				PINE,
				Enum.Material.Wood
			)
		end
	end
	for _, y in { 12, 24, 36 } do
		for _, dx in { -5, 5 } do
			solid(
				model,
				"BraceX",
				Vector3.new(0.7, 0.7, 10.4),
				c + Vector3.new(dx, y, 0),
				PINE,
				Enum.Material.Wood
			)
		end
		for _, dz in { -5, 5 } do
			solid(
				model,
				"BraceZ",
				Vector3.new(10.4, 0.7, 0.7),
				c + Vector3.new(0, y, dz),
				PINE,
				Enum.Material.Wood
			)
		end
	end
	-- A real staircase up the west side: 22 solid blocks, each 2 studs higher than the last (a jump is about 7).
	for i = 1, 22 do
		solid(
			model,
			"Stair",
			Vector3.new(5, 2 * i, 2.5),
			c + Vector3.new(-9.5, i, -9.5 - 2.5 * (22 - i) - 1.25),
			WOOD,
			Enum.Material.WoodPlanks
		)
	end
	solid(
		model,
		"Deck",
		Vector3.new(14, 1, 14),
		c + Vector3.new(0, h + 0.5, 0),
		WOOD,
		Enum.Material.WoodPlanks
	)
	solid(
		model,
		"Cabin",
		Vector3.new(9, 6, 9),
		c + Vector3.new(0, h + 4, 0),
		Color3.fromRGB(150, 70, 52),
		Enum.Material.Wood
	)
	solid(
		model,
		"CabinRoof",
		Vector3.new(11.5, 0.8, 11.5),
		c + Vector3.new(0, h + 7.4, 0),
		DARK,
		Enum.Material.Metal
	)
	for _, dx in { -6.6, 6.6 } do
		solid(
			model,
			"Rail",
			Vector3.new(0.4, 3, 14),
			c + Vector3.new(dx, h + 2.5, 0),
			WOOD,
			Enum.Material.Wood
		)
	end
	for _, dz in { -6.6, 6.6 } do
		solid(
			model,
			"Rail",
			Vector3.new(14, 3, 0.4),
			c + Vector3.new(0, h + 2.5, dz),
			WOOD,
			Enum.Material.Wood
		)
	end
	Props.sign(
		model,
		"LookoutSign",
		"FIRE LOOKOUT",
		Vector3.new(10, 2.4, 0.3),
		c + Vector3.new(0, h + 5, -4.7),
		Vector3.new(0, 0, -1),
		RED,
		WHITE
	)
	Props.lamp(model, c + Vector3.new(0, h + 9, 0))
end

local function buildSawmill(map: Instance)
	local c = Vector3.new(-640, 0, 1110)
	if not free("sawmill", c, 40) then
		return
	end
	local model = newBuilding(map, "Building_RidgeSawmill", "RidgeSawmill", "Sawmill")
	solid(
		model,
		"Floor",
		Vector3.new(44, 0.8, 26),
		c + Vector3.new(0, 0.4, 0),
		Color3.fromRGB(120, 112, 100),
		Enum.Material.Concrete
	)
	solid(
		model,
		"BackWall",
		Vector3.new(44, 14, 1),
		c + Vector3.new(0, 7.8, 12.5),
		Color3.fromRGB(130, 90, 60),
		Enum.Material.WoodPlanks
	)
	for _, dx in { -21.5, 21.5 } do
		solid(
			model,
			"SideWall",
			Vector3.new(1, 14, 26),
			c + Vector3.new(dx, 7.8, 0),
			Color3.fromRGB(130, 90, 60),
			Enum.Material.WoodPlanks
		)
	end
	solid(
		model,
		"Roof",
		Vector3.new(46, 0.8, 28),
		c + Vector3.new(0, 15, 0),
		Color3.fromRGB(70, 60, 54),
		Enum.Material.Metal
	)
	solid(
		model,
		"SawBench",
		Vector3.new(26, 3, 3),
		c + Vector3.new(0, 2.3, 4),
		Color3.fromRGB(150, 154, 160),
		Enum.Material.Metal
	)
	solid(
		model,
		"SawBlade",
		Vector3.new(0.3, 7, 7),
		c + Vector3.new(0, 5.8, 4),
		Color3.fromRGB(190, 192, 196),
		Enum.Material.Metal
	).Shape =
		Enum.PartType.Cylinder
	local chimney = Props.cylinder(
		model,
		"Chimney",
		24,
		4,
		c + Vector3.new(16, 0, 8),
		Color3.fromRGB(120, 70, 52),
		{ collide = true, query = true, material = Enum.Material.Brick }
	)
	smoke(chimney, 6)
	Props.sign(
		model,
		"SawmillSign",
		"RIDGE SAWMILL",
		Vector3.new(20, 3, 0.3),
		c + Vector3.new(0, 13, -13.2),
		Vector3.new(0, 0, -1),
		Color3.fromRGB(60, 80, 50),
		WHITE
	)
	-- Log piles out front (stacked cylinders lying on their sides).
	for pile = 0, 2 do
		local base = c + Vector3.new(-34 + pile * 14, 0, -4)
		for row = 0, 2 do
			for i = 0, 3 - row do
				local log = solid(
					model,
					"Log",
					Vector3.new(14, 2.4, 2.4),
					base + Vector3.new(0, 1.3 + row * 2.1, (i - (3 - row) / 2) * 2.5),
					WOOD,
					Enum.Material.Wood
				)
				log.Shape = Enum.PartType.Cylinder
				log.CFrame = CFrame.new(log.Position) * CFrame.Angles(0, math.rad(90), 0)
			end
		end
	end
	Props.lamp(model, c + Vector3.new(-23, 4, -8))
	Props.lamp(model, c + Vector3.new(23, 4, -8))
end

local function buildDeer(map: Instance)
	local props = map:FindFirstChild("Props") :: Instance
	local home = Vector3.new(-980, 0, 1240)
	for i = 1, 6 do
		local anchor = home + Vector3.new(math.cos(i * 1.7) * 45, 0, math.sin(i * 1.7) * 45)
		if free("deer " .. i, anchor, 12) then
			local deer = Instance.new("Model")
			deer.Name = "Deer" .. i
			deer.Parent = props
			local brown = Color3.fromRGB(140, 98, 64)
			decor(
				deer,
				"Body",
				Vector3.new(4.4, 2.2, 2),
				anchor + Vector3.new(0, 3.2, 0),
				brown,
				Enum.Material.Fabric
			)
			decor(
				deer,
				"Neck",
				Vector3.new(1, 2.6, 1),
				anchor + Vector3.new(2.2, 4.6, 0),
				brown,
				Enum.Material.Fabric
			)
			decor(
				deer,
				"Head",
				Vector3.new(1.8, 1.2, 1.1),
				anchor + Vector3.new(3, 5.7, 0),
				brown,
				Enum.Material.Fabric
			)
			decor(
				deer,
				"Tail",
				Vector3.new(0.8, 0.8, 0.8),
				anchor + Vector3.new(-2.4, 3.8, 0),
				WHITE,
				Enum.Material.Fabric
			)
			for _, leg in { { 1.5, 0.7 }, { 1.5, -0.7 }, { -1.5, 0.7 }, { -1.5, -0.7 } } do
				decor(
					deer,
					"Leg",
					Vector3.new(0.5, 2.2, 0.5),
					anchor + Vector3.new(leg[1], 1.1, leg[2]),
					Color3.fromRGB(100, 70, 46),
					nil
				)
			end
			deer.WorldPivot = CFrame.new(anchor + Vector3.new(0, 3, 0))
			local phase = i * 1.3
			LiveWorld.addMover({
				position = anchor,
				radius = 500,
				update = function(t: number)
					local x = math.cos(t * 0.08 + phase) * 18
					local z = math.sin(t * 0.08 + phase) * 18
					local heading =
						math.atan2(-math.cos(t * 0.08 + phase), -math.sin(t * 0.08 + phase))
					local bob = math.abs(math.sin(t * 2 + phase)) * 0.3
					deer:PivotTo(
						CFrame.new(anchor + Vector3.new(x, 3 + bob, z))
							* CFrame.Angles(0, heading, 0)
					)
				end,
			})
		end
	end
end

-- Ironworks ---------------------------------------------------------------------------------------------------------

local function buildCrane(map: Instance)
	local c = Vector3.new(1330, 0, 1560)
	if not free("crane", c, 40) then
		return
	end
	local model = newBuilding(map, "Building_IronCrane", "IronCrane", "Crane")
	local h = 70
	solid(
		model,
		"Base",
		Vector3.new(14, 2, 14),
		c + Vector3.new(0, 1, 0),
		Color3.fromRGB(110, 112, 118),
		Enum.Material.Concrete
	)
	for _, dx in { -2.2, 2.2 } do
		for _, dz in { -2.2, 2.2 } do
			solid(
				model,
				"Mast",
				Vector3.new(0.9, h, 0.9),
				c + Vector3.new(dx, h / 2 + 2, dz),
				YELLOW,
				Enum.Material.Metal
			)
		end
	end
	for y = 10, h, 10 do
		solid(
			model,
			"Strut",
			Vector3.new(5, 0.5, 0.5),
			c + Vector3.new(0, y, -2.2),
			YELLOW,
			Enum.Material.Metal
		)
		solid(
			model,
			"Strut",
			Vector3.new(5, 0.5, 0.5),
			c + Vector3.new(0, y, 2.2),
			YELLOW,
			Enum.Material.Metal
		)
	end
	solid(
		model,
		"Cab",
		Vector3.new(4, 4, 5),
		c + Vector3.new(0, h + 4, 0),
		YELLOW,
		Enum.Material.Metal
	)
	Props.sign(
		model,
		"CraneSign",
		"IRONWORKS",
		Vector3.new(12, 3, 0.3),
		c + Vector3.new(0, 14, -2.8),
		Vector3.new(0, 0, -1),
		DARK,
		YELLOW
	)
	-- Jib and hook swing (non-colliding, so a spinning arm never flings a truck).
	local jib = Instance.new("Model")
	jib.Name = "CraneJib"
	jib.Parent = map:FindFirstChild("Props")
	local top = c + Vector3.new(0, h + 7, 0)
	decor(
		jib,
		"Jib",
		Vector3.new(60, 1.6, 1.6),
		top + Vector3.new(14, 0, 0),
		YELLOW,
		Enum.Material.Metal
	)
	decor(
		jib,
		"Counter",
		Vector3.new(14, 3, 3),
		top + Vector3.new(-14, 0, 0),
		Color3.fromRGB(90, 92, 98),
		Enum.Material.Concrete
	)
	decor(jib, "Cable", Vector3.new(0.2, 28, 0.2), top + Vector3.new(34, -14, 0), DARK, nil)
	decor(
		jib,
		"Hook",
		Vector3.new(2, 2.4, 2),
		top + Vector3.new(34, -29, 0),
		RED,
		Enum.Material.Metal
	)
	jib.WorldPivot = CFrame.new(top)
	LiveWorld.addMover({
		position = c,
		radius = 700,
		update = function(t: number)
			jib:PivotTo(CFrame.new(top) * CFrame.Angles(0, t * 0.12, 0))
		end,
	})
	Props.lamp(model, c + Vector3.new(0, h + 9, 0))
end

local function buildStacks(map: Instance)
	local origin = Vector3.new(1480, 0, 1500)
	if not free("smokestacks", origin, 40) then
		return
	end
	local model = newBuilding(map, "Building_Smokestacks", "Smokestacks", "Smokestacks")
	solid(
		model,
		"Plinth",
		Vector3.new(44, 3, 14),
		origin + Vector3.new(0, 1.5, 0),
		Color3.fromRGB(110, 112, 118),
		Enum.Material.Concrete
	)
	for i = -1, 1 do
		local stack = Props.cylinder(
			model,
			"Stack",
			52 - math.abs(i) * 8,
			7,
			origin + Vector3.new(i * 14, 3, 0),
			Color3.fromRGB(150, 72, 54),
			{ collide = true, query = true, material = Enum.Material.Brick }
		)
		Props.cylinder(
			model,
			"StackBand",
			2,
			7.4,
			origin + Vector3.new(i * 14, 3 + 44 - math.abs(i) * 8, 0),
			WHITE,
			{ collide = false, query = false, shadow = false }
		)
		smoke(stack, 10)
	end
end

function RegionExtras.build(map: Instance)
	for _, step in { buildLookout, buildSawmill, buildDeer, buildCrane, buildStacks } do
		local ok, err = pcall(step, map)
		if not ok then
			warn("[RegionExtras] step failed: " .. tostring(err))
		end
	end
end

return RegionExtras
