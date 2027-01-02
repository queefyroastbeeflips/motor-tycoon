--!strict
-- RegionAtmosphere (map lane M7): fades the fog and colour grade to the look of whatever place the camera is in.
-- Data is Config/RegionAtmosphere. Creates one Atmosphere and one ColorCorrectionEffect in Lighting on the client
-- (only when none exist, so a hand-made look from the build lane or a designer wins) and tweens them. Two tweens
-- on a half-second check, nothing per frame.

local GuiService = game:GetService("GuiService")
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local shared = ReplicatedStorage:WaitForChild("Shared")
local config = shared:WaitForChild("Config")
local Data = require(config:WaitForChild("RegionAtmosphere") :: ModuleScript) :: any
local Regions = require(config:WaitForChild("Regions") :: ModuleScript) :: any
local Settings = require(
	ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"):WaitForChild("Settings")
) :: any
local Motion = require(script.Parent:WaitForChild("Motion"))
local player = Players.LocalPlayer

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
local currentLook: any = Data.open

local function snapLook(look: any)
	if ownAtmosphere and atmosphere then
		local atmo = atmosphere :: Atmosphere
		Motion.cancel(atmo)
		atmo.Density = look.density
		atmo.Haze = look.haze
		atmo.Color = look.fogColor
	end
	if ownGrade and grade then
		local cc = grade :: ColorCorrectionEffect
		Motion.cancel(cc)
		cc.Brightness = look.brightness
		cc.Contrast = look.contrast
		cc.Saturation = look.saturation
		cc.TintColor = look.tint
	end
end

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
	currentLook = look
	if Motion.isReduced(player) then
		snapLook(look)
		return
	end
	local info = TweenInfo.new(Data.FADE_SECONDS, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut)
	if ownAtmosphere then
		Motion.tween(atmosphere :: Atmosphere, info, {
			Density = look.density,
			Haze = look.haze,
			Color = look.fogColor,
		}, { player = player })
	end
	if ownGrade then
		Motion.tween(grade :: ColorCorrectionEffect, info, {
			Brightness = look.brightness,
			Contrast = look.contrast,
			Saturation = look.saturation,
			TintColor = look.tint,
		}, { player = player })
	end
end

local function onReducedMotionChanged()
	if Motion.isReduced(player) then
		snapLook(currentLook)
	end
end

GuiService:GetPropertyChangedSignal("ReducedMotionEnabled"):Connect(onReducedMotionChanged)
if player then
	player
		:GetAttributeChangedSignal(Settings.ATTR .. "reducedMotion")
		:Connect(onReducedMotionChanged)
	player:GetAttributeChangedSignal("ReducedMotion"):Connect(onReducedMotionChanged)
end

-- Start at the open look instantly, then fade to wherever we are.
snapLook(Data.open)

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
