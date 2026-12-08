--!strict
-- Landmarks builder (map lane M5, PLANNER item Z). Nine named places, three per launch region (data in
-- Config/Landmarks). Each is one Atomic Model under Map.Buildings called Building_Landmark_<id>, tagged "Landmark" with
-- attributes LandmarkId, DisplayName and Region. Solid parts are CanQuery so MapAudit checks them against roads,
-- yards and hubs; thin decor is CanCollide and CanQuery off. Discovery is in LandmarkService.
-- Everything is axis-aligned boxes and cylinders from Props, about 25 to 60 parts per landmark.

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local LandmarkConfig = require(ReplicatedStorage.Shared.Config.Landmarks)
local LandmarkDetail = require(script.Parent.LandmarkDetail)
local Props = require(script.Parent.Props)

local Landmarks = {}

local RUST = Color3.fromRGB(120, 78, 56)
local DARK_RUST = Color3.fromRGB(92, 70, 56)
local CONCRETE = Color3.fromRGB(150, 150, 146)
local DARK = Color3.fromRGB(38, 40, 44)
local WHITE = Color3.fromRGB(226, 224, 214)
local RED = Color3.fromRGB(176, 52, 44)
local ORANGE = Color3.fromRGB(255, 140, 60)
local WIRE = Color3.fromRGB(70, 70, 74)

local function newModel(parent: Instance, landmark: LandmarkConfig.Landmark): Model
	local model = Instance.new("Model")
	model.Name = "Building_Landmark_" .. landmark.id
	model.ModelStreamingMode = Enum.ModelStreamingMode.Atomic
	model:SetAttribute("LandmarkId", landmark.id)
	model:SetAttribute("DisplayName", landmark.displayName)
	model:SetAttribute("Region", landmark.region)
	CollectionService:AddTag(model, "Landmark")
	model.Parent = parent
	return model
end

local function solid(
	model: Model,
	name: string,
	size: Vector3,
	position: Vector3,
	color: Color3,
	material: Enum.Material?,
	rotation: CFrame?
): Part
	return Props.part(
		model,
		name,
		size,
		CFrame.new(position) * (rotation or CFrame.identity),
		color,
		{ collide = true, query = true, material = material }
	)
end

local function decor(
	model: Model,
	name: string,
	size: Vector3,
	position: Vector3,
	color: Color3,
	material: Enum.Material?,
	rotation: CFrame?
): Part
	return Props.part(
		model,
		name,
		size,
		CFrame.new(position) * (rotation or CFrame.identity),
		color,
		{ collide = false, query = false, shadow = false, material = material }
	)
end

local function tube(
	model: Model,
	name: string,
	height: number,
	diameter: number,
	base: Vector3,
	color: Color3,
	material: Enum.Material?,
	collide: boolean
)
	Props.cylinder(
		model,
		name,
		height,
		diameter,
		base,
		color,
		{ collide = collide, query = collide, shadow = collide, material = material }
	)
end

local function wire(model: Model, a: Vector3, b: Vector3)
	local length = (b - a).Magnitude
	Props.part(
		model,
		"Wire",
		Vector3.new(0.25, 0.25, length),
		CFrame.lookAt(a, b) * CFrame.new(0, 0, -length / 2),
		WIRE,
		{ collide = false, query = false, shadow = false }
	)
end

-- Westfield Water Tower: four legs, two levels of bracing, a tank with the town name, a cone roof and a ladder.
local function buildWaterTower(model: Model, cx: number, cz: number)
	for _, sx in { -7, 7 } do
		for _, sz in { -7, 7 } do
			solid(
				model,
				"Leg",
				Vector3.new(1.6, 40, 1.6),
				Vector3.new(cx + sx, 20, cz + sz),
				DARK_RUST,
				Enum.Material.Metal
			)
		end
	end
	for _, y in { 12, 26 } do
		for _, s in { -7, 7 } do
			decor(model, "BraceX", Vector3.new(14, 0.8, 0.8), Vector3.new(cx, y, cz + s), DARK_RUST)
			decor(model, "BraceZ", Vector3.new(0.8, 0.8, 14), Vector3.new(cx + s, y, cz), DARK_RUST)
		end
	end
	solid(
		model,
		"Platform",
		Vector3.new(18, 1, 18),
		Vector3.new(cx, 40.5, cz),
		DARK_RUST,
		Enum.Material.Metal
	)
	tube(
		model,
		"Tank",
		14,
		16,
		Vector3.new(cx, 41, cz),
		Color3.fromRGB(132, 150, 160),
		Enum.Material.Metal,
		true
	)
	tube(model, "RoofLow", 2, 12, Vector3.new(cx, 55, cz), DARK_RUST, Enum.Material.Metal, true)
	tube(model, "RoofMid", 2, 7, Vector3.new(cx, 57, cz), DARK_RUST, Enum.Material.Metal, false)
	tube(model, "RoofTop", 2, 2, Vector3.new(cx, 59, cz), DARK_RUST, Enum.Material.Metal, false)
	Props.sign(
		model,
		"TankSign",
		"WESTFIELD",
		Vector3.new(12, 4, 0.4),
		Vector3.new(cx, 48, cz - 8.1),
		Vector3.new(0, 0, -1),
		Color3.fromRGB(120, 140, 150),
		DARK
	)
	for _, dx in { -1, 1 } do
		decor(
			model,
			"LadderRail",
			Vector3.new(0.4, 40, 0.4),
			Vector3.new(cx + dx, 20, cz - 8),
			WIRE
		)
	end
	for i = 0, 12 do
		decor(model, "Rung", Vector3.new(2, 0.3, 0.3), Vector3.new(cx, 2 + i * 3, cz - 8), WIRE)
	end
end

-- Moonlight Drive-In: a cracked screen wall on two towers, a neon marquee, a ticket booth and speaker posts.
local function buildDriveIn(model: Model, cx: number, cz: number)
	decor(
		model,
		"GravelPad",
		Vector3.new(66, 0.1, 70),
		Vector3.new(cx + 22, 0.1, cz),
		Color3.fromRGB(88, 84, 76)
	)
	solid(
		model,
		"ScreenWall",
		Vector3.new(3, 28, 56),
		Vector3.new(cx, 20, cz),
		CONCRETE,
		Enum.Material.Concrete
	)
	for _, dz in { -29, 29 } do
		solid(
			model,
			"ScreenTower",
			Vector3.new(4, 34, 4),
			Vector3.new(cx, 17, cz + dz),
			DARK_RUST,
			Enum.Material.Concrete
		)
	end
	decor(
		model,
		"ScreenFace",
		Vector3.new(0.4, 22, 46),
		Vector3.new(cx + 1.75, 20, cz),
		Color3.fromRGB(210, 208, 196)
	)
	decor(model, "ScreenHole", Vector3.new(0.5, 9, 12), Vector3.new(cx + 1.95, 24, cz + 9), DARK)
	solid(
		model,
		"MarqueePole",
		Vector3.new(1.6, 28, 1.6),
		Vector3.new(cx + 26, 14, cz + 30),
		DARK_RUST,
		Enum.Material.Metal
	)
	Props.sign(
		model,
		"MarqueeSign",
		"MOONLIGHT\nDRIVE-IN",
		Vector3.new(14, 7, 0.6),
		Vector3.new(cx + 26.9, 24, cz + 30),
		Vector3.new(1, 0, 0),
		Color3.fromRGB(30, 28, 50),
		Color3.fromRGB(255, 214, 120)
	)
	Props.sign(
		model,
		"NowShowing",
		"NOW SHOWING: NOTHING",
		Vector3.new(12, 3, 0.4),
		Vector3.new(cx + 26.9, 18, cz + 30),
		Vector3.new(1, 0, 0),
		Color3.fromRGB(30, 28, 50),
		Color3.fromRGB(240, 240, 240)
	)
	local trimY = { 27.6, 20.4 }
	for _, y in trimY do
		decor(
			model,
			"NeonTrimH",
			Vector3.new(0.3, 0.5, 14.6),
			Vector3.new(cx + 27, y, cz + 30),
			ORANGE,
			Enum.Material.Neon
		)
	end
	for _, dz in { -7.2, 7.2 } do
		decor(
			model,
			"NeonTrimV",
			Vector3.new(0.3, 7.2, 0.5),
			Vector3.new(cx + 27, 24, cz + 30 + dz),
			ORANGE,
			Enum.Material.Neon
		)
	end
	solid(
		model,
		"TicketBooth",
		Vector3.new(6, 8, 6),
		Vector3.new(cx + 40, 4, cz - 28),
		Color3.fromRGB(150, 70, 60),
		Enum.Material.Brick
	)
	decor(model, "BoothRoof", Vector3.new(7.5, 0.8, 7.5), Vector3.new(cx + 40, 8.4, cz - 28), DARK)
	decor(model, "BoothWindow", Vector3.new(0.2, 3, 3.6), Vector3.new(cx + 43.05, 5, cz - 28), DARK)
	for i = 0, 3 do
		for _, dz in { -18, 18 } do
			decor(
				model,
				"SpeakerPost",
				Vector3.new(0.7, 4.4, 0.7),
				Vector3.new(cx + 10 + 8 * i, 2.2, cz + dz),
				WIRE
			)
		end
	end
end

-- Old Rail Crossing: rails and ties across Main Street (flush, no collision), crossbucks on both sides and a boxcar
-- left on the siding north of the highway. The audit only checks solid parts, so the crossing may sit on the road.
local function buildRailCrossing(model: Model, cx: number, cz: number)
	for _, s in { -2.4, 2.4 } do
		decor(
			model,
			"Rail",
			Vector3.new(0.7, 0.5, 190),
			Vector3.new(cx + s, 0.35, cz + 5),
			Color3.fromRGB(96, 88, 82),
			Enum.Material.Metal
		)
	end
	for i = 0, 31 do
		decor(
			model,
			"Tie",
			Vector3.new(7, 0.3, 0.9),
			Vector3.new(cx, 0.2, cz - 88 + 6 * i),
			Color3.fromRGB(70, 54, 40),
			Enum.Material.Wood
		)
	end
	for _, side in { { -10, -12, -1 }, { 10, 12, 1 } } do
		local x, z, face = cx + side[1], cz + side[2], side[3]
		solid(
			model,
			"CrossbuckPole",
			Vector3.new(0.6, 8, 0.6),
			Vector3.new(x, 4, z),
			WHITE,
			Enum.Material.Metal
		)
		for _, angle in { 35, -35 } do
			Props.part(
				model,
				"Crossbuck",
				Vector3.new(0.3, 0.9, 6),
				CFrame.new(x + face * 0.4, 8.5, z) * CFrame.Angles(math.rad(angle), 0, 0),
				WHITE,
				{ collide = false, query = false, shadow = false }
			)
		end
	end
	-- Boxcar on the rails, north of the highway (z -58..-22).
	local z = cz + 44
	solid(
		model,
		"BoxcarBody",
		Vector3.new(9, 10, 36),
		Vector3.new(cx, 6.2, z),
		Color3.fromRGB(130, 60, 46),
		Enum.Material.Metal
	)
	solid(
		model,
		"BoxcarRoof",
		Vector3.new(9.6, 0.8, 37),
		Vector3.new(cx, 11.6, z),
		Color3.fromRGB(86, 60, 52),
		Enum.Material.Metal
	)
	for _, dz in { -12, 12 } do
		solid(
			model,
			"Bogie",
			Vector3.new(7, 1.2, 6),
			Vector3.new(cx, 0.9, z + dz),
			DARK,
			Enum.Material.Metal
		)
	end
	decor(model, "DoorOpening", Vector3.new(0.3, 7, 9), Vector3.new(cx + 4.55, 5.5, z), DARK)
	decor(
		model,
		"DoorSlab",
		Vector3.new(0.4, 7, 4.5),
		Vector3.new(cx + 4.7, 5.5, z + 6),
		Color3.fromRGB(110, 54, 42)
	)
end

-- Ironworks Radio Mast: a red and white striped mast with guy wires, a blinking beacon and a locked shed.
local function buildRadioMast(model: Model, cx: number, cz: number)
	decor(
		model,
		"Pad",
		Vector3.new(16, 0.4, 16),
		Vector3.new(cx, 0.2, cz),
		CONCRETE,
		Enum.Material.Concrete
	)
	for i = 0, 6 do
		tube(
			model,
			"Mast",
			10,
			2.6,
			Vector3.new(cx, i * 10, cz),
			if i % 2 == 0 then RED else WHITE,
			Enum.Material.Metal,
			true
		)
	end
	for i = 0, 1 do
		tube(
			model,
			"MastTop",
			10,
			1.4,
			Vector3.new(cx, 70 + i * 10, cz),
			if i % 2 == 0 then WHITE else RED,
			Enum.Material.Metal,
			false
		)
	end
	tube(model, "Platform", 0.4, 6, Vector3.new(cx, 35, cz), WIRE, Enum.Material.Metal, false)
	tube(model, "Platform", 0.4, 6, Vector3.new(cx, 70, cz), WIRE, Enum.Material.Metal, false)
	for _, degrees in { 90, 210, 330 } do
		local angle = math.rad(degrees)
		wire(
			model,
			Vector3.new(cx, 62, cz),
			Vector3.new(cx + 28 * math.cos(angle), 0.3, cz + 28 * math.sin(angle))
		)
	end
	solid(
		model,
		"Shed",
		Vector3.new(8, 6, 10),
		Vector3.new(cx - 14, 3, cz + 6),
		Color3.fromRGB(104, 108, 100),
		Enum.Material.Concrete
	)
	Props.sign(
		model,
		"ShedSign",
		"DANGER\nKEEP OUT",
		Vector3.new(5, 2.4, 0.3),
		Vector3.new(cx - 14, 3.6, cz + 0.8),
		Vector3.new(0, 0, -1),
		Color3.fromRGB(230, 200, 40),
		DARK
	)
	-- The beacon blinks forever (one cheap loop, no light object, so it never touches the lamp budget).
	local beacon = Props.part(
		model,
		"Beacon",
		Vector3.new(2.2, 1.6, 2.2),
		CFrame.new(cx, 90.8, cz),
		Color3.fromRGB(255, 40, 30),
		{ collide = false, query = false, shadow = false, material = Enum.Material.Neon }
	)
	task.spawn(function()
		while beacon.Parent do
			beacon.Color = Color3.fromRGB(255, 40, 30)
			task.wait(0.8)
			beacon.Color = Color3.fromRGB(70, 20, 18)
			task.wait(1.4)
		end
	end)
end

-- Ridge Grain Silos: two silos and a taller one with a lamp room on top like a small lighthouse.
local function buildGrainSilo(model: Model, cx: number, cz: number)
	local silos = { { cx - 10, cz - 6, 34 }, { cx + 10, cz - 6, 34 }, { cx, cz + 11, 44 } }
	local bodyColor = Color3.fromRGB(176, 176, 168)
	for _, s in silos do
		tube(
			model,
			"Foundation",
			1.2,
			18.5,
			Vector3.new(s[1], 0, s[2]),
			CONCRETE,
			Enum.Material.Concrete,
			true
		)
		tube(
			model,
			"Silo",
			s[3],
			16,
			Vector3.new(s[1], 0, s[2]),
			bodyColor,
			Enum.Material.Metal,
			true
		)
		tube(
			model,
			"Cap",
			3,
			12,
			Vector3.new(s[1], s[3], s[2]),
			bodyColor,
			Enum.Material.Metal,
			false
		)
		tube(
			model,
			"CapTop",
			2,
			5,
			Vector3.new(s[1], s[3] + 3, s[2]),
			DARK_RUST,
			Enum.Material.Metal,
			false
		)
	end
	-- Lamp room on the tall silo.
	tube(model, "LampRail", 0.5, 9, Vector3.new(cx, 44, cz + 11), WIRE, Enum.Material.Metal, false)
	tube(
		model,
		"LampRoom",
		4,
		6,
		Vector3.new(cx, 44.5, cz + 11),
		Color3.fromRGB(255, 232, 160),
		Enum.Material.Neon,
		false
	)
	tube(
		model,
		"LampRoof",
		1.5,
		8,
		Vector3.new(cx, 48.5, cz + 11),
		DARK_RUST,
		Enum.Material.Metal,
		false
	)
	tube(model, "Spire", 4, 1, Vector3.new(cx, 50, cz + 11), WIRE, Enum.Material.Metal, false)
	decor(
		model,
		"Catwalk",
		Vector3.new(6, 0.6, 2),
		Vector3.new(cx, 30, cz - 6),
		WIRE,
		Enum.Material.Metal
	)
	Props.sign(
		model,
		"SiloSign",
		"RIDGE\nGRAIN CO-OP",
		Vector3.new(11, 6, 0.3),
		Vector3.new(cx - 10, 22, cz - 14.2),
		Vector3.new(0, 0, -1),
		WHITE,
		Color3.fromRGB(150, 60, 50)
	)
	for _, dx in { -0.8, 0.8 } do
		decor(
			model,
			"LadderRail",
			Vector3.new(0.3, 34, 0.3),
			Vector3.new(cx - 10 + dx, 17, cz - 14.3),
			WIRE
		)
	end
end

-- Collapsed Bridge: a dry creek, an intact deck on the west, a deck fallen into the creek on the east.
local function buildCollapsedBridge(model: Model, cx: number, cz: number)
	decor(
		model,
		"Creek",
		Vector3.new(14, 0.1, 70),
		Vector3.new(cx, 0.1, cz),
		Color3.fromRGB(96, 78, 58)
	)
	for _, dx in { -9, 9 } do
		solid(
			model,
			"Abutment",
			Vector3.new(4, 3, 10),
			Vector3.new(cx + dx, 1.5, cz),
			CONCRETE,
			Enum.Material.Concrete
		)
	end
	solid(
		model,
		"DeckWest",
		Vector3.new(13, 1, 9),
		Vector3.new(cx - 17.5, 3.5, cz),
		DARK_RUST,
		Enum.Material.Metal
	)
	solid(
		model,
		"DeckEastFallen",
		Vector3.new(14, 1, 9),
		Vector3.new(cx + 17, 1.3, cz),
		DARK_RUST,
		Enum.Material.Metal,
		CFrame.Angles(0, 0, math.rad(18))
	)
	for _, dz in { -4.3, 4.3 } do
		decor(
			model,
			"RailWest",
			Vector3.new(13, 1.2, 0.4),
			Vector3.new(cx - 17.5, 4.6, cz + dz),
			RUST,
			Enum.Material.Metal
		)
	end
	decor(
		model,
		"RailEastBent",
		Vector3.new(14, 1.2, 0.4),
		Vector3.new(cx + 17, 2.6, cz + 4.3),
		RUST,
		Enum.Material.Metal,
		CFrame.Angles(0, 0, math.rad(18))
	)
	solid(
		model,
		"FallenPillar",
		Vector3.new(10, 2, 2),
		Vector3.new(cx - 3, 1, cz + 8),
		CONCRETE,
		Enum.Material.Concrete,
		CFrame.Angles(0, math.rad(25), 0)
	)
	for _, dz in { -3.6, 3.6 } do
		decor(model, "SignPost", Vector3.new(0.5, 5, 0.5), Vector3.new(cx - 30, 2.5, cz + dz), WIRE)
	end
	Props.sign(
		model,
		"BridgeOut",
		"BRIDGE OUT",
		Vector3.new(8, 3, 0.3),
		Vector3.new(cx - 30.3, 4.5, cz),
		Vector3.new(-1, 0, 0),
		ORANGE,
		DARK
	)
	decor(model, "Barrier", Vector3.new(0.4, 1.2, 9), Vector3.new(cx - 27.5, 1.6, cz), ORANGE)
end

-- Ruined Gas Station: a kiosk with a broken roof, a sagging canopy, two rusted pumps, a half-dead sign, a rusted car.
-- Local front is +Z (the highway side).
local function buildGasStation(model: Model, cx: number, cz: number)
	decor(
		model,
		"Pad",
		Vector3.new(36, 0.4, 26),
		Vector3.new(cx, 0.2, cz + 2),
		CONCRETE,
		Enum.Material.Concrete
	)
	local brick = Color3.fromRGB(140, 110, 96)
	solid(
		model,
		"KioskBack",
		Vector3.new(14, 8, 0.8),
		Vector3.new(cx - 10, 4, cz - 12),
		brick,
		Enum.Material.Brick
	)
	solid(
		model,
		"KioskLeft",
		Vector3.new(0.8, 8, 10),
		Vector3.new(cx - 17, 4, cz - 7),
		brick,
		Enum.Material.Brick
	)
	solid(
		model,
		"KioskRightLow",
		Vector3.new(0.8, 4, 10),
		Vector3.new(cx - 3, 2, cz - 7),
		brick,
		Enum.Material.Brick
	)
	for _, dx in { -16.6, -3.4 } do
		solid(
			model,
			"KioskPost",
			Vector3.new(0.8, 8, 0.8),
			Vector3.new(cx + dx, 4, cz - 2),
			DARK_RUST,
			Enum.Material.Metal
		)
	end
	solid(
		model,
		"KioskRoof",
		Vector3.new(15, 0.8, 11),
		Vector3.new(cx - 10, 7.6, cz - 7),
		DARK,
		Enum.Material.Metal,
		CFrame.Angles(0, 0, math.rad(-14))
	)
	for _, p in { { 6, 4, 9 }, { 16, 4, 9 }, { 6, 14, 9 }, { 16, 14, 5 } } do
		solid(
			model,
			"CanopyPillar",
			Vector3.new(1.2, p[3], 1.2),
			Vector3.new(cx + p[1], p[3] / 2, cz + p[2]),
			WHITE,
			Enum.Material.Metal
		)
	end
	solid(
		model,
		"Canopy",
		Vector3.new(16, 0.8, 16),
		Vector3.new(cx + 11, 9, cz + 9),
		Color3.fromRGB(170, 50, 44),
		Enum.Material.Metal,
		CFrame.Angles(math.rad(10), 0, 0)
	)
	for _, x in { 8, 14 } do
		solid(
			model,
			"Pump",
			Vector3.new(1.6, 4.5, 1.2),
			Vector3.new(cx + x, 2.25, cz + 9),
			DARK_RUST,
			Enum.Material.Metal
		)
		decor(model, "PumpCap", Vector3.new(1.8, 0.8, 1.4), Vector3.new(cx + x, 4.9, cz + 9), RED)
	end
	solid(
		model,
		"SignPole",
		Vector3.new(1.2, 18, 1.2),
		Vector3.new(cx + 22, 9, cz + 12),
		WIRE,
		Enum.Material.Metal
	)
	Props.sign(
		model,
		"GasSign",
		"G S",
		Vector3.new(8, 4, 0.5),
		Vector3.new(cx + 22, 16, cz + 12.9),
		Vector3.new(0, 0, 1),
		Color3.fromRGB(200, 60, 50),
		WHITE
	)
	Props.sign(
		model,
		"PriceSign",
		"REGULAR 1.79",
		Vector3.new(8, 2.4, 0.5),
		Vector3.new(cx + 22, 12.2, cz + 12.9),
		Vector3.new(0, 0, 1),
		Color3.fromRGB(40, 40, 44),
		Color3.fromRGB(255, 200, 80)
	)
	for _, p in { { -4, 10 }, { -2, 12.4 }, { -5.4, 13 } } do
		tube(
			model,
			"Drum",
			3.4,
			2.4,
			Vector3.new(cx + p[1], 0, cz + p[2]),
			RUST,
			Enum.Material.Metal,
			true
		)
	end
	-- A rusted sedan that never left.
	local car = Color3.fromRGB(96, 92, 70)
	solid(
		model,
		"CarBody",
		Vector3.new(13, 3, 6),
		Vector3.new(cx - 10, 2.6, cz + 16),
		car,
		Enum.Material.Metal
	)
	solid(
		model,
		"CarCabin",
		Vector3.new(7, 2.6, 5.4),
		Vector3.new(cx - 11, 5.3, cz + 16),
		car,
		Enum.Material.Metal,
		CFrame.Angles(0, 0, math.rad(4))
	)
	for _, w in { { -5, -2.4 }, { -5, 2.4 }, { -15, 2.4 } } do
		decor(
			model,
			"Wheel",
			Vector3.new(2, 2, 0.8),
			Vector3.new(cx + w[1] - 0.5, 1, cz + 16 + w[2]),
			DARK
		)
	end
end

-- Broken Wind Turbine: a tapered tower, a nacelle, one blade, one snapped blade and a third on the ground.
local function buildWindTurbine(model: Model, cx: number, cz: number)
	tube(model, "Base", 1, 8, Vector3.new(cx, 0, cz), CONCRETE, Enum.Material.Concrete, true)
	tube(model, "TowerLow", 22, 5, Vector3.new(cx, 1, cz), WHITE, Enum.Material.Metal, true)
	tube(model, "TowerMid", 22, 4.2, Vector3.new(cx, 23, cz), WHITE, Enum.Material.Metal, true)
	tube(model, "TowerTop", 22, 3.4, Vector3.new(cx, 45, cz), WHITE, Enum.Material.Metal, true)
	solid(
		model,
		"Nacelle",
		Vector3.new(6, 4, 12),
		Vector3.new(cx, 69, cz),
		Color3.fromRGB(200, 200, 194),
		Enum.Material.Metal
	)
	decor(
		model,
		"Hub",
		Vector3.new(3, 3, 3),
		Vector3.new(cx, 69, cz - 7.5),
		Color3.fromRGB(210, 210, 204),
		Enum.Material.Metal
	)
	local hub = Vector3.new(cx, 69, cz - 8.4)
	decor(
		model,
		"BladeOne",
		Vector3.new(1.4, 24, 0.5),
		hub,
		WHITE,
		Enum.Material.Metal,
		CFrame.Angles(0, 0, math.rad(15)) * CFrame.new(0, 12.5, 0)
	)
	decor(
		model,
		"BladeSnapped",
		Vector3.new(1.4, 12, 0.5),
		hub,
		WHITE,
		Enum.Material.Metal,
		CFrame.Angles(0, 0, math.rad(135)) * CFrame.new(0, 6.5, 0)
	)
	decor(
		model,
		"BladeFallen",
		Vector3.new(24, 0.5, 1.4),
		Vector3.new(cx + 12, 0.3, cz + 5),
		WHITE,
		Enum.Material.Metal,
		CFrame.Angles(0, math.rad(40), 0)
	)
	decor(model, "Door", Vector3.new(1.6, 3.2, 0.3), Vector3.new(cx, 2.6, cz - 2.55), DARK)
end

-- Old Gravel Pit: a dark pit floor ringed by gravel mounds on three sides, barriers and a sign on the open side,
-- a dump truck that never left and a conveyor loader. It looks deeper than it is (the real Crusher Quarry needs the
-- height system, docs/MAP_FUN_PLAN.md).
local function buildGravelPit(model: Model, cx: number, cz: number)
	decor(
		model,
		"PitFloor",
		Vector3.new(56, 0.1, 40),
		Vector3.new(cx, 0.12, cz),
		Color3.fromRGB(70, 62, 54)
	)
	local gravel = Color3.fromRGB(126, 118, 104)
	local mounds = {
		{ -24, 26 },
		{ -8, 28 },
		{ 10, 27 },
		{ 26, 25 },
		{ -34, 6 },
		{ -33, -12 },
		{ 36, 5 },
		{ 35, -14 },
	}
	for _, m in mounds do
		tube(
			model,
			"MoundLow",
			3,
			16,
			Vector3.new(cx + m[1], 0, cz + m[2]),
			gravel,
			Enum.Material.Pebble,
			true
		)
		tube(
			model,
			"MoundMid",
			3,
			11,
			Vector3.new(cx + m[1], 3, cz + m[2]),
			gravel,
			Enum.Material.Pebble,
			false
		)
		tube(
			model,
			"MoundTop",
			3,
			6,
			Vector3.new(cx + m[1], 6, cz + m[2]),
			gravel,
			Enum.Material.Pebble,
			false
		)
	end
	for _, dx in { -18, -6, 6, 18 } do
		solid(
			model,
			"Barrier",
			Vector3.new(6, 2.4, 1.4),
			Vector3.new(cx + dx, 1.2, cz - 25),
			CONCRETE,
			Enum.Material.Concrete
		)
	end
	Props.sign(
		model,
		"DangerSign",
		"DANGER\nUNSTABLE EDGE",
		Vector3.new(9, 4, 0.4),
		Vector3.new(cx, 4.2, cz - 25.8),
		Vector3.new(0, 0, -1),
		Color3.fromRGB(230, 200, 40),
		DARK
	)
	local paint = Color3.fromRGB(180, 140, 40)
	solid(
		model,
		"TruckChassis",
		Vector3.new(14, 1.2, 6),
		Vector3.new(cx + 8, 1.4, cz - 6),
		DARK,
		Enum.Material.Metal
	)
	solid(
		model,
		"TruckBed",
		Vector3.new(11, 3.5, 6.4),
		Vector3.new(cx + 10.5, 3.8, cz - 6),
		paint,
		Enum.Material.Metal,
		CFrame.Angles(0, 0, math.rad(12))
	)
	solid(
		model,
		"TruckCab",
		Vector3.new(4, 4, 6),
		Vector3.new(cx + 0.5, 3.2, cz - 6),
		paint,
		Enum.Material.Metal
	)
	for _, w in { { 3, -3.2 }, { 3, 3.2 }, { 12, -3.2 }, { 12, 3.2 } } do
		decor(
			model,
			"Wheel",
			Vector3.new(2.6, 2.6, 1),
			Vector3.new(cx + w[1], 1.3, cz - 6 + w[2]),
			DARK
		)
	end
	solid(
		model,
		"Conveyor",
		Vector3.new(26, 1.4, 2.4),
		Vector3.new(cx - 14, 5, cz - 10),
		RUST,
		Enum.Material.Metal,
		CFrame.Angles(0, 0, math.rad(28))
	)
	for _, dx in { -22, -6 } do
		decor(
			model,
			"ConveyorLeg",
			Vector3.new(0.8, 6, 0.8),
			Vector3.new(cx + dx, 3, cz - 10),
			WIRE
		)
	end
end

local BUILDERS: { [string]: (Model, number, number) -> () } = {
	WaterTower = buildWaterTower,
	DriveInSign = buildDriveIn,
	RailCrossing = buildRailCrossing,
	RadioMast = buildRadioMast,
	GrainSilo = buildGrainSilo,
	CollapsedBridge = buildCollapsedBridge,
	GasStation = buildGasStation,
	WindTurbine = buildWindTurbine,
	GravelPit = buildGravelPit,
}

function Landmarks.build(map: Instance)
	local buildings = map:FindFirstChild("Buildings")
	if not buildings then
		local made = Instance.new("Folder")
		made.Name = "Buildings"
		made.Parent = map
		buildings = made
	end
	for _, landmark in LandmarkConfig.list do
		local builder = BUILDERS[landmark.id]
		if not builder then
			warn("[Landmarks] no builder for " .. landmark.id)
			continue
		end
		local model = newModel(buildings :: Instance, landmark)
		local ok, err = pcall(builder, model, landmark.position.X, landmark.position.Z)
		if not ok then
			warn(string.format("[Landmarks] %s failed: %s", landmark.id, tostring(err)))
		end
	end
	local props = map:FindFirstChild("Props")
	if props then
		LandmarkDetail.build(props)
	end
end

return Landmarks
