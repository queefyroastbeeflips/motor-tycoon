# Build queue v2 (planner, 2026-12-03). Start ONLY after Gates 1 to 3 in READY_TO_RELEASE.md are green.
Owner approved direction: main loop "cars are the trees" with sources, rarity and routes (docs/DESIGN/*, docs/MONEY_AND_FUN.md). Everything behind Flags (physicalParts, partRarity, build, restore). Each item is small (about a day), has acceptance, ends with a HANDOFF entry marked VERIFIED or NOT verified.

| # | Item | Depends | Acceptance (short) |
|---|---|---|---|
| V2-0 | Config/PartCatalog, rarity and condition pure functions, unit tests | none | 100k rolls match the table, seeded repeatable |
| V2-1 | Roll rarity and condition inside SalvageService, still pays as numbers, logs part_spawned | V2-0 | EV per sedan within 20 percent of old pay, Ledger quiet |
| V2-2 | Route panel (read-only) and nameplates | V2-1 | shows Sell/Refine/Needed for, matches server values |
| V2-3 | Physical part spawn, carry, drop, caps, despawn | V2-1 | no dupes in 30 strips, spam test, 20 parts 60 fps |
| V2-4 | Bed slots, load, Sell Pad, tally | V2-3 | bed total equals sale total, restart returns Stash |
| V2-5 | Stash save and Lost and Found, DataService migration | V2-3 | old save loads whole, Gate 1 checks still pass |
| V2-6 | Car Crusher and cubes | V2-4 | strip first rule, cube values by class |
| V2-7 | Shredder and refine route, rare warning | V2-4 | refine pays by yields, rare confirm |
| V2-8 | PP plot permissions (visitor, whitelist, blacklist) | none | 100 percent of interactions checked, see MONEY_AND_FUN PP |
| V2-9 | Workshop and BUILD pieces (400 cap) | V2-4, V2-8 | 400 piece plot loads in 3 s, saves under 5 KB |
| V2-10 | Restoration Bench | V2-5 | formula in ROUTES doc, cancel returns parts |
| V2-11 | UPGRADE recipes | V2-5 | rare parts open recipes, consumed once |
| V2-12 | WN winch and Recovery Dispatch | V2-8 | solo mud escape under 30 s, no launch over 60 studs |
| V2-13 | MV1 sprint and stamina | none | server speed cap, works on phone and pad |
| V2-14 | Wreck classes beyond Sedan (Compact, SUV, Van, Pickup, Bus, Classic, Industrial) | V2-3 | each class has parts and values from PARTS doc |
| V2-15 | Barn finds and keys rework with rarity | V2-14 | D table, once per respawn window |
| V2-16 | Telemetry and balance pass | all | coins per minute within 2x per loop |

## Rules for every item
No Toolbox scripts, every prompt through RateLimit.connectPrompt, every remote validated, amounts computed on the server, Ledger entries, QA checklist lines added, stylua and selene clean, a flag to switch it off, HANDOFF entry says VERIFIED or NOT verified honestly.
## Mesh needs (planner can make them)
Part meshes (door, hood, engine block, wheel set, seats, glass, trim, frame) as simple 100 to 300 triangle shapes from tools/make_tow_truck_mesh.py style generators or plain Parts first. Ask the planner for any mesh; ids go in docs/CONTENT/VEHICLE_MESHES.md.

## Cars and garage items (docs/DESIGN/CARS_AND_GARAGE.md), after V2-5
| # | Item | Acceptance (short) |
|---|---|---|
| C-1 | towRating, tow classes and handling fields in Config/Vehicles, TowService and hitch checks, one test Hatchback | an under-rated vehicle is refused, at-rating is slower, cargo and speed trade off as in the table |
| C-2 | Car body mesh on the chassis plus paint finish | recolours, falls back if mesh fails to load |
| C-3 | Dealer and customisation panel (wheels, kit, plate through the text filter) | saves per car, 44 px buttons |
| C-4 | Trailers: Enclosed, Flatbed Trailer, Car Hauler, Parts Rack | hitch rules, Car Hauler carries a class 3 wreck without drag, tow class enforced on the server |
| SIDE | Express contracts, time trials, Stunt Park scoring (optional, after everything else) | not needed for release |
| C-5 | Garage slots, paint booth, display pads | 3 slots, rejoin keeps cars and paint |
| C-6 | More cars, RESTORE and barn find links | each class has a handling profile and a quality range |
| P-1 | Plot save hardening: autosave, backups, BindToClose, migration | 400 pieces back exactly, old save loads, failed load never overwrites |

## Pass and dailies (added 2026-12-03, after V2 core and Gates 1-3)
PS-1 Dailies service; PS-2 Pass service; PS-3 Season config, Pass Starter, Season Vehicle; PS-4 Pass and daily UI. Details and acceptance in docs/DESIGN/PASS_AND_DAILIES.md. No pay-to-win, Flags.Pass and Flags.Dailies kill switches, server-day only, idempotent claims, no random paid items.
