# MVP Implementation Breakdown

Goal: prove the loop is fun for repeated sessions before building the large world.
Items follow MASTER_PLAN section 17. Status: `todo` unless noted.

| # | Milestone | Acceptance test | Status |
|---|-----------|-----------------|--------|
| 1 | Persistence | Join, earn money, leave, rejoin: money and inventory identical. Failed DataStore read never overwrites save. Two servers cannot both own a profile. | in-memory fallback verified in Studio (2026-11-30); real DataStore untested |
| 2 | Salvage objects | 3 object types dismantle in stages, visible state change, rewards land in inventory, respawn on timer. Out-of-range requests rejected. | dismantle + rewards + visual state + respawn timer (120s crate) + out-of-range rejection verified in Studio solo tests; 4 car wrecks and the Cargo Spill event crates added |
| 3 | Local scrap buyer | Interact to sell inventory; money updates server-side; client cannot set prices. | sell-all verified in Studio solo playtest (100 -> 129 coins) |
| 4 | Starter pickup + trailer | Drive on PC, controller, mobile. Trailer hitches and follows. Test with 4 players. | pickup: drives + steers in solo Studio test (PC keyboard). trailer hitch tracks the truck (forward, reverse, turning) in solo Studio test. CargoService load/unload with range and weight checks verified in solo Studio test. Controller, mobile, multi-player: todo |
| 5 | Cargo loading | Snap-place crates on bed; cargo weight affects handling; disconnect mid-haul loses nothing valid. | bulk cargo (not physical crates) with server weight/range checks + carry limit verified in solo Studio test; handling effect, crate snapping, mid-haul disconnect: todo |
| 6 | Player yard | Each player gets a plot, persists layout, grid-snap placement validated on server. | plot claim, grid placement validation (overlap, bounds, ownership), placed machines processing, pick-up verified in solo Studio test; rebuild-from-save needs a published place; ghost/UI only visually checked at HUD level, not driven by mouse |
| 7 | Sorting conveyor + metal press | Scrap in → bundles out, server-timed, animated, premium over raw sale. | logic verified in Studio solo playtest (gray-box stations, no animation yet): 20 scrap + 8 steel + 8 copper -> 6 bundles sold for 198; needs animation, physical input/output areas, persisted jobs |
| 8 | Equipment shop | Data-driven catalog; purchase is atomic; unlocks persist. | shop menu + purchase + locked-tier + insufficient-input messages verified in Studio solo playtest; persistence untested |
| 9 | Multiplayer test | 2–4 players, friend helps load cargo, reward split transparent. | todo |
| 10 | Retention playtest | Run the 30-minute pacing script with new players; record where they stall. | todo |

## Technical risks to prototype first

1. Vehicle + trailer replication and network ownership.
2. Mobile performance with cargo and machines in view.
3. DataStore session locking under rapid server hops.

## Next design work (from master plan section 21)

World layout, shop catalog, secrets, event rules, economy balancing, permissions, schema.
