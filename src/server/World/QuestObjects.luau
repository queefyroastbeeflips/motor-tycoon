--!strict
-- QuestObjects (map lane, LANE_WORKLIST "Update 2 / Map", SEASON1_SPECS Q, MAP_STORY "Old Gus Penny"): the three
-- brass scale weights for the GusWeights quest. Each is a small brass weight that is a tagged part: tag "QuestObject",
-- attribute Target = the quest step target ("WeightGorge", "WeightJump", "WeightFlats"). The part carries a disabled
-- ProximityPrompt "Pick up" for the build lane's QuestService to switch on while the step is active.
--   WeightGorge: on the floor of Slag Gorge, beside the slag river on the Ford route.
--   WeightJump:  under the biggest Stunt Park launch ramp, reached from its side.
--   WeightFlats: in the open boot of a rusted car on the Slag Flats, south of FlatsRoad.
-- The five slag molds for PeteSlag live in the Molten Foundry, which is not built yet.

local CollectionService = game:GetService("CollectionService")

local Kit = require(script.Parent.Kit)
local Props = require(script.Parent.Props)
local StuntPark = require(script.Parent.StuntPark)

local QuestObjects = {}

local BRASS = Color3.fromRGB(205, 160, 62)
local RUST = Color3.fromRGB(140, 76, 50)
local DARK = Color3.fromRGB(40, 42, 48)

QuestObjects.GORGE = Vector3.new(1478, -80, 120) -- gorge floor top is y = -80 (SlagGorge)
QuestObjects.FLATS_CAR = Vector3.new(1135, 0, 318)

-- Where the jump weight sits: under the big launch ramp (lane 3), well inside its width, near the lip.
function QuestObjects.jumpSpot(): Vector3
	local lane = StuntPark.LANES[3]
	return Vector3.new(lane.x + 5, 0, StuntPark.lipZ(lane) + 7)
end

local function weight(parent: Instance, target: string, at: Vector3): BasePart
	local body = Props.cylinder(
		parent,
		"BrassWeight",
		1,
		1.4,
		at,
		BRASS,
		{ collide = false, query = false, shadow = false, material = Enum.Material.Metal }
	)
	Props.cylinder(
		parent,
		"BrassWeightKnob",
		0.5,
		0.6,
		at + Vector3.new(0, 1, 0),
		BRASS,
		{ collide = false, query = false, shadow = false, material = Enum.Material.Metal }
	)
	body.CanQuery = true
	body:SetAttribute("Target", target)
	CollectionService:AddTag(body, "QuestObject")
	local glint = Instance.new("PointLight")
	glint.Color = Color3.fromRGB(255, 214, 120)
	glint.Range = 7
	glint.Brightness = 0.8
	glint.Parent = body
	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = "QuestPickup"
	prompt.ActionText = "Pick up"
	prompt.ObjectText = "Brass weight"
	prompt.MaxActivationDistance = 8
	prompt.Enabled = false
	prompt.Parent = body
	return body
end

-- A rusted wreck seen from above: a boxy body, a cab, four flat tyres and an open boot lid.
local function rustedCar(parent: Instance, at: Vector3)
	local function box(
		name: string,
		size: Vector3,
		offset: Vector3,
		color: Color3,
		material: Enum.Material
	)
		return Props.part(
			parent,
			name,
			size,
			CFrame.new(at + offset),
			color,
			{ collide = true, query = true, material = material }
		)
	end
	box(
		"RustCarBody",
		Vector3.new(5, 1.6, 10),
		Vector3.new(0, 1.4, 0),
		RUST,
		Enum.Material.CorrodedMetal
	)
	box(
		"RustCarCab",
		Vector3.new(4.4, 1.6, 4.2),
		Vector3.new(0, 3, 1.4),
		RUST,
		Enum.Material.CorrodedMetal
	)
	for _, wx in { -2.6, 2.6 } do
		for _, wz in { -3.2, 3.2 } do
			box(
				"RustCarTyre",
				Vector3.new(0.8, 1.6, 1.6),
				Vector3.new(wx, 0.8, wz),
				DARK,
				Enum.Material.Rubber
			)
		end
	end
	-- The boot lid hangs open at the back (south end, z - 5).
	local lid = box(
		"RustCarBootLid",
		Vector3.new(4.6, 0.3, 2.6),
		Vector3.new(0, 3.1, -5.9),
		RUST,
		Enum.Material.CorrodedMetal
	)
	lid.CFrame = CFrame.new(at + Vector3.new(0, 3.1, -5.9)) * CFrame.Angles(math.rad(-65), 0, 0)
	lid.CanCollide = false
end

-- DustyNeon: the three lost letters of the motel sign, scattered round the Dustbowl ghost town (Dusty's quest,
-- SEASON1_SPECS). Each is a glowing slab leaning on the ground; tag "QuestObject", Target NeonA / NeonB / NeonC.
QuestObjects.NEON = {
	{ target = "NeonA", letter = "T", at = Vector3.new(-2200, 0, 452) }, -- behind the jail
	{ target = "NeonB", letter = "E", at = Vector3.new(-2145, 0, 348) }, -- behind the barber
	{ target = "NeonC", letter = "L", at = Vector3.new(-1992, 0, 470) }, -- at the windmill's foot
}

local function neonLetter(parent: Instance, target: string, letter: string, at: Vector3)
	local slab = Props.part(
		parent,
		"NeonLetter",
		Vector3.new(2.6, 3.4, 0.5),
		CFrame.new(at + Vector3.new(0, 1.55, 0)) * CFrame.Angles(math.rad(-14), math.rad(25), 0),
		Color3.fromRGB(255, 90, 140),
		{ collide = false, query = true, shadow = false, material = Enum.Material.Neon }
	)
	local face = Instance.new("SurfaceGui")
	face.Face = Enum.NormalId.Front
	face.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	face.PixelsPerStud = 50
	face.LightInfluence = 0
	face.Parent = slab
	local text = Instance.new("TextLabel")
	text.Size = UDim2.fromScale(1, 1)
	text.BackgroundTransparency = 1
	text.Text = letter
	text.Font = Enum.Font.GothamBlack
	text.TextScaled = true
	text.TextColor3 = Color3.fromRGB(60, 10, 30)
	text.Parent = face
	slab:SetAttribute("Target", target)
	CollectionService:AddTag(slab, "QuestObject")
	local glow = Instance.new("PointLight")
	glow.Color = Color3.fromRGB(255, 110, 160)
	glow.Range = 10
	glow.Brightness = 1
	glow.Parent = slab
	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = "QuestPickup"
	prompt.ActionText = "Pick up"
	prompt.ObjectText = "Neon letter"
	prompt.MaxActivationDistance = 8
	prompt.Enabled = false
	prompt.Parent = slab
end

function QuestObjects.build(map: Instance)
	local props = map:FindFirstChild("Props") :: Instance
	local folder = Instance.new("Folder")
	folder.Name = "QuestObjects"
	folder.Parent = props

	for _, neon in QuestObjects.NEON do
		neonLetter(folder, neon.target, neon.letter, neon.at)
	end
	weight(folder, "WeightGorge", QuestObjects.GORGE)
	weight(folder, "WeightJump", QuestObjects.jumpSpot())
	if Kit.free("rusted car", QuestObjects.FLATS_CAR, 24) then
		rustedCar(folder, QuestObjects.FLATS_CAR)
		-- The weight sits in the boot, on the body's rear deck.
		weight(folder, "WeightFlats", QuestObjects.FLATS_CAR + Vector3.new(0, 2.2, -3.4))
	end
end

return QuestObjects
