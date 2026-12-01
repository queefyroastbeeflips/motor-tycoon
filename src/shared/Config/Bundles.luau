--!strict
-- Physical bundles (docs/BUNDLES_DESIGN.md, planner item 11). Finished bundle output from a PLACED
-- machine drops as crates in the owner's yard instead of going straight to the inventory.

local Bundles = {}

Bundles.MATERIALS = { SteelBundle = true, CopperBundle = true } :: { [string]: boolean }
Bundles.CAP = 6 -- uncollected crates per player; extra output waits in a queue
Bundles.TIMEOUT_SECONDS = 600 -- unclaimed crates return to the inventory after this
Bundles.PICKUP_RANGE = 12 -- player must be this close to carry or load a crate
Bundles.TRUCK_RANGE = 20 -- crate must be this close to the player's truck to load it
Bundles.KILL_Y = -50 -- crates that fall below this are returned
-- B v2 hand carry: walk speed drops by weight x this, at most CARRY_MAX_SLOW (fraction of normal speed).
Bundles.CARRY_SLOW_PER_WEIGHT = 0.01
Bundles.CARRY_MAX_SLOW = 0.35
Bundles.MAX_PUSH_SPEED = 8 -- studs/s; a loose crate moving faster is slowed down in the 1 s loop

function Bundles.isPhysical(materialId: string): boolean
	return Bundles.MATERIALS[materialId] == true
end

return Bundles
