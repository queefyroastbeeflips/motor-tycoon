--!nonstrict
-- Visuals: softer light on this screen only. Subtle sun rays and glow, warmer sunlight and a night that stays
-- readable. Fog and colour grade belong to RegionAtmosphere; the time of day belongs to LightingService.
local Lighting = game:GetService("Lighting")

Lighting.Brightness = 2.4
Lighting.GlobalShadows = true
Lighting.ShadowSoftness = 0.25
Lighting.Ambient = Color3.fromRGB(70, 72, 82)
Lighting.OutdoorAmbient = Color3.fromRGB(125, 130, 145)
Lighting.ColorShift_Top = Color3.fromRGB(30, 22, 8)
Lighting.EnvironmentDiffuseScale = 0.5
Lighting.EnvironmentSpecularScale = 0.5

local function effect(class: string, name: string, properties)
	if Lighting:FindFirstChildOfClass(class) then
		return -- a hand-made look in the place wins
	end
	local made = Instance.new(class)
	made.Name = name
	for key, value in properties do
		made[key] = value
	end
	made.Parent = Lighting
end

effect("BloomEffect", "SoftGlow", { Intensity = 0.35, Size = 18, Threshold = 1.6 })
effect("SunRaysEffect", "SunShafts", { Intensity = 0.04, Spread = 0.6 })
