--!strict
-- RegionAtmosphere (map lane M7): the colour grade and fog of each place, as data. The client script
-- RegionAtmosphere.client.luau fades between them as the camera moves. Values are deliberately mild: this is a mood,
-- not a filter, and every number is cheap (one Atmosphere, one ColorCorrection, no Bloom, no blur).
-- Zones are checked in order; the first that contains the camera wins; "Open" is the fallback.

export type Look = {
	density: number, -- Atmosphere.Density, 0..1
	haze: number, -- Atmosphere.Haze
	fogColor: Color3, -- Atmosphere.Color
	brightness: number, -- ColorCorrection.Brightness
	contrast: number,
	saturation: number,
	tint: Color3,
}

export type Zone = {
	id: string,
	kind: string, -- "region" (Regions id) or "circle"
	regionId: string?,
	x: number?,
	z: number?,
	radius: number?,
	look: Look,
}

local RegionAtmosphere = {}

RegionAtmosphere.FADE_SECONDS = 2.5
RegionAtmosphere.CHECK_SECONDS = 0.5

RegionAtmosphere.open = {
	density = 0.25,
	haze = 0.4,
	fogColor = Color3.fromRGB(190, 205, 220),
	brightness = 0,
	contrast = 0.04,
	saturation = 0.05,
	tint = Color3.fromRGB(255, 255, 255),
} :: Look

RegionAtmosphere.zones = {
	{
		id = "LakeRust",
		kind = "circle",
		x = -260,
		z = 780,
		radius = 150,
		look = {
			density = 0.42,
			haze = 1.2,
			fogColor = Color3.fromRGB(176, 170, 150),
			brightness = -0.01,
			contrast = 0.02,
			saturation = -0.08,
			tint = Color3.fromRGB(236, 232, 216),
		},
	},
	{
		id = "Westfield",
		kind = "region",
		regionId = "Westfield",
		look = {
			density = 0.22,
			haze = 0.3,
			fogColor = Color3.fromRGB(206, 214, 222),
			brightness = 0.01,
			contrast = 0.05,
			saturation = 0.1,
			tint = Color3.fromRGB(255, 248, 238),
		},
	},
	{
		id = "Ironworks",
		kind = "region",
		regionId = "Ironworks",
		look = {
			density = 0.38,
			haze = 1.6,
			fogColor = Color3.fromRGB(170, 166, 160),
			brightness = -0.02,
			contrast = 0.1,
			saturation = -0.12,
			tint = Color3.fromRGB(240, 232, 224),
		},
	},
	{
		id = "PineRidge",
		kind = "region",
		regionId = "PineRidge",
		look = {
			density = 0.4,
			haze = 0.9,
			fogColor = Color3.fromRGB(160, 184, 176),
			brightness = -0.01,
			contrast = 0.06,
			saturation = 0.04,
			tint = Color3.fromRGB(226, 242, 232),
		},
	},
} :: { Zone }

return RegionAtmosphere
