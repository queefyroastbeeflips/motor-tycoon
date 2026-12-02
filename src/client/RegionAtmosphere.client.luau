--!strict
-- RegionAtmosphere (map lane M7): fades the fog and colour grade to the look of whatever place the camera is in.
-- Data is Config/RegionAtmosphere. Creates one Atmosphere and one ColorCorrectionEffect in Lighting on the client
-- (only when none exist, so a hand-made look from the build lane or a designer wins) and tweens them. Two tweens
-- on a half-second check, nothing per frame.

local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local shared = ReplicatedStorage:WaitForChild("Shared")
local config = shared:WaitForChild("Config")
local Data = require(config:WaitForChild("RegionAtmosphere") :: ModuleScript) :: any
local Regions = require(config:WaitForChild("Regions") :: ModuleScript) :: any

-- Takes over the Atmosphere and ColorCorrection in Lighting (Studio's template ships an empty Atmosphere, which would
-- otherwise hide the fog), creating them when missing. Both are client-side changes only.
local atmosphere = Lighting:FindFirstChildOfClass("Atmosphere")
local ownAtmosphere = true
if not atmosphere then
	atmosphere = Instance.new("Atmosphere")
	atmosphere.Name = "RegionAtmosphere"
	atmosphere.Parent = Lighting
end
(atmosphere :: Atmosphere).Offset = 0.1
(atmosphere :: Atmosphere).Decay = Color3.fromRGB(150, 160, 175);
(atmosphere :: Atmosphere).Glare = 0
local grade = Lighting:FindFirstChild("RegionGrade")
local ownGrade = true
if not grade then
	grade = Instance.new("ColorCorrectionEffect")
	grade.Name = "RegionGrade"
	grade.Parent = Lighting
end

local current = ""

local function zoneAt(x: number, z: number): (string, any)
	for _, zone in Data.zones do
		if zone.kind == "circle" then
			local dx, dz = x - zone.x, z - zone.z
			if dx * dx + dz * dz <= zone.radius * zone.radius then
				return zone.id, zone.look
			end
		else
			for _, region in Regions.list do
				if region.id == zone.regionId and Regions.contains(region, x, z) then
					return zone.id, zone.look
				end
			end
		end
	end
	return "Open", Data.open
end

local function apply(look: any)
	local info = TweenInfo.new(Data.FADE_SECONDS, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut)
	if ownAtmosphere then
		TweenService:Create(atmosphere :: Atmosphere, info, {
			Density = look.density,
			Haze = look.haze,
			Color = look.fogColor,
		}):Play()
	end
	if ownGrade then
		TweenService:Create(grade :: ColorCorrectionEffect, info, {
			Brightness = look.brightness,
			Contrast = look.contrast,
			Saturation = look.saturation,
			TintColor = look.tint,
		}):Play()
	end
end

-- Start at the open look instantly, then fade to wherever we are.
do
	local open = Data.open
	if ownAtmosphere then
		(atmosphere :: Atmosphere).Density = open.density;
		(atmosphere :: Atmosphere).Haze = open.haze;
		(atmosphere :: Atmosphere).Color = open.fogColor
	end
	if ownGrade then
		(grade :: ColorCorrectionEffect).Brightness = open.brightness;
		(grade :: ColorCorrectionEffect).Contrast = open.contrast;
		(grade :: ColorCorrectionEffect).Saturation = open.saturation;
		(grade :: ColorCorrectionEffect).TintColor = open.tint
	end
end

while true do
	local camera = Workspace.CurrentCamera
	if camera then
		local position = camera.CFrame.Position
		local id, look = zoneAt(position.X, position.Z)
		if id ~= current then
			current = id
			apply(look)
			Workspace:SetAttribute("ClientZone", id)
		end
	end
	task.wait(Data.CHECK_SECONDS)
end
