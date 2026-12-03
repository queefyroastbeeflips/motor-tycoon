# Cool cars, garage and permanent bases (design v2, owner 2026-12-03)
Owner: "cool cars, not just utility vehicles", both worlds (work trucks AND show cars), building your base, and building saves permanently like all other progress.

## 1. Two families of vehicle
| Family | Job | Examples (own designs or CC0 bodies, no real brands) | How you get it |
|---|---|---|---|
| WORK | haul, tow, recover, press | Starter Pickup, Heavy Pickup, Offroad, Tow Truck, Flatbed, Mud Crawler, Forklift (all built) | shop tiers |
| CAR | speed, style, stunts, express jobs, show | Hatchback, Sports Coupe, Muscle, Rally Wagon, Lowrider, Hot Rod, Drift Special, Classic Cruiser, Supercar (tier 3) | Dealer, RESTORE, barn finds, event rewards |
Balance rule: a CAR never out-hauls a WORK truck (small bed, weak towing), and a WORK truck never out-drives a CAR. Each has a lane, so owning both is the game.

## 2. What makes a car "cool" (the implementation)
1. Handling profiles, not new physics: keep the existing chassis, wheels and hinge setup in VehicleService and add Config/Vehicles fields per car: topSpeed, accel, grip, drift (lateral friction curve), mass, suspension height, bodyKind "car". A drift car lowers rear grip, a rally car raises suspension and dirt grip, a muscle car has big accel and loose rear.
2. Bodies: imported MeshPart bodies on the existing chassis (same pattern as the tow truck mesh, Q18). Sources: Quaternius CC0 flat-colour cars (recolourable, check the Aug 2026 licence note in third_party/PROVENANCE.md before shipping) and our own generated bodies. Remove brand names and avoid real-service lookalikes (no cop or taxi).
3. Paint and finish: Config/Paint already stores colours (10, new ones at the end only). Add finish (Gloss, Matte, Metallic, Chrome, Pearl through Material and Reflectance, plan PN). Free and earn-only finishes; paid finish packs only after the Robux gates, cosmetic only, never random.
4. Customisation (per car, saved): paint, finish, wheels (rim styles, colour), body kit (cosmetic parts), spoiler, underglow (night), horn, plate text (Roblox text filter, server side), decals from a fixed safe set. Performance parts are separate (engine, tires, suspension, brakes) with RESTORE and UPGRADE recipes from the ROUTES doc.
5. Sound: engine pitch table per car in Config/Audio (exists for the pickup).
6. Feel: camera FOV rising with speed, tyre smoke on drift, dust on dirt, sparks on scrapes, and a boost meter later. All reduced by the Reduced Motion setting.

## 3. Where cars earn money and fun (so they are not just trophies)
- Express contracts: time-limited deliveries of one or two small parts across the map, paying a premium that needs a fast car (a Hatchback or Coupe beats a pickup, a pickup beats nothing).
- Time trials: checkpoint runs on the LoopHighway and StuntRoad, bronze/silver/gold times, coin and cosmetic rewards, a personal best board (no cap, not farmable beyond the first gold per track per day; repeat runs pay a smaller steady amount).
- Stunt Park scoring: air time, drifts, jumps for points, daily best, rewards.
- Showroom and car meets: park cars on display pads at your plot; visitors can look, like and tip small amounts; a weekly Best Garage board by cars and quality (no pay to win).
- Collections: every class restored once, every colour finish, legendary classic found.
- The Dealer: sells base CARs by tier (tier 1 Hatchback about 2,500, tier 2 Coupe and Muscle about 8,000, tier 3 Supercar about 30,000) so players can always buy their way to a car, while restored and barn-find cars are higher quality and unique looking.

## 4. Garage and plot
- Garage building: a BUILD piece set (garage floor, lift, paint booth, showroom pad). Each plot gets N car slots (start 3, more via expansions) and holds cars in storage between sessions; only one car is out in the world at a time (as today) so performance and exploits stay small.
- Paint booth: choose colour and finish live, preview before paying.
- Saved per car: { id, class, colour, finish, wheels, kit, plate, quality, upgrades }, about 40 bytes, 30 cars about 1.2 KB. Cars are never deletable by other players; PP permissions decide who can drive or touch them.

## 5. Permanent building (saves like all progress)
Everything a player builds is part of their profile and survives rejoin, server restarts and updates.
- Save path: PlayerData.plot.pieces (<= 400 entries, ~10 bytes each) plus PlayerData.plot.cars; written with the same DataService used for money (session lock with wait and retry, built and verified).
- Triggers: autosave every 60 seconds if dirty, immediately after a place or remove burst settles (3 seconds debounce), on player leave, and in BindToClose for every player with a short timeout.
- Safety net: versioned schema number, migration that fills defaults for old saves, and a rolling backup copy (keep the last 3 good snapshots of the plot section under a separate key) so a bug can be rolled back without wiping a base. Never delete a piece on a failed load: if loading fails, retry and show "Restoring your base", do not overwrite with an empty plot.
- Limits that protect saves: 400 pieces, pieces only on the owned plot, a size check before writing (reject saves above the budget, never truncate silently).
- Tests: build 400 pieces, leave, rejoin: all 400 exactly back; kill the server mid-build: at most the last 3 seconds lost; update the game with an old save: loads; two sessions at once cannot both write (lock); permissions and cars survive too.
- Owner guarantee: nothing you build is lost by an update. A migration that cannot load a base stops and reports instead of resetting it.

## 6. Order
After the gates and V2-0 to V2-5: C-1 Config handling profiles on one test car (Hatchback), C-2 body mesh and paint finish, C-3 Dealer and customisation panel, C-4 express contracts and time trial, C-5 garage slots and paint booth, C-6 more cars and the RESTORE links. Each with acceptance tests like docs/BUILD_QUEUE_V2.md.
