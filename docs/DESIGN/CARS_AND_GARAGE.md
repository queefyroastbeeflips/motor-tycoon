# Cool cars, garage and permanent bases (design v2, owner 2026-12-03)
Owner: "cool cars, not just utility vehicles", both worlds (work trucks AND show cars), building your base, and building saves permanently like all other progress.

## 1. Two families of vehicle
| Family | Job | Examples (own designs or CC0 bodies, no real brands) | How you get it |
|---|---|---|---|
| WORK | haul, tow, recover, press | Starter Pickup, Heavy Pickup, Offroad, Tow Truck, Flatbed, Mud Crawler, Forklift (all built) | shop tiers |
| CAR | speed, style, stunts, express jobs, show | Hatchback, Sports Coupe, Muscle, Rally Wagon, Lowrider, Hot Rod, Drift Special, Classic Cruiser, Supercar (tier 3) | Dealer, RESTORE, barn finds, event rewards |
Balance rule: no vehicle is best at cargo, towing and speed together (section 3). Cars are fast, trucks hold and pull more, and some cars (Muscle, Rally Wagon) pull well.

## 2. What makes a car "cool" (the implementation)
1. Handling profiles, not new physics: keep the existing chassis, wheels and hinge setup in VehicleService and add Config/Vehicles fields per car: topSpeed, accel, grip, drift (lateral friction curve), mass, suspension height, bodyKind "car". A drift car lowers rear grip, a rally car raises suspension and dirt grip, a muscle car has big accel and loose rear.
2. Bodies: imported MeshPart bodies on the existing chassis (same pattern as the tow truck mesh, Q18). Sources: Quaternius CC0 flat-colour cars (recolourable, check the Aug 2026 licence note in third_party/PROVENANCE.md before shipping) and our own generated bodies. Remove brand names and avoid real-service lookalikes (no cop or taxi).
3. Paint and finish: Config/Paint already stores colours (10, new ones at the end only). Add finish (Gloss, Matte, Metallic, Chrome, Pearl through Material and Reflectance, plan PN). Free and earn-only finishes; paid finish packs only after the Robux gates, cosmetic only, never random.
4. Customisation (per car, saved): paint, finish, wheels (rim styles, colour), body kit (cosmetic parts), spoiler, underglow (night), horn, plate text (Roblox text filter, server side), decals from a fixed safe set. Performance parts are separate (engine, tires, suspension, brakes) with RESTORE and UPGRADE recipes from the ROUTES doc.
5. Sound: engine pitch table per car in Config/Audio (exists for the pickup).
6. Feel: camera FOV rising with speed, tyre smoke on drift, dust on dirt, sparks on scrapes, and a boost meter later. All reduced by the Reduced Motion setting.

## 3. Every vehicle has a job in the MAIN loop (owner rethink 2026-12-03)
Owner: races and deliveries are too much, keep them as a side thing if at all. What matters is that cars and utility vehicles make sense for hauling, towing and pulling trailers: some pull better, some hold more, and the trade-off is the fun.

### The stat triangle (all server side, all in Config/Vehicles)
- CARGO: cargoSlots and maxCargoWeight (exist). How much you can carry per trip.
- TOW: new field towRating 0 to 5. How big a trailer or wreck you can pull.
- SPEED and HANDLING: topSpeed (exists), new handling fields. How many trips per minute, and how well you take corners and dirt (offRoad exists).
Rule: no vehicle is best at all three. Strong in one, fair in one, weak in one.

### Tow classes (what you pull)
Loads have a tow class: Utility Trailer 1, Compact wreck 1, Sedan wreck 2, Classic 2, SUV 3, Van 3, Pickup 3, Flatbed Trailer 3, Industrial 4, Bus 5. If the load class is above the vehicle's towRating the hook prompt says "Needs a stronger tow vehicle" and refuses. At the rating the vehicle is slow and struggles on hills (speed x0.65); below it the existing TowLoad slowdown applies. Server checked in TowService and the trailer hitch code.

### Vehicle roles (test values; existing vehicles keep their current price and speed, new fields added)
| Vehicle | Cargo (slots / weight) | Tow | Speed | Off-road | Role |
|---|---|---|---|---|---|
| Starter Pickup (built) | 4 / 600 | 2 | 55 | 0.4 | balanced starter |
| Heavy Pickup (built) | 6 / 1000 | 3 | 52 | 0.5 | solid hauler |
| Offroad 4x4 (built) | 4 / 700 | 3 | 55 | 0.8 | gets to hard places |
| Tow Truck (built) | 2 / 400 | 5 | 50 | 0.5 | pulls any wreck, small bed |
| Flatbed (built) | 10 / 2000 | 2 | 42 | 0.4 | max storage, slow |
| Mud Crawler (built) | 5 / 900 | 4 | 38 | 1.0 | mud and ravines |
| Cargo Van (new, tier 2) | 6 / 1100 | 2 | 50 | 0.4 | big enclosed storage, parts never fall off |
| Hatchback (new, tier 1) | 3 / 350 | 1 | 78 | 0.4 | fast, handy, light trailer |
| Sports Coupe (new, tier 2) | 3 / 400 | 2 | 95 | 0.2 | fast with a usable trunk, pulls light loads |
| Muscle (new, tier 2) | 3 / 450 | 3 | 82 | 0.3 | fast AND strong puller, poor on dirt |
| Rally Wagon (new, tier 2) | 4 / 550 | 3 | 70 | 0.8 | fast on dirt, pulls trailers off-road |
| Grand Tourer (new, tier 3) | 5 / 700 | 2 | 90 | 0.3 | comfortable long-haul car, best car storage |
| Supercar (new, tier 3) | 4 / 500 | 3 | 110 | 0.25 | the dream car: fastest, real storage, can pull, costly to buy and to build |
Cool cars are real work vehicles (owner 2026-12-03: sports and super cars have decent storage and can tow). They stay behind the trucks in the extremes only: a Flatbed still holds 2,000 and a Tow Truck still pulls a bus, while the cars win on speed, handling and dirt. The best vehicle depends on the job and the wreck, which is the point.

### Trailers (they matter more now)
| Trailer | Cargo | Needs tow | Notes |
|---|---|---|---|
| Utility Trailer (built) | 6 / 700 | 1 | the starter trailer |
| Enclosed Trailer (new) | 8 / 900 | 2 | cargo never falls off in a crash |
| Flatbed Trailer (new) | 10 / 1500 | 3 | big loads, slow turning |
| Car Hauler (new) | 1 whole wreck up to class 3 on its deck | 3 | faster than dragging a wreck on a rope, no drag slowdown, fits a Muscle or a Pickup |
| Parts Rack (new) | 12 small parts | 1 | many small things, a Hatchback can pull it |
Hitch rules: one trailer at a time, jackknife and sway only when overloaded (never random), unhook anywhere, trailers can be locked and shared by PP permissions like vehicles.

### How a player chooses
- Near roadside Compact and Sedan wrecks: a fast car with a Parts Rack or the light Hatchback makes more trips per minute.
- A Bus or Classic: Tow Truck or Car Hauler with a Muscle.
- Ravine or ledge wreck: Offroad or Mud Crawler with the winch.
- Bulk metal to the yard: Flatbed or Van.
This is also why a player owns several vehicles: the garage slots matter, and money has a purpose in every tier.

### The chase: work towards nice cars (owner 2026-12-03)
The long-term goal for many players is a big, cool garage. It must feel like progress, not a shop menu.
- Selection: a wide roster in families (Economy, Hot Hatch, Coupe, Muscle, Rally, Offroad, Lowrider, Hot Rod, Grand Tourer, Supercar, Classics, Legendary one-offs). Target about 12 cars at release, about 25 within the first season, more added later as free updates (finds and events), never as a paywall.
- Four ways in, so every playstyle gets there: BUY at the Dealer (tier-gated, big prices), RESTORE (Frames and parts from wrecks, quality 1 to 5 stars), FIND (barn finds and locked garages, Classic and Legendary cars with a Rare+ floor), EARN (event and milestone cars, titles).
- Upgrade ladder (per car, saved, built from coins plus parts, see ROUTES doc recipes):
  | Upgrade | Effect | Needs |
  |---|---|---|
  | Engine Stage 1, 2, 3 | +8, +16, +25 percent speed and acceleration | Stage 2 a Rare Engine, Stage 3 an Epic Engine |
  | Turbo | extra acceleration, short boost | a Rare Electrical plus Copper Bundles (barn finds can drop a Legendary Turbo) |
  | Tires (road, dirt, drift) | grip and off-road change | Rubber and Wheel Set parts |
  | Suspension (low, stock, lifted) | handling or dirt | Frame and steel |
  | Weight reduction | +speed, -cargo | Aluminum bundles later |
  | Cargo mods (roof rack, trunk box) | cargo up to +40 percent of base | Steel Bundles, Doors |
  | Hitch upgrade | +1 tow rating (cars cap at 4, trucks at 5) | Heavy hitch recipe |
  | Brakes | stopping and heavy towing control | Steel and Rotors parts |
  Caps keep a car from becoming a truck: cargo mods max +40 percent, tow +1, and the extreme classes (Flatbed, Tow Truck) keep their lead.
- Looks: paint, finish, wheels, kit, spoiler, underglow, plate text, decals (customisation panel C-3). Cosmetic finish packs may be paid later; performance is never sold.
- Garage Book (codex page): a silhouette for every car, unlocked when you own one, with a star for each quality tier you reached. Titles for full families.
- Display: garage pads and the Showroom (built) show your best cars and finds; visitors see them (PP rules).
- Why this works with the economy: cars give rare parts a purpose (engines, electrical, frames), restore and upgrade are big sinks, and it is a goal from hour 1 to hour 50.

### Side activities (optional, LATER, not part of the core plan)
Time trials, express deliveries, Stunt Park scoring and car meets stay as side content after the main loop works. They are cheap extras that give fast cars a place to play but nothing in the economy depends on them. Do not build them before the haul, tow and trailer system and the six checks in the queue.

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
After the gates and V2-0 to V2-5: C-1 Config handling profiles on one test car (Hatchback), C-2 body mesh and paint finish, C-3 Dealer and customisation panel, C-4 trailers and tow classes (Car Hauler, Parts Rack, Enclosed), C-5 garage slots and paint booth, C-6 more cars and the RESTORE links. Each with acceptance tests like docs/BUILD_QUEUE_V2.md.
