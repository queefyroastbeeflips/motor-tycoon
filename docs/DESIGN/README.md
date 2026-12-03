# Design v2 index (planner, 2026-12-03). Build ONLY after Gates 1 to 3 in docs/READY_TO_RELEASE.md are green.
Owner direction, in order of decisions: main loop "cars are the trees" (physical parts, rarity, many ways to use them), zones from easy to hard each with its own work, cool cars and a big roster, equipment that earns its price, permanent bases, solo-first winch and Lumber Tycoon style plot permissions, processing timers that are never a wall.

| Doc | What it decides |
|---|---|
| docs/MONEY_AND_FUN.md | main loop v2, sources and routes, fun rules, WN winch, PP plot permissions, MV sprint |
| DESIGN/PARTS_AND_RARITY.md | PartDef and PartInstance, 5 rarities with odds, conditions, 8 wreck classes |
| DESIGN/ROUTES_AND_RECIPES.md | sell, refine, crusher, build pieces, restore formula, upgrade recipes |
| DESIGN/PHYSICAL_PARTS_TECH.md | entities, carry, beds, pads, caps, exploits, save schema |
| DESIGN/PROGRESSION_AND_PACING.md | first-hour minute table, tier unlocks, sinks, checks |
| DESIGN/CARS_AND_GARAGE.md | vehicle stat triangle, tow classes, trailers, the chase, garage, permanent saves |
| DESIGN/VEHICLE_ROSTER.md | about 55 vehicles and trailers, release plan, equipment economics and multiplayer safety |
| DESIGN/ZONES_AND_PROCESSING.md | 7 zones, activities per zone, machine timers, click-first controls |
| DESIGN/ECONOMY_V2_CALIBRATION.md | sim results and the recommended config numbers |
| BUILD_QUEUE_V2.md | the ordered work items with acceptance tests (V2-0 to V2-16, C-1 to C-6, P-1) |

## Decisions the owner made
- Cars are the trees; parts are physical; rarity and condition matter; the shell is crushed into a cube.
- Processing is a choice (sell, refine, build, restore, upgrade, contracts, collect) and never required; timers are optional and run while you are away.
- Cool cars have real storage and can tow; trucks keep the extremes; races and deliveries are optional side content.
- Heavy equipment must pay for itself; rent before buying; obstacles are shared on a timer; finds are personal; nobody else can use your vehicles.
- Skid steer is cut (clicks do the job).
- Building saves permanently.
- Winch is solo-first with pay from world sites, no pair caps.
- Plot permissions: Visitor (walks anywhere, no interaction), Whitelisted (full access), Blacklisted (cannot enter).

## Still open (owner)
1. After hour 1: base building or car restoring as the long goal (planner assumes both, restore bigger prize).
2. Building pieces only on your own plot (assumed yes).
3. Which zone first after release: Quarry or Docks.
4. First season focus: cars, work trucks or equipment.
5. Tier 3 threshold 40,000 or 55,000 (sim suggests 55,000).

## Order for the build lane
1. Gates 1 to 3 first (see READY_TO_RELEASE.md). 2. P-1 save hardening and V2-0. 3. Then follow BUILD_QUEUE_V2.md in order, one item per run, each behind a Flag, each ending with a VERIFIED or NOT verified HANDOFF entry.
