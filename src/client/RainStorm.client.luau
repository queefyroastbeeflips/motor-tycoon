--!strict
-- Rain and storm look (C64). Reads Workspace attribute Weather (WeatherService) and the cosmetic numbers in
-- Config/Weather (rain = particle rate, dim = screen darkening). Rain falls from a part that follows the camera; a storm
-- also darkens the screen and flashes lightning now and then. Low graphics halves the rain; reduced motion keeps a
-- gentler rain and no lightning flashes. Display only.
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Lighting = game:GetService("Lighting")
local Workspace = game:GetService("Workspace")

local Weather = require(
	ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"):WaitForChild("Weather")
) :: any
local Settings = require(
	ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"):WaitForChild("Settings")
)
local Motion = require(script.Parent:WaitForChild("Motion"))
local player = Players.LocalPlayer

local FADE_PER_SECOND = 0.4
local LOW_QUALITY = 4 -- saved quality level 1-4 counts as low; 0 is automatic
local MAX_RAIN_RATE = 700

local grade = Instance.new("ColorCorrectionEffect")
grade.Name = "RainStormGrade"
grade.Parent = Lighting

local part = Instance.new("Part")
part.Name = "RainEmitterPart"
part.Anchored = true
part.CanCollide = false
part.CanQuery = false
part.CanTouch = false
part.Transparency = 1
part.Size = Vector3.new(60, 1, 60)

local rain = Instance.new("ParticleEmitter")
rain.Name = "Rain"
rain.Rate = 0
rain.Lifetime = NumberRange.new(1, 1.4)
rain.Speed = NumberRange.new(70, 90)
rain.EmissionDirection = Enum.NormalId.Bottom
rain.SpreadAngle = Vector2.new(4, 4)
rain.Texture = "rbxasset://textures/particles/sparkles_main.dds"
rain.Size = NumberSequence.new(0.25)
rain.Transparency = NumberSequence.new(0.5)
rain.Color = ColorSequence.new(Color3.fromRGB(190, 205, 225))
rain.Parent = part

local level = 0 -- 0..1, eased toward the target so a change of weather does not pop
local nextFlash = os.clock() + 20

local function lowGraphics(): boolean
	if player and Settings.get(player, "lowGraphics") == true then
		return true
	end
	local ok, quality = pcall(function()
		return UserSettings():GetService("UserGameSettings").SavedQualityLevel.Value
	end)
	return ok and typeof(quality) == "number" and quality >= 1 and quality <= LOW_QUALITY
end

local function syncRainState(dt: number, snapOnRestrictive: boolean)
	local id = Workspace:GetAttribute("Weather")
	local state = if typeof(id) == "string" then Weather.STATES[id] else nil
	local target = if state and state.rain > 0 then 1 else 0
	local reduced = Motion.isReduced(player)
	local isLow = lowGraphics()
	if reduced or snapOnRestrictive then
		level = target
	elseif level < target then
		level = math.min(target, level + FADE_PER_SECOND * dt)
	elseif level > target then
		level = math.max(target, level - FADE_PER_SECOND * dt)
	end
	if level <= 0 then
		rain.Rate = 0
		part.Parent = nil
		grade.Brightness = 0
		grade.Saturation = 0
		return
	end
	local shown = state or Weather.STATES.Rain
	local rate = math.min(MAX_RAIN_RATE, shown.rain) * level
	if isLow then
		rate = math.min(MAX_RAIN_RATE * 0.5, rate * 0.5)
	end
	if reduced then
		rate *= 0.6
	end
	rain.Rate = rate
	grade.Brightness = -shown.dim * level
	grade.Saturation = -shown.dim * level
	local camera = Workspace.CurrentCamera
	if camera then
		part.Position = camera.CFrame.Position + Vector3.new(0, 25, 0)
		part.Parent = Workspace
	end
	if id == "Storm" and not reduced and not snapOnRestrictive and os.clock() >= nextFlash then
		nextFlash = os.clock() + 15 + math.random() * 25
		grade.Brightness = 0.25
	end
end

local function onRestrictiveSettingChanged()
	if Motion.isReduced(player) or lowGraphics() then
		syncRainState(0, true)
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
	syncRainState(dt, false)
end)
