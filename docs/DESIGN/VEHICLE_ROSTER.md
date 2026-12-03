# Vehicle roster: everything that fits (design v2, owner 2026-12-03 "all sorts of vehicles that would fit")
Test values. Stats: Cargo = slots / weight, Tow = towRating 0 to 5 (what it can pull, see CARS_AND_GARAGE.md), Speed = studs/second empty, Off = off-road 0 to 1. Names are generic or our own (no real brands, no police, ambulance, fire or military lookalikes). Existing vehicles keep their current price, speed and cargo.

## Fit test (does a vehicle belong?)
It must do at least one of: haul parts or cargo, tow or move wrecks, reach hard places, move or stack heavy things, dig or clear, or be a cool-car goal for the garage. Not planned for now: aircraft, boats, weapons, emergency-service lookalikes.

## Physics families (decides effort)
| Family | What it needs | Effort |
|---|---|---|
| F4 four-wheel road/truck | the existing chassis in VehicleService with new numbers and bodies | low |
| F6 six-wheel or dually truck | a second rear axle in the chassis builder | medium |
| F2 two-wheel (bike) | new balance physics, not the car chassis | high, later |
| FT tracked | tracks (like Mud Crawler tuned) | medium |
| FA articulated (semi, wheel loader) | hinge between cab and trailer or front/rear frame | high |
| FE equipment (arm, bucket, blade, crane) | an animated arm driven by server-checked input | medium to high |

## Road cars
| Vehicle | Cargo | Tow | Speed | Off | Tier | Notes |
|---|---|---|---|---|---|---|
| Hatchback | 3 / 350 | 1 | 78 | 0.4 | 1 | first car, F4, R (release) |
| Compact Sedan | 3 / 380 | 1 | 72 | 0.3 | 1 | cheap, F4, S1 |
| Family Wagon | 5 / 650 | 2 | 62 | 0.4 | 1 | big car storage, F4, S1 |
| Hot Hatch | 3 / 330 | 1 | 86 | 0.4 | 2 | fast and light, F4, S1 |
| Sports Coupe | 3 / 400 | 2 | 95 | 0.2 | 2 | F4, R |
| Roadster (convertible) | 2 / 220 | 1 | 92 | 0.2 | 2 | looks, open top, F4, S2 |
| Muscle | 3 / 450 | 3 | 82 | 0.3 | 2 | strong puller, F4, R |
| Hot Rod | 2 / 250 | 2 | 88 | 0.3 | 2 | loud, custom look, F4, S1 |
| Lowrider | 3 / 350 | 1 | 66 | 0.1 | 2 | hydraulics look (cosmetic bounce), F4, S1 |
| Drift Special | 2 / 280 | 1 | 90 | 0.2 | 2 | loose rear, F4, S2 |
| Grand Tourer | 5 / 700 | 2 | 90 | 0.3 | 3 | best car storage, F4, S1 |
| Supercar | 4 / 500 | 3 | 110 | 0.25 | 3 | dream car, F4, S1 |
| Hypercar (Legendary) | 3 / 400 | 2 | 125 | 0.25 | 4 | restore or one-off find only, F4, S3 |
| Classic Cruiser | 4 / 550 | 2 | 68 | 0.3 | 3 | barn find, tailfin look, F4, S1 |
| Classic Roadster | 2 / 260 | 1 | 80 | 0.2 | 3 | barn find, F4, S2 |
| Woodie Wagon | 5 / 600 | 2 | 60 | 0.3 | 3 | classic wagon, F4, S2 |

## Off-road and utility light
| Vehicle | Cargo | Tow | Speed | Off | Tier | Notes |
|---|---|---|---|---|---|---|
| Offroad 4x4 (built) | 4 / 700 | 3 | 55 | 0.8 | 1 | |
| Trail Runner (new) | 3 / 450 | 2 | 64 | 0.9 | 2 | light, nimble, F4, S1 |
| Rally Wagon | 4 / 550 | 3 | 70 | 0.8 | 2 | F4, R |
| Dune Buggy | 2 / 200 | 1 | 80 | 0.9 | 2 | open frame, jumps, F4, S1 |
| Quad (ATV) | 1 / 120 | 1 | 60 | 0.85 | 1 | cheap, fits tight spots, F4 small, S1 |
| UTV Side-by-Side | 3 / 400 | 2 | 58 | 0.9 | 2 | two seats, small bed, F4, S1 |
| Golf/Yard Cart | 2 / 150 | 1 | 30 | 0.2 | 0 | slow, safe, helps inside yards, F4 small, S1 |
| Monster Truck (Legendary) | 3 / 500 | 4 | 60 | 1.0 | 4 | crushes small wrecks while driving over them, F4 big wheels, S3 |
| Mud Crawler (built, tracked/crawler) | 5 / 900 | 4 | 38 | 1.0 | 3 | |
| Snow Crawler | 3 / 400 | 3 | 50 | 0.9 | 3 | winter region later, FT, later |

## Work trucks and vans
| Vehicle | Cargo | Tow | Speed | Off | Tier | Notes |
|---|---|---|---|---|---|---|
| Starter Pickup (built) | 4 / 600 | 2 | 55 | 0.4 | 0 | |
| Heavy Pickup (built) | 6 / 1000 | 3 | 52 | 0.5 | 1 | |
| Crew Cab Pickup | 5 / 800 | 3 | 54 | 0.5 | 2 | seats, mid-bed, F4, S1 |
| Cargo Van | 6 / 1100 | 2 | 50 | 0.4 | 2 | enclosed, F4, R |
| Box Truck | 9 / 1700 | 2 | 46 | 0.3 | 2 | enclosed, big, F4 (cab + box), S1 |
| Flatbed (built) | 10 / 2000 | 2 | 42 | 0.4 | 3 | |
| Dually Flatbed | 12 / 2300 | 3 | 40 | 0.4 | 3 | F6, S2 |
| Dump Truck | 12 / 2600 (bulk) | 2 | 40 | 0.4 | 3 | tips bulk metal, cubes and scrap into the yard, F6, S1 |
| Roll-off Truck | 8 / 1800 (bin) | 2 | 42 | 0.3 | 3 | picks up and drops a bin, F6, S2 |
| Tow Truck (built) | 2 / 400 | 5 | 50 | 0.5 | 2 | |
| Rollback Wrecker | 2 / 400 | 4 | 48 | 0.4 | 2 | slides a whole wreck onto its bed, F4, S1 |
| Heavy Wrecker | 3 / 600 | 5 | 42 | 0.4 | 3 | boom and winch, pulls buses, F6, S2 |
| Crane Truck | 4 / 800 | 3 | 38 | 0.3 | 3 | lifts wrecks and heavy parts, FE, S2 |
| Shuttle Bus | 8 / 600 | 2 | 50 | 0.2 | 3 | haul or carry friends, F6, S2 |
| Semi Tractor | 2 / 300 | 5 | 55 | 0.2 | 4 | pulls any trailer, FA, S3 |
| RV / Camper | 6 / 700 | 2 | 45 | 0.3 | 3 | a mobile stash and a respawn point, F4, S2 |

## Heavy equipment (move, clear, dig)
| Vehicle | Cargo | Tow | Speed | Off | Tier | Notes |
|---|---|---|---|---|---|---|
| Forklift (built) | pallets | n/a | 55 | 0.2 | 2 | |
| Skid Steer | 4 / 500 (bucket) | 1 | 28 | 0.6 | 2 | yard mover for parts, FE small, S1 |
| Tractor | 3 / 400 | 4 | 28 | 0.8 | 2 | slow but pulls anything on dirt, F4, S1 |
| Backhoe | 3 / 400 | 2 | 25 | 0.6 | 3 | digs for buried finds (metal detector payoff), FE, S2 |
| Excavator | 4 / 600 | 0 | 12 | 0.7 | 4 | digs big finds, clears rockfall, tracked FE, S3 |
| Bulldozer | 0 | 4 | 20 | 0.9 | 3 | clears fallen trees, rockfall and barricades with the blade (ties to winch clearing), FT, S2 |
| Wheel Loader | 8 / 1500 (bucket) | 2 | 30 | 0.5 | 4 | loads cubes and bulk fast, FA, S3 |
| Magnet Crane (yard, not driven) | n/a | n/a | n/a | n/a | 3 | built from the Upgrade recipe |

## Two-wheel (later, needs new physics)
Dirt Bike (1 / 80, tow 0, speed 70, off 0.8, tier 2), Motorbike (1 / 100, speed 100, tier 2), Delivery Scooter (1 / 120, speed 40, tier 0). All F2, season 3 or later. Cargo is a rack for one part.

## Trailers (tow class needed in the CARS doc)
Utility (built, needs 1), Parts Rack (1), Enclosed (2), Flatbed Trailer (3), Car Hauler (3), Dump Trailer (3), Lowboy (4, carries heavy equipment like a dozer), Camper Trailer (2, a stash and respawn point), Roll-off Bin (2).

## Release plan (counts)
- Release (R): 12 vehicles = built 7 (Starter Pickup, Heavy Pickup, Offroad, Tow Truck, Flatbed, Mud Crawler, Forklift) + Hatchback, Sports Coupe, Muscle, Cargo Van, Rally Wagon.
- Season 1 (S1): about 13 more to reach about 25: Compact Sedan, Family Wagon, Hot Hatch, Hot Rod, Lowrider, Grand Tourer, Supercar, Classic Cruiser, Trail Runner, Dune Buggy, Quad, UTV, Yard Cart, Crew Cab, Box Truck, Dump Truck, Rollback Wrecker, Skid Steer, Tractor (pick about 13 by playtest).
- Season 2: Roadster, Drift Special, Woodie Wagon, Dually Flatbed, Roll-off, Heavy Wrecker, Crane Truck, Shuttle Bus, RV, Backhoe, Bulldozer, Classic Roadster.
- Season 3 and later: Semi, Wheel Loader, Excavator, Monster Truck, Hypercar, Snow Crawler, bikes, Lowboy.
All new vehicles ship as free updates found, restored or bought, never random paid.

## Meshes and the generator
F4 cars: Quaternius CC0 flat-colour bodies (check the Aug 2026 licence note first) or our generated bodies. Trucks, equipment, trailers: our generators (tools/make_tow_truck_mesh.py style; planner can make them), 1.5k to 5k triangles hero, under 1.5k traffic and wrecks. Wrecks of every class also use these shapes in a crushed, rusted look (Config mutations apply).

## Fun hooks per family
Cars: customise and collect. Off-road: reach new places. Work trucks: haul more or pull more. Heavy equipment: clears the map and digs finds, so it opens content, not just stats. Campers: a base on wheels. Bikes: fun and shortcuts.

## Heavy equipment: cost, usefulness and multiplayer safety (owner 2026-12-03)
Owner: nobody wants to pay a lot for a bulldozer that only digs buried finds. And it is multiplayer: players who do not own the equipment must not be able to abuse it (or the owner's work). Rules below replace any earlier idea that equipment is just an expensive unlock.

### 1. Make it worth the price (usefulness)
- Every heavy vehicle must pay for itself in the main loop, not only in side content. Target payback: the owner earns the price back in about 30 to 40 minutes of using it for its job. Buried finds are a bonus, never the reason to buy.
- Real jobs for each (all server checked, pay from world sites with respawn timers, no pair caps):
  | Vehicle | Main use (income) | Bonus |
  |---|---|---|
  | Skid Steer | moves parts and cubes around the yard, clears yard junk, loads trailers fast (saves minutes every run) | yard tidy |
  | Tractor | pulls heavy trailers and stuck trucks on dirt | fields |
  | Bulldozer | Site Clearing jobs (rockfall, fallen trees, barricades) that open wreck clusters and shortcuts, pushes a pile of shells to the Crusher | permanent personal progress |
  | Backhoe | digs junk piles for bulk scrap and buried finds | finds |
  | Excavator | digs big pits, loads Dump Trucks | big finds |
  | Wheel Loader | loads Dump Trucks and Cube stacks in one scoop, big yard throughput | speed |
- Prices stay modest (test values): Skid Steer 1,800, Tractor 2,200, Bulldozer 6,500, Backhoe 8,000, Excavator 20,000, Wheel Loader 22,000. They sit a tier BELOW the matching income they unlock.

### 2. Rent instead of buy (so nobody is forced to commit)
- Rental Depot (town and yard office): rent any equipment for 15 minutes at about 10 percent of its price (Bulldozer 650, Backhoe 800, Excavator 2,000). Timer shown, equipment returns itself when the time ends or you leave it for 2 minutes. Rentals never count as ownership and cannot be sold or given.
- Buying gives: no time limit, a discount on upgrades, the Garage slot, and use in your own yard whenever you want. Renting lets anyone try the content for the price of a short job. Owner can also whitelist friends to use theirs (PP).

### 3. Make world work fair for everybody (no free riders, no abuse)
- World obstacles are not permanent for the whole server. Each Clearable site (rockfall, fallen tree, barricade) is a timed world site: when someone clears it, it is open for 20 minutes for everyone, then it respawns (as salvage already does). No one gets locked out by another player's choices, and no one profits forever from one purchase.
- The clearer is paid and gets personal progress (Pathfinder title, Recovery Log entry, shortcut unlock saved on THEIR profile for the map screen). Others who use the open path get nothing extra and take nothing away.
- Dig sites and buried finds are PERSONAL: each player has their own buried finds near the metal detector hit, instanced on the server (other players do not see or dig them). Digging uses a timer and a server-rolled result, rate limited, and a site refills after its respawn timer. Nobody steals your find.
- Cleared clusters hold finite loot (shared), so many players can use the open path but cannot farm it forever.

### 4. Abuse list (server enforced) for ALL driven vehicles and equipment
| Abuse | Defense |
|---|---|
| Taking someone's vehicle or equipment | PP permissions: only owner and whitelist can drive or hook; rentals bound to the renter |
| Bulldozing another player's plot, build or vehicle | blades and buckets only affect parts tagged Clearable; builds, vehicles and players are never damaged by them |
| Pushing or flinging players with heavy equipment | players collide softly (no launch impulse above a cap), equipment speed limits in town and yards, no damage |
| Blocking roads or the yard with parked equipment | auto-despawn when abandoned 2 minutes, cannot be driven onto another player's plot (blacklist rule, visitors cannot hook) |
| Spamming dig and clear prompts | RateLimit.connectPrompt, server timers, finite sites |
| Duplicating rewards by swapping drivers | reward goes to the player whose input completed the job, tracked on the server; shared jobs split by contribution |
| Renting forever with relogs | rental timer is server side and saved with the profile; leaving does not refund |
| Exploit by pulling vehicles through obstacles | server-validated obstacle states, winch and blade forces capped |
| Grief by griefing a stuck visitor | no player-to-player damage; winch only on your own or whitelisted vehicles |

### 5. Acceptance
- A player who owns nothing can rent a Bulldozer, clear a rockfall and be paid, in under 10 minutes of play, and another player can walk the opened road without paying.
- A second player cannot drive the owner's Bulldozer unless whitelisted; a rental cannot be driven by anyone else.
- A bulldozer pushing a player or another player's build does nothing harmful in 20 trials.
- 100 clears by two players never produce more than the documented pay, a site respawns on its timer, and Ledger stays quiet.
- Buried finds are visible and diggable only by their owner.
