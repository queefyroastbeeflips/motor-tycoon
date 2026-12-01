--!strict
-- Hidden barn and classic car restoration (docs/PLANNER.md item 4). Numbers are test values.
-- Candidate spots are about 280 studs out, clear of the yards (z -160..-240, x -130..144), the mud
-- patches (Config/Terrain), the event sites (+-110, -70) and the salvage rings (radius <= 105).

local Barn = {}

Barn.SPOTS = {
	Vector3.new(214, 0, 180), -- south-east
	Vector3.new(-263, 0, 96), -- west
	Vector3.new(49, 0, -276), -- north
}

Barn.DISCOVER_RADIUS = 15
Barn.DISCOVERY_REWARD = 250 -- once per player, saved as discoveries.barn_found
Barn.SELL_PRICE = 2500
Barn.COOLDOWN_SECONDS = 24 * 60 * 60 -- one finished classic per player per day

-- Restoration stages in order. Materials come from the player's inventory.
Barn.STAGES = {
	{ SteelSheet = 20 },
	{ CopperWire = 12, MixedScrap = 30 },
	{ SteelBundle = 4 },
}

return Barn
