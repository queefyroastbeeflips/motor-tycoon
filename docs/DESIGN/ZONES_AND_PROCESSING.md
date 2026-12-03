# Zones, activities and processing timers (design v2, owner 2026-12-03)
Owner asks: areas from the beginning to farther out, each with different ways to make money; the harder and farther the area, the better and rarer the loot; take it home to process; some vehicles and equipment help with money making; processing on a 5 to 10 minute timer so people go do other things, but it must never be boring. Test values.

## 1. The zone ladder (outward = harder = rarer)
Existing regions: Westfield (spawn), Open Country (Wilderness), Ironworks, Pine Ridge. New zones are proposals for the map lane. Source tiers refer to PARTS_AND_RARITY.md (A common to D rare, E events).
| Zone | Distance / tier | Money-making activities (what you DO there) | Loot (source tier) | Vehicles that shine | Hazard / cost of being there |
|---|---|---|---|---|---|
| 1 Westfield and the starter field | spawn, tier 0 | on-foot scrap field, appliances, curb piles, first sell pad | A, small parts | none (walk), Yard Cart | none, safe |
| 2 Open Country | near, tier 0 to 1 | roadside wrecks (strip), junk piles, abandoned cars, small contracts | A, some B | pickup, hatchback with trailer | traffic debris, long walks without a truck |
| 3 Ironworks District | northeast, tier 1 to 2 | scrapyard rows (fast strips), machinery teardown (motors, copper coils), cargo spills, forklift pallet jobs, press contracts | B to C | flatbed, box truck, dump truck, forklift | wide roads, heavy parts need tow or crane |
| 4 Pine Ridge | northwest, tier 2 | barn finds, locked garages, ravine and mud recoveries with the winch, forest wrecks, hidden merchant, convoy event | C to D | offroad, rally wagon, mud crawler | mud, narrow trails, storms bigger |
| 5 The Quarry (new) | far north, tier 3 | rockfall Site Clearing jobs, big dump loads, digs in pits, heavy industrial wrecks, ore cart junk | C to D, Epic floor on clearing jobs | bulldozer, excavator (rent or buy), dump truck, heavy wrecker | long tows, steep ramps, falling rock events |
| 6 The Docks (new) | far east, tier 3 to 4 | container yard (earned keys open containers with set loot lists, never random paid), sunk cars lifted with winch and crane, ship scrap | D, Epic, rare Legendary | crane truck, heavy wrecker, flatbed, semi later | storms, long tows, tide timing |
| 7 The Highlands / Storm Pass (later) | far, tier 4 | night and storm wrecks, ghost cars, snow salvage, hidden Legendary classics | E, Epic and Legendary | snow crawler, rally wagon, supercar for the prestige drive | weather, darkness, cliffs |
Rules:
- Soft gates, not walls: any zone can be entered earlier but the vehicle rating (tow, off-road) and the hazards make it harder; tier unlocks give the SHOPS and recipes for the zone, not the road.
- Each zone has its own flavour of activity so you do different things in different places, not the same strip everywhere.
- Loot scales with distance: the same Sedan strip is worth about 75 coins roadside and about 208 in a barn (tier D). Travel time and tow cost are the price of the better loot.
- A zone always has something for every vehicle family (fast car, truck, equipment) so nobody is forced into one build.

## 2. Vehicles and equipment inside processing (money making, not only travel)
| Equipment | Process it helps | Effect |
|---|---|---|
| Wheel Loader | feeding machines | loads a whole batch into a machine at once (saves the manual feed time) |
| Dump Truck | bulk scrap to the Shredder or Sell pad | dumps 12 slots in one tap |
| Crane Truck / Magnet Crane | unloading and crushing | lifts whole wrecks to the Crusher, removes the tow step |
| Bulldozer | Site Clearing jobs | opens clusters with rarer loot |
| Excavator and Backhoe | digs and pits | personal buried finds (instanced) and big pit loot |
| Forklift | pallets and bundles | moves bundled cargo and loads Flatbeds quickly |
| Tractor | trailers and yard hauling | slow, strong pulling on dirt |
| Car Hauler / Rollback | whole wrecks | quick tows |
Owner note (skid steer): REMOVED from the roster. Moving things and attaching trailers is a CLICK in the game (see section 5), so a small loader adds nothing. Wheel Loader stays because it changes how a machine is fed and how fast a batch starts.

## 3. Processing timers (the 5 to 10 minute idea, done so it is not boring)
### Why timers
They make a trip meaningful: you load the machines, go out to a zone, come back to a finished batch. Processing is a parallel job, never a wall: raw selling stays instant and always works (no timer), refining pays about 25 to 40 percent more in exchange for time.
### Rules to keep it fun
1. Timers run on the SERVER clock and are stored as a finish time, so they keep running while the player is away or offline. The output waits in the machine's out tray (no spoilage, no penalty).
2. Time scales with batch size. The player chooses: Quick batch (2 to 3 minutes), Normal (4 to 6), Big (8 to 10 minutes with +15 to +25 percent yield bonus). A big batch only pays if you go do something else, which is the point.
3. First machines are fast to keep the tutorial snappy: first Sorting run 60 to 90 seconds, first Press run about 2 minutes. Longer timers unlock with tier and bigger machines.
4. Many machines in parallel: the yard grid already holds several; extra input queue slots are a sink. Adjacent machines chain (conveyor into press) and cut time by 10 to 20 percent.
5. Active touches (optional, tiny): when a run is half done, the player can "Tend" the machine (3 second hold, one action) for -15 percent time or +10 percent yield. It rewards being home but never forces it.
6. Heavy equipment shortens feeding, not waiting: Wheel Loader feeds a batch instantly instead of dragging 20 parts by hand (a click to feed with the Yard Cart or tractor trailer works too).
7. Ready alerts: a HUD chip with a countdown ("Press ready in 1:20"), a sound and a notification when done anywhere on the map. Collect is at the base; a Dispatch call can send collected goods straight to the Sell Pad later.
8. Never idle-only: a typical zone trip is 4 to 8 minutes, so machine timers (3 to 8 minutes) finish just as you return. If timers are longer than trips, players wait; if shorter, no reason to leave. Balance sim target: median wait at the base under 30 seconds.
9. Anti-exploit: finish time written by the server only, clock changes by the client do nothing, queue size capped, Ledger logs each refine job, no duplicate collect (the collect action consumes the tray once).
### Machine timer table (test values)
| Machine | Quick | Normal | Big | Yield bonus on Big |
|---|---|---|---|---|
| Sorting Conveyor | 1 min | 2 min | 4 min | +10 percent |
| Metal Press | 2 min | 4 min | 8 min | +20 percent |
| Shredder | 1 min | 3 min | 6 min | +15 percent |
| Smelter (tier 3) | 3 min | 6 min | 10 min | +25 percent |
| Restoration Bench | hands-on 50 s steps, plus 3 minute paint cure optional for quality | | | |
Existing machines currently run 6 to 8 seconds; those become the Quick option scaled up as tiers unlock (config change plus timestamp storage in the plot save).

## 4. Keeping it from being boring (checklist)
- Always a choice at the base: quick or big batch, what to load, what to keep for building or restoring.
- Always something to chase in the zone: a rare glow, a contract, a locked garage.
- Timers give a reason to leave; zone variety gives a reason to explore; rare drops give a reason to come back.
- Events and convoys fire while machines work, so there is always a pull outward.
- No timer is ever required to progress: a player can skip refining and still advance.
- Telemetry: time spent waiting at the base, trips per hour, batch size chosen, zone mix. If median wait is over 30 seconds or players only pick Quick, adjust.

## 5. Click-first controls (owner: "you can just click where you want to move stuff")
Every chore that a click can do should be a click, on phone and PC:
- Tap or click a part or trailer: auto-attach (hook within 20 studs, hitch connects), auto-load into the nearest bed slot, auto-pickup of the closest loose part.
- Tap a yard spot or a machine: the carried part or the whole bed unloads there.
- Tap Sell on the pad: sells everything on it. Hold to confirm for Rare and better.
- Tow and winch: tap target, tap anchor.
Server still validates range, ownership and weight on every click; the click only asks.

## 6. Acceptance
- A new player walks the zone ladder in order and finds a different activity in each zone, with the loot odds from the PARTS doc.
- A Big batch started at the base finishes while the player is on a 6 minute trip; out tray holds the goods after logout and rejoin.
- Median time waiting at the base under 30 seconds in the balance sim.
- Wheel Loader feeds a full batch in one action; Dump Truck unloads 12 slots in one tap.
- Skid Steer is not in the shop or the roster.
