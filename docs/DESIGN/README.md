> READ FIRST (2026-12-08): docs/GAME_BIBLE.md is the top plan for every lane (vision, pillars, rules, decisions) and docs/SYSTEMS_SPEC.md says how every system works. Where this file disagrees with the bible, the bible wins.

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
| DESIGN/PASS_AND_DAILIES.md | season pass, dailies, Pass Starter, Season Vehicle, long pacing tiers 0 to 6, zone ladder |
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

- Long goal is all of it: money, base, loot, vehicles. Building pieces only on your own plot. All seven zones open by tier. Slow Lumber Tycoon style build-up (about 40 to 60 hours main ladder, guess). Season pass, daily rewards, free Pass Starter with the pass, Season Vehicle at the end (see PASS_AND_DAILIES.md).

## Still open (owner)
1. Pass price and exact reward list (owner creates the game pass in Creator Hub).
2. Tier 3 at 55,000 (planner recommendation; assumed yes unless told otherwise).
3. Season length and whether the Season Vehicle returns later as a Restore project (planner recommends yes).

## Order for the build lane
1. Gates 1 to 3 first (see READY_TO_RELEASE.md). 2. P-1 save hardening and V2-0. 3. Then follow BUILD_QUEUE_V2.md in order, one item per run, each behind a Flag, each ending with a VERIFIED or NOT verified HANDOFF entry.
