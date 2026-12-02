--!strict
-- PartVisuals: builds the look of the fitted truck parts (Config/Parts) as extra massless, non-colliding parts
-- welded to the chassis, named "PartViz". Visual only: the effects of parts live in VehicleService.
-- Positions are in chassis space (front is -Z, chassis 12 long so its nose is at z -6, cab roof at y 4).

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Parts = require(ReplicatedStorage.Shared.Config.Parts)

local PartVisuals = {}

local STEEL = Color3.fromRGB(70, 72, 80)
local CHROME = Color3.fromRGB(215, 220, 230)
local BLACK = Color3.fromRGB(30, 30, 34)
local AMBER = Color3.fromRGB(255, 170, 30)

local WHEEL_TINT: { [string]: Color3 } = {
	StreetTires = Color3.fromRGB(25, 25, 25),
	AllTerrainTires = Color3.fromRGB(55, 45, 35),
	MudTires = Color3.fromRGB(85, 62, 38),
	MonsterTires = Color3.fromRGB(150, 40, 30),
}

local function add(
	model: Model,
	chassis: BasePart,
	size: Vector3,
	pos: Vector3,
	color: Color3,
	material: Enum.Material?,
	extraRotation: CFrame?
): Part
	local part = Instance.new("Part")
	part.Name = "PartViz"
	part.Size = size
	part.Color = color
	part.Material = material or Enum.Material.Metal
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth
	part.Massless = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.CFrame = chassis.CFrame * CFrame.new(pos) * (extraRotation or CFrame.new())
	part.Parent = model
	local weld = Instance.new("WeldConstraint")
	weld.Part0 = chassis
	weld.Part1 = part
	weld.Parent = part
	return part
end

-- bodyKind comes from Config/Vehicles ("pickup", "tow", "flatbed", "crawler").
function PartVisuals.build(model: Model, bodyKind: string, fitted: { [string]: Parts.Part })
	local chassis = model.PrimaryPart
	if not chassis then
		return
	end
	for _, child in model:GetChildren() do
		if child.Name == "PartViz" then
			child:Destroy()
		end
	end
	local halfWidth = (if bodyKind == "crawler" then 4.4 else 6) / 2
	local bedLength = if bodyKind == "flatbed" then 7.5 else 5.5
	local bedZ = if bodyKind == "flatbed" then 2.25 else 3

	-- Tires: tint the four wheels, and mud flaps for the mud tires.
	local tires = fitted.tires.id
	for _, wheelName in { "RearWheel-1", "RearWheel1", "FrontWheel-1", "FrontWheel1" } do
		local wheel = model:FindFirstChild(wheelName)
		if wheel and wheel:IsA("BasePart") then
			wheel.Color = WHEEL_TINT[tires] or WHEEL_TINT.StreetTires
		end
	end
	if tires == "MudTires" or tires == "MonsterTires" then
		for _, side in { -1, 1 } do
			add(
				model,
				chassis,
				Vector3.new(0.15, 1.4, 1.3),
				Vector3.new(side * (halfWidth + 0.9), -0.5, 5.5),
				BLACK
			)
		end
	end

	-- Engine: exhaust stacks behind the cab, and a hood scoop for the turbo.
	local engine = fitted.engine.id
	if engine == "TunedEngine" or engine == "TurboEngine" or engine == "ApexEngine" then
		local sides = if engine == "TunedEngine" then { 1 } else { -1, 1 }
		for _, side in sides do
			add(
				model,
				chassis,
				Vector3.new(0.35, 2.6, 0.35),
				Vector3.new(side * (halfWidth - 0.5), 2.4, 0.1),
				CHROME
			)
		end
	end
	if engine == "TurboEngine" then
		add(
			model,
			chassis,
			Vector3.new(1.4, 0.45, 1.5),
			Vector3.new(0, 4.2, -5.0),
			Color3.fromRGB(150, 30, 30)
		)
	end

	-- Bed: raised side rails, and a tailgate bar for the heavy bed.
	local bed = fitted.bed.id
	if bed == "HaulerBed" or bed == "HeavyBed" then
		local railHeight = if bed == "HeavyBed" then 2.4 else 1.5
		for _, side in { -1, 1 } do
			add(
				model,
				chassis,
				Vector3.new(0.25, railHeight, bedLength),
				Vector3.new(side * (halfWidth - 0.1), 1.1 + railHeight / 2, bedZ),
				STEEL
			)
		end
	end
	if bed == "HeavyBed" then
		add(
			model,
			chassis,
			Vector3.new(halfWidth * 2 - 0.2, 0.5, 0.3),
			Vector3.new(0, 2.2, bedZ + bedLength / 2),
			STEEL
		)
	end

	-- Bumper: a bull bar, or a heavier winch bumper with a drum.
	local bumper = fitted.bumper.id
	if bumper == "BullBar" then
		add(
			model,
			chassis,
			Vector3.new(halfWidth * 2 - 0.8, 0.5, 0.4),
			Vector3.new(0, 1.3, -6.3),
			BLACK
		)
		for _, side in { -1, 1 } do
			add(
				model,
				chassis,
				Vector3.new(0.4, 1.8, 0.4),
				Vector3.new(side * 1.6, 1.4, -6.3),
				BLACK
			)
		end
	elseif bumper == "WinchBumper" then
		add(
			model,
			chassis,
			Vector3.new(halfWidth * 2 - 0.4, 0.9, 0.7),
			Vector3.new(0, 0.9, -6.4),
			Color3.fromRGB(190, 110, 25)
		)
		add(model, chassis, Vector3.new(1.4, 0.6, 0.6), Vector3.new(0, 1.0, -7.0), AMBER)
	end

	-- Roof: a rack with a spare tire, or a light bar.
	local rack = fitted.rack.id
	if rack == "RoofRack" then
		for _, side in { -1, 1 } do
			add(model, chassis, Vector3.new(0.2, 0.2, 3.6), Vector3.new(side * 1.5, 4.3, -3), STEEL)
		end
		add(
			model,
			chassis,
			Vector3.new(0.5, 1.6, 1.6),
			Vector3.new(0, 4.75, -3),
			Color3.fromRGB(25, 25, 25),
			Enum.Material.Rubber,
			CFrame.Angles(0, 0, math.rad(90))
		)
	elseif rack == "LightBar" then
		add(model, chassis, Vector3.new(3.4, 0.35, 0.5), Vector3.new(0, 4.2, -1.2), BLACK)
		for i = -1, 1 do
			add(
				model,
				chassis,
				Vector3.new(0.8, 0.3, 0.4),
				Vector3.new(i * 1.1, 4.5, -1.2),
				AMBER,
				Enum.Material.Neon
			)
		end
	end
end

return PartVisuals
