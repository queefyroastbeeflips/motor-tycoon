--!strict
-- LakeRust (map lane, Session C): a shallow rust-brown lake west of the centre of the map at (-260, 780), with Captain
-- Reed's pier, shack and moored boat, a small island with a truck nobody claims, and the sunken boat and bell for
-- Reed's quest (docs/MAP_STORY.md). The map is flat, so the water is a translucent slab you can drive through
-- ("wading"); a real deep lake and a working ferry need the height system and the build lane (QUESTIONS.md Q8).
-- LakeRoad (dirt) comes in from LoggersTrail. Solid parts: one Atomic Model Building_LakeRust under Map.Buildings.
-- The bell is tagged "ReedBell" and the wreck "ReedWreck" so the quest code can find them.

local CollectionService = game:GetService("CollectionService")

local LakeDetail = require(script.Parent.LakeDetail)
local Props = require(script.Parent.Props)

local LakeRust = {}

LakeRust.CENTER = Vector3.new(-260, 0, 780)
LakeRust.RADIUS = 90

local WATER = Color3.fromRGB(112, 96, 70)
local WOOD = Color3.fromRGB(110, 78, 52)
local DARK_WOOD = Color3.fromRGB(78, 58, 42)
local DARK = Color3.fromRGB(44, 46, 52)
local WHITE = Color3.fromRGB(226, 224, 214)
local TEAL = Color3.fromRGB(60, 110, 120)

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

function LakeRust.build(map: Instance)
	local buildings = map:FindFirstChild("Buildings") :: Instance
	local props = map:FindFirstChild("Props") :: Instance
	local c = LakeRust.CENTER

	local model = Instance.new("Model")
	model.Name = "Building_LakeRust"
	model.ModelStreamingMode = Enum.ModelStreamingMode.Atomic
	model:SetAttribute("Place", "LakeRust")
	CollectionService:AddTag(model, "LakeRust")
	model.Parent = buildings

	-- The lake: a muddy shore ring under a translucent slab 1.2 studs deep that nothing collides with.
	Props.cylinder(
		props,
		"LakeShore",
		0.1,
		LakeRust.RADIUS * 2 + 14,
		Vector3.new(c.X, 0, c.Z),
		Color3.fromRGB(98, 82, 60),
		{ collide = false, query = false, shadow = false, material = Enum.Material.Mud }
	)
	Props.cylinder(
		props,
		"LakeBed",
		0.1,
		LakeRust.RADIUS * 2,
		Vector3.new(c.X, 0.1, c.Z),
		Color3.fromRGB(70, 58, 44),
		{ collide = false, query = false, shadow = false, material = Enum.Material.Mud }
	)
	Props.cylinder(
		props,
		"LakeWater",
		1.1,
		LakeRust.RADIUS * 2 - 4,
		Vector3.new(c.X, 0.2, c.Z),
		WATER,
		{
			collide = false,
			query = false,
			shadow = false,
			material = Enum.Material.Glass,
			transparency = 0.45,
		}
	)

	-- Pier: a deck, posts, rails and a lantern on a pole at the end, running east from the shore along z 780.
	local pierX0, pierX1 = -355, -295
	local pierMid = (pierX0 + pierX1) / 2
	solid(
		model,
		"PierDeck",
		Vector3.new(pierX1 - pierX0, 0.6, 7),
		Vector3.new(pierMid, 0.3, c.Z),
		WOOD,
		Enum.Material.WoodPlanks
	)
	for i = 0, 7 do
		local x = pierX0 + 4 + i * 8
		for _, dz in { -3.2, 3.2 } do
			decor(
				model,
				"PierPost",
				Vector3.new(0.7, 3.4, 0.7),
				Vector3.new(x, 1.7, c.Z + dz),
				DARK_WOOD,
				Enum.Material.Wood
			)
		end
	end
	for _, dz in { -3.4, 3.4 } do
		decor(
			model,
			"PierRail",
			Vector3.new(pierX1 - pierX0 - 4, 0.3, 0.3),
			Vector3.new(pierMid + 2, 2.8, c.Z + dz),
			DARK_WOOD,
			Enum.Material.Wood
		)
	end
	solid(
		model,
		"LanternPole",
		Vector3.new(0.5, 8, 0.5),
		Vector3.new(pierX1 - 1, 4, c.Z + 3),
		DARK_WOOD,
		Enum.Material.Wood
	)
	decor(
		model,
		"LanternGlow",
		Vector3.new(1.6, 1.6, 1.6),
		Vector3.new(pierX1 - 1, 8.6, c.Z + 3),
		Color3.fromRGB(255, 200, 110),
		Enum.Material.Neon
	)

	-- Reed's Ferry shack on the shore, just off the road end.
	local sx, sz = -372, 806
	solid(
		model,
		"ShackBody",
		Vector3.new(12, 7, 9),
		Vector3.new(sx, 3.5, sz),
		Color3.fromRGB(120, 100, 76),
		Enum.Material.WoodPlanks
	)
	solid(
		model,
		"ShackRoof",
		Vector3.new(13.6, 0.8, 10.4),
		Vector3.new(sx, 7.4, sz),
		DARK,
		Enum.Material.Metal
	)
	decor(
		model,
		"ShackDoor",
		Vector3.new(0.3, 5, 2.6),
		Vector3.new(sx + 6.05, 2.5, sz - 2),
		DARK_WOOD,
		Enum.Material.Wood
	)
	decor(
		model,
		"ShackWindow",
		Vector3.new(0.3, 2.4, 3),
		Vector3.new(sx + 6.05, 4.4, sz + 2.4),
		Color3.fromRGB(150, 190, 214),
		Enum.Material.Glass
	)
	Props.sign(
		model,
		"ShackSign",
		"REED'S FERRY\nFREE RIDE, PAID STORIES",
		Vector3.new(11, 3, 0.3),
		Vector3.new(sx, 9.4, sz - 4.8),
		Vector3.new(0, 0, -1),
		TEAL,
		WHITE
	)

	-- A moored boat south of the pier: hull, cabin, mast and a little flag (no bell, it is at the bottom).
	local boatX, boatZ = -325, 766
	solid(
		model,
		"BoatHull",
		Vector3.new(15, 2.2, 5),
		Vector3.new(boatX, 1, boatZ),
		Color3.fromRGB(150, 60, 50),
		Enum.Material.Wood
	)
	solid(
		model,
		"BoatCabin",
		Vector3.new(5, 3, 4),
		Vector3.new(boatX + 2, 3.7, boatZ),
		WHITE,
		Enum.Material.Wood
	)
	solid(
		model,
		"BoatMast",
		Vector3.new(0.4, 9, 0.4),
		Vector3.new(boatX - 3, 6, boatZ),
		DARK_WOOD,
		Enum.Material.Wood
	)
	decor(
		model,
		"BoatFlag",
		Vector3.new(0.1, 1.4, 2.4),
		Vector3.new(boatX - 3, 9.8, boatZ + 1.4),
		Color3.fromRGB(190, 60, 54)
	)

	-- The island: a grass mound with a rusted truck and a dead tree.
	Props.cylinder(
		model,
		"IslandMound",
		1.8,
		28,
		Vector3.new(c.X, 0, c.Z),
		Color3.fromRGB(88, 110, 70),
		{ collide = true, query = true, material = Enum.Material.Grass }
	)
	solid(
		model,
		"LostTruckBody",
		Vector3.new(6, 3, 12),
		Vector3.new(c.X + 2, 3.3, c.Z - 2),
		Color3.fromRGB(120, 70, 50),
		Enum.Material.Metal
	)
	solid(
		model,
		"LostTruckCab",
		Vector3.new(5.6, 2.6, 4.4),
		Vector3.new(c.X + 2, 5.9, c.Z - 5),
		Color3.fromRGB(120, 70, 50),
		Enum.Material.Metal
	)
	solid(
		model,
		"TreeTrunk",
		Vector3.new(1.4, 9, 1.4),
		Vector3.new(c.X - 7, 6.3, c.Z + 4),
		Color3.fromRGB(70, 56, 44),
		Enum.Material.Wood
	)
	for _, branch in { { -1.6, 11.2 }, { 1.6, 12.6 } } do
		decor(
			model,
			"TreeBranch",
			Vector3.new(3.4, 0.5, 0.5),
			Vector3.new(c.X - 7 + branch[1], branch[2], c.Z + 4),
			Color3.fromRGB(70, 56, 44),
			Enum.Material.Wood
		)
	end

	-- Sunken boat and bell for Reed's quest, on the lake bed under the water slab.
	local wreck = Instance.new("Model")
	wreck.Name = "ReedWreck"
	CollectionService:AddTag(wreck, "ReedWreck")
	wreck.Parent = props
	decor(
		wreck,
		"SunkHull",
		Vector3.new(14, 0.8, 5),
		Vector3.new(c.X + 30, 0.7, c.Z + 30),
		Color3.fromRGB(100, 50, 44),
		Enum.Material.Wood
	)
	decor(
		wreck,
		"SunkMast",
		Vector3.new(0.4, 0.4, 7),
		Vector3.new(c.X + 33, 0.9, c.Z + 30),
		DARK_WOOD,
		Enum.Material.Wood
	)
	local bell = Props.cylinder(
		wreck,
		"ReedBell",
		1.1,
		1.6,
		Vector3.new(c.X + 37, 0.1, c.Z + 33),
		Color3.fromRGB(214, 170, 60),
		{ collide = false, query = false, shadow = false, material = Enum.Material.Metal }
	)
	if bell then
		CollectionService:AddTag(bell, "ReedBell")
		-- Same pickup convention as the other quest objects: tag QuestObject, Target = the quest step target, and a
		-- disabled prompt for QuestService to switch on while the step is active.
		bell:SetAttribute("Target", "ReedBell")
		CollectionService:AddTag(bell, "QuestObject")
		local glint = Instance.new("PointLight")
		glint.Color = Color3.fromRGB(255, 214, 120)
		glint.Range = 8
		glint.Brightness = 0.8
		glint.Parent = bell
		local prompt = Instance.new("ProximityPrompt")
		prompt.Name = "QuestPickup"
		prompt.ActionText = "Pick up"
		prompt.ObjectText = "Reed's bell"
		prompt.MaxActivationDistance = 8
		prompt.Enabled = false
		prompt.Parent = bell
	end

	-- Reeds along the north shore: thin sticks, cheap.
	for i = 0, 11 do
		local angle = math.rad(200 + i * 10)
		local x = c.X + (LakeRust.RADIUS + 4) * math.cos(angle)
		local z = c.Z + (LakeRust.RADIUS + 4) * math.sin(angle)
		decor(
			props,
			"Reed",
			Vector3.new(0.3, 4.5, 0.3),
			Vector3.new(x, 2.2, z),
			Color3.fromRGB(110, 130, 70),
			Enum.Material.Grass
		)
	end
	LakeDetail.build(props, c, LakeRust.RADIUS)
end

return LakeRust
