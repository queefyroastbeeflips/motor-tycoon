--!strict
-- Terrain: mud patches that slow vehicles according to their offRoad rating.
-- Pure data and math so it can be reasoned about and unit-checked without Studio.

export type MudPatch = { name: string, x: number, z: number, width: number, depth: number }

local Terrain = {}

-- Fraction of top speed a vehicle with offRoad = 0 keeps in mud. offRoad = 1 keeps all of it.
Terrain.MUD_BASE_TRACTION = 0.3

Terrain.mudPatches = {
	{ name = "South Pond", x = 45, z = 120, width = 80, depth = 120 },
	{ name = "West Bog", x = -90, z = 110, width = 90, depth = 100 },
	{ name = "Far Wallow", x = -20, z = 250, width = 100, depth = 90 },
} :: { MudPatch }

-- scale grows each patch around its center (weather); the visual slab uses the same scale.
function Terrain.inMud(x: number, z: number, scale: number?): boolean
	local s = scale or 1
	for _, p in Terrain.mudPatches do
		if math.abs(x - p.x) <= p.width * s / 2 and math.abs(z - p.z) <= p.depth * s / 2 then
			return true
		end
	end
	return false
end

-- Speed multiplier on mud for a vehicle's offRoad rating (0..1).
function Terrain.mudSpeedFactor(offRoad: number): number
	local r = math.clamp(offRoad, 0, 1)
	return Terrain.MUD_BASE_TRACTION + (1 - Terrain.MUD_BASE_TRACTION) * r
end

return Terrain
