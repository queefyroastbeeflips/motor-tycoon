--!strict
-- Arrival (docs/LAUNCH_SPECS.md L10, bible decision 6c): which named place a position is in, for the arrival banner.
-- Regions come from Config/Regions; Lake Rust is a circle in open country (same centre as World/SalvageSpots' lake
-- zone); everywhere else outside a region is open country. Names and taglines live in Config/RegionTaglines.

local Regions = require(script.Parent.Regions)

local Arrival = {}

Arrival.LAKE_X = -260
Arrival.LAKE_Z = 780
Arrival.LAKE_RADIUS = 200
Arrival.TOAST_GAP = 20 -- seconds between the small "you are in ..." toasts on later visits

-- The place id given the region already found at (x, z) (nil outside every region): a Config/Regions id,
-- "LakeRust" or "OpenCountry". Pure, so tests can check it without the map.
function Arrival.placeFor(regionId: string?, x: number, z: number): string
	if regionId then
		return regionId
	end
	local dx, dz = x - Arrival.LAKE_X, z - Arrival.LAKE_Z
	if dx * dx + dz * dz <= Arrival.LAKE_RADIUS * Arrival.LAKE_RADIUS then
		return "LakeRust"
	end
	return "OpenCountry"
end

-- The place id at (x, z).
function Arrival.placeAt(x: number, z: number): string
	local region = Regions.at(x, z)
	return Arrival.placeFor(if region then region.id else nil, x, z)
end

-- The saved discovery key for a first visit.
function Arrival.key(placeId: string): string
	return "visited_" .. placeId
end

return Arrival
