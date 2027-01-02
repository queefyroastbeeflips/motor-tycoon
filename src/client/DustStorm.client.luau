--!strict
-- DustStorm (map lane, SEASON1_SPECS S1 "Dust storm weather"): the look of a Dustbowl dust storm. Display only.
-- The contract with the build lane's weather code is one Workspace attribute:
--   Workspace:SetAttribute("DustStorm", true)   (or a number 0..1 for a weaker storm; false/nil = clear)
-- While it is on AND the camera is inside the Dustbowl, the screen takes a sand tint, loses contrast and a stream
-- of wind-blown grit crosses the view. It fades in and out (about 3 seconds), so a storm that starts or ends does
-- not pop. Outside the Dustbowl nothing happens, whatever the attribute says. It adds its own ColorCorrection and a
-- particle part that follows the camera: it never touches the region Atmosphere that RegionAtmosphere tweens.

local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Lighting = game:GetService("Lighting")
local Workspace = game:GetService("Workspace")

local config = ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config")
local Regions = require(config:WaitForChild("Regions") :: ModuleScript) :: any
local Settings = require(
	ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"):WaitForChild("Settings")
) :: any
local Motion = require(script.Parent:WaitForChild("Motion"))
local player = Players.LocalPlayer

local FADE_PER_SECOND = 0.33
local MAX_RATE = 55
local LOW_QUALITY = 4

local function lowGraphics(): boolean
	if player and Settings.get(player, "lowGraphics") == true then
		return true
	end
	local ok, quality = pcall(function()
		return UserSettings():GetService("UserGameSettings").SavedQualityLevel.Value
	end)
	return ok and typeof(quality) == "number" and quality >= 1 and quality <= LOW_QUALITY
end

local dustRegion: any = nil
for _, region in Regions.list do
	if region.id == "Dustbowl" then
		dustRegion = region
	end
end
if not dustRegion then
	return
end

local grade = Instance.new("ColorCorrectionEffect")
grade.Name = "DustStormGrade"
grade.Parent = Lighting

local part = Instance.new("Part")
part.Name = "DustStormEmitterPart"
part.Anchored = true
part.CanCollide = false
part.CanQuery = false
part.CanTouch = false
part.Transparency = 1
part.Size = Vector3.new(90, 30, 90)

local grit = Instance.new("ParticleEmitter")
grit.Name = "Grit"
grit.Rate = 0
grit.Lifetime = NumberRange.new(1.2, 2)
grit.Speed = NumberRange.new(55, 80)
grit.EmissionDirection = Enum.NormalId.Right
grit.SpreadAngle = Vector2.new(8, 8)
grit.Texture = "rbxasset://textures/particles/smoke_main.dds"
grit.Size = NumberSequence.new({
	NumberSequenceKeypoint.new(0, 8),
	NumberSequenceKeypoint.new(1, 16),
})
grit.Transparency = NumberSequence.new({
	NumberSequenceKeypoint.new(0, 1),
	NumberSequenceKeypoint.new(0.2, 0.88),
	NumberSequenceKeypoint.new(0.8, 0.9),
	NumberSequenceKeypoint.new(1, 1),
})
grit.Rotation = NumberRange.new(0, 360)
grit.RotSpeed = NumberRange.new(-20, 20)
grit.Color = ColorSequence.new(Color3.fromRGB(214, 178, 122))
grit.LightEmission = 0.1
grit.Acceleration = Vector3.new(0, -2, 0)
grit.Parent = part
part.Parent = Workspace

local level = 0
local SAND_TINT = Color3.fromRGB(240, 200, 140)

local function syncStormState(dt: number, snapOnRestrictive: boolean)
	local camera = Workspace.CurrentCamera
	if not camera then
		return
	end
	local position = camera.CFrame.Position
	local attribute = Workspace:GetAttribute("DustStorm")
	local want = 0
	if attribute == true then
		want = 1
	elseif typeof(attribute) == "number" then
		want = math.clamp(attribute, 0, 1)
	end
	if want > 0 and not Regions.contains(dustRegion, position.X, position.Z) then
		want = 0
	end
	local reduced = Motion.isReduced(player)
	local isLow = lowGraphics()
	if reduced or snapOnRestrictive then
		level = want
	else
		local step = FADE_PER_SECOND * dt
		if level < want then
			level = math.min(want, level + step)
		elseif level > want then
			level = math.max(want, level - step)
		end
	end
	grade.TintColor = Color3.new(1, 1, 1):Lerp(SAND_TINT, level * 0.55)
	grade.Contrast = -0.18 * level
	grade.Brightness = -0.05 * level
	grade.Saturation = -0.1 * level
	local rateCap = MAX_RATE
	if isLow then
		rateCap *= 0.5
	end
	if reduced then
		rateCap *= 0.55
		grit.RotSpeed = NumberRange.new(0, 0)
	else
		grit.RotSpeed = NumberRange.new(-20, 20)
	end
	grit.Rate = math.min(
		rateCap,
		MAX_RATE * level * (if isLow then 0.5 else 1) * (if reduced then 0.55 else 1)
	)
	-- The streaks start upwind (west) of the camera and blow east.
	part.CFrame = CFrame.new(position + Vector3.new(-45, 6, 0))
end

local function onRestrictiveSettingChanged()
	if Motion.isReduced(player) or lowGraphics() then
		syncStormState(0, true)
	end
end

GuiService:GetPropertyChangedSignal("ReducedMotionEnabled"):Connect(onRestrictiveSettingChanged)
if player then
	player
		:GetAttributeChangedSignal(Settings.ATTR .. "reducedMotion")
		:Connect(onRestrictiveSettingChanged)
	player:GetAttributeChangedSignal("ReducedMotion"):Connect(onRestrictiveSettingChanged)
	player
		:GetAttributeChangedSignal(Settings.ATTR .. "lowGraphics")
		:Connect(onRestrictiveSettingChanged)
end

RunService.RenderStepped:Connect(function(dt: number)
	syncStormState(dt, false)
end)
