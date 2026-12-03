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
	{
		id = "CrusherQuarry",
		kind = "region",
		regionId = "CrusherQuarry",
		look = {
			density = 0.4,
			haze = 1.4,
			fogColor = Color3.fromRGB(196, 184, 160),
			brightness = -0.01,
			contrast = 0.08,
			saturation = -0.06,
			tint = Color3.fromRGB(246, 236, 220),
		},
	},
	{
		id = "OldSmokey",
		kind = "region",
		regionId = "OldSmokey",
		look = {
			density = 0.5,
			haze = 2.2,
			fogColor = Color3.fromRGB(150, 110, 90),
			brightness = -0.03,
			contrast = 0.12,
			saturation = 0.02,
			tint = Color3.fromRGB(255, 222, 200),
		},
	},
	{
		id = "Dustbowl",
		kind = "region",
		regionId = "Dustbowl",
		look = {
			density = 0.45,
			haze = 1.8,
			fogColor = Color3.fromRGB(216, 190, 140),
			brightness = 0.01,
			contrast = 0.06,
			saturation = -0.04,
			tint = Color3.fromRGB(255, 238, 210),
		},
	},
	{
		id = "Bogwater",
		kind = "region",
		regionId = "Bogwater",
		look = {
			density = 0.55,
			haze = 1.6,
			fogColor = Color3.fromRGB(130, 152, 126),
			brightness = -0.03,
			contrast = 0.04,
			saturation = -0.06,
			tint = Color3.fromRGB(216, 236, 216),
		},
	},
	{
		id = "WhiteoutValley",
		kind = "region",
		regionId = "WhiteoutValley",
		look = {
			density = 0.6,
			haze = 2.4,
			fogColor = Color3.fromRGB(232, 238, 246),
			brightness = 0.04,
			contrast = 0.02,
			saturation = -0.12,
			tint = Color3.fromRGB(236, 244, 255),
		},
	},
} :: { Zone }

return RegionAtmosphere
