--!strict
-- Speedway (map lane, Session B): Salvage Speedway, home of Flash Finnegan. An oval road ring (SpeedwayOval, data
-- in Config/Roads) south-east of Westfield with an infield, an announcer booth, a start/finish line, a grandstand
-- on the south side and a crumpled-car fence. The race rules, timing and trophy pads are the build lane's
-- (QUESTIONS.md Q8, MAP_FUN_PLAN); this builds the place. Solid parts go in one Atomic Model under Map.Buildings.

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local RoadsConfig = require(ReplicatedStorage.Shared.Config.Roads)
local Props = require(script.Parent.Props)

local Speedway = {}

Speedway.CENTER = Vector3.new(560, 0, -310)
Speedway.RADIUS_X = RoadsConfig.SPEEDWAY_RX
Speedway.RADIUS_Z = RoadsConfig.SPEEDWAY_RZ

local DARK = Color3.fromRGB(44, 46, 52)
local CONCRETE = Color3.fromRGB(150, 150, 146)
local WOOD = Color3.fromRGB(110, 78, 52)
local RED = Color3.fromRGB(176, 52, 44)
local WHITE = Color3.fromRGB(236, 234, 226)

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

function Speedway.build(map: Instance)
	local buildings = map:FindFirstChild("Buildings") :: Instance
	local props = map:FindFirstChild("Props") :: Instance
	local c = Speedway.CENTER

	local model = Instance.new("Model")
	model.Name = "Building_Speedway"
	model.ModelStreamingMode = Enum.ModelStreamingMode.Atomic
	model:SetAttribute("Place", "Speedway")
	CollectionService:AddTag(model, "Speedway")
	model.Parent = buildings

	-- Start/finish line across the track at the top of the oval (checkered from alternating squares).
	local lineZ = c.Z + Speedway.RADIUS_Z
	for i = 0, 9 do
		for row = 0, 1 do
			local color = if (i + row) % 2 == 0 then WHITE else DARK
			decor(
				props,
				"FinishSquare",
				Vector3.new(2, 0.05, 2),
				Vector3.new(c.X - 9 + i * 2, 0.27, lineZ - 1 + row * 2),
				color
			)
		end
	end

	-- Announcer booth in the infield: raised box on four legs with a window, a roof and Flash's sign.
	local bx, bz = c.X, c.Z
	for _, dx in { -4, 4 } do
		for _, dz in { -3, 3 } do
			solid(
				model,
				"BoothLeg",
				Vector3.new(1, 8, 1),
				Vector3.new(bx + dx, 4, bz + dz),
				WOOD,
				Enum.Material.Wood
			)
		end
	end
	solid(
		model,
		"BoothCab",
		Vector3.new(11, 5, 8),
		Vector3.new(bx, 10.5, bz),
		Color3.fromRGB(200, 170, 70),
		Enum.Material.Wood
	)
	solid(
		model,
		"BoothRoof",
		Vector3.new(12.5, 0.8, 9.5),
		Vector3.new(bx, 13.4, bz),
		DARK,
		Enum.Material.Metal
	)
	decor(
		model,
		"BoothWindow",
		Vector3.new(8, 2.6, 0.3),
		Vector3.new(bx, 11, bz - 4.1),
		Color3.fromRGB(150, 190, 214),
		Enum.Material.Glass
	)
	Props.sign(
		model,
		"BoothSign",
		"FLASH FINNEGAN\nLIVE AT THE SPEEDWAY",
		Vector3.new(12, 3, 0.3),
		Vector3.new(bx, 15.6, bz - 4.6),
		Vector3.new(0, 0, -1),
		RED,
		WHITE
	)
	-- A ladder of rungs up to the booth.
	solid(
		model,
		"BoothStepsLow",
		Vector3.new(4, 0.8, 2.4),
		Vector3.new(bx + 8, 0.4, bz - 3),
		WOOD,
		Enum.Material.Wood
	)
	solid(
		model,
		"BoothStepsHigh",
		Vector3.new(4, 0.8, 2.4),
		Vector3.new(bx + 8, 1.6, bz - 1),
		WOOD,
		Enum.Material.Wood
	)

	-- Grandstand south of the oval: three stepped tiers of benches facing north, with a roof and a banner.
	local gz = c.Z - Speedway.RADIUS_Z - 32
	for tier = 0, 2 do
		solid(
			model,
			"StandTier",
			Vector3.new(90, 2.4, 7),
			Vector3.new(c.X, 1.2 + tier * 2.4, gz - tier * 7),
			CONCRETE,
			Enum.Material.Concrete
		)
		decor(
			model,
			"StandSeats",
			Vector3.new(88, 0.5, 2),
			Vector3.new(c.X, 2.7 + tier * 2.4, gz - tier * 7 + 1),
			RED,
			Enum.Material.Plastic
		)
	end
	for _, dx in { -44, 44 } do
		solid(
			model,
			"StandPillar",
			Vector3.new(1.4, 18, 1.4),
			Vector3.new(c.X + dx, 9, gz - 17),
			DARK,
			Enum.Material.Metal
		)
	end
	solid(
		model,
		"StandRoof",
		Vector3.new(94, 0.8, 26),
		Vector3.new(c.X, 18.4, gz - 7),
		DARK,
		Enum.Material.Metal
	)
	Props.sign(
		model,
		"StandBanner",
		"SALVAGE SPEEDWAY",
		Vector3.new(40, 5, 0.4),
		Vector3.new(c.X, 16, gz + 6.4),
		Vector3.new(0, 0, 1),
		RED,
		WHITE
	)

	-- Crumpled-car fence: a few boxes in car colors along the north outside of the oval, clear of the track edge.
	local fenceZ = c.Z + Speedway.RADIUS_Z + 20
	local colors = {
		Color3.fromRGB(176, 52, 44),
		Color3.fromRGB(60, 100, 160),
		Color3.fromRGB(210, 170, 50),
		Color3.fromRGB(70, 130, 80),
	}
	for i = 0, 7 do
		if math.abs(c.X - 56 + i * 16 - 558) < 14 then
			continue -- the speedway road comes in here
		end
		solid(
			model,
			"FenceCar",
			Vector3.new(6, 2.6, 12),
			Vector3.new(c.X - 56 + i * 16, 1.3, fenceZ),
			colors[(i % #colors) + 1],
			Enum.Material.Metal
		)
	end
	Props.lamp(props, Vector3.new(c.X - 70, 0, c.Z + Speedway.RADIUS_Z + 14))
	Props.lamp(props, Vector3.new(c.X + 70, 0, c.Z + Speedway.RADIUS_Z + 14))
end

return Speedway
