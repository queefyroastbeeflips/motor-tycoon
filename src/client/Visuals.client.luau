--!strict
-- Visuals: Crisp daylight/nighttime lighting polish for Motor Tycoon's low-poly world.
-- Enhances metallic sheen on yard machines/vehicles, gives WarmLamp/ScreenGlow/AmberGlow neon accents
-- a clean bloom without washing out the sky, and preserves hand-made effects if present in the place.
-- Fog and colour grade belong to RegionAtmosphere; time of day belongs to LightingService.

local Lighting = game:GetService("Lighting")

Lighting.Brightness = 2.55
Lighting.GlobalShadows = true
Lighting.ShadowSoftness = 0.22
Lighting.Ambient = Color3.fromRGB(72, 76, 88)
Lighting.OutdoorAmbient = Color3.fromRGB(128, 134, 150)
Lighting.ColorShift_Top = Color3.fromRGB(36, 26, 12)
Lighting.ColorShift_Bottom = Color3.fromRGB(16, 20, 28)
Lighting.EnvironmentDiffuseScale = 0.72
Lighting.EnvironmentSpecularScale = 0.78

local function ensureBloom()
	local existing = Lighting:FindFirstChildOfClass("BloomEffect")
	if existing then
		if existing.Intensity > 0.01 then
			return -- preserve hand-tuned bloom in the place
		end
		existing.Enabled = true
		existing.Intensity = 0.42
		existing.Size = 22
		existing.Threshold = 1.3
		return
	end
	local bloom = Instance.new("BloomEffect")
	bloom.Name = "SoftGlow"
	bloom.Intensity = 0.42
	bloom.Size = 22
	bloom.Threshold = 1.3
	bloom.Parent = Lighting
end

local function ensureSunRays()
	if Lighting:FindFirstChildOfClass("SunRaysEffect") then
		return
	end
	local rays = Instance.new("SunRaysEffect")
	rays.Name = "SunShafts"
	rays.Intensity = 0.055
	rays.Spread = 0.65
	rays.Parent = Lighting
end

ensureBloom()
ensureSunRays()
