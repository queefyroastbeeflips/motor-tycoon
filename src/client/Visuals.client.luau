--!strict
-- Visuals: softer light on this screen only. Subtle sun rays and glow, warmer sunlight and a night that stays
-- readable. Fog and colour grade belong to RegionAtmosphere; the time of day belongs to LightingService.
local GuiService = game:GetService("GuiService")
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Settings = require(
	ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"):WaitForChild("Settings")
)
local Motion = require(script.Parent:WaitForChild("Motion"))

local player: Player? = Players.LocalPlayer

Lighting.Brightness = 2.4
Lighting.GlobalShadows = true
Lighting.ShadowSoftness = 0.25
Lighting.Ambient = Color3.fromRGB(70, 72, 82)
Lighting.OutdoorAmbient = Color3.fromRGB(125, 130, 145)
Lighting.ColorShift_Top = Color3.fromRGB(30, 22, 8)
Lighting.EnvironmentDiffuseScale = 0.5
Lighting.EnvironmentSpecularScale = 0.5

local function effect(
	class: "BloomEffect" | "SunRaysEffect",
	name: string,
	properties: { [string]: number }
): PostEffect?
	if Lighting:FindFirstChildOfClass(class) then
		return nil -- a hand-made look in the place wins
	end
	local made = Instance.new(class)
	made.Name = name
	for key, value in properties do
		(made :: any)[key] = value
	end
	made.Parent = Lighting
	return made :: PostEffect
end

local softGlow = effect("BloomEffect", "SoftGlow", { Intensity = 0.35, Size = 18, Threshold = 1.6 })
local sunShafts = effect("SunRaysEffect", "SunShafts", { Intensity = 0.04, Spread = 0.6 })

local function syncReducedMotion()
	local reduced = Motion.isReduced(player)
	if softGlow then
		softGlow.Enabled = not reduced
	end
	if sunShafts then
		sunShafts.Enabled = not reduced
	end
end

syncReducedMotion()
GuiService:GetPropertyChangedSignal("ReducedMotionEnabled"):Connect(syncReducedMotion)
if player then
	player:GetAttributeChangedSignal(Settings.ATTR .. "reducedMotion"):Connect(syncReducedMotion)
	player:GetAttributeChangedSignal("ReducedMotion"):Connect(syncReducedMotion)
end
