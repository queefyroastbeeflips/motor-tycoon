# Map Fun Plan (map lane, 2026-12-02)

Why this exists: the owner looked at M1 to M4 and said the map needs way more to it, with fun things in it like Lumber Tycoon 2. He is right. Right now it is a flat stage with three districts. This plan turns it into a place people want to drive around in even when they are not working.

Story, NPCs and the way they unlock the gates are in docs/MAP_STORY.md. Balance, retention, release chapters and the Robux plan are in docs/MAP_BALANCE_AND_ROBUX.md (launch scope is the core plus Old Smokey; Dustbowl, Bogwater and Whiteout Valley are seasons).

Status: PLAN. Nothing here is built yet. Order and numbers will change once the first two spikes (below) are measured in Studio. Everything marked HOOK needs a small build-lane change and goes into QUESTIONS.md as Q8.

## What makes Lumber Tycoon 2 fun (and how we translate it)

1. Far-apart biomes. You travel to Snow, the Volcano, the Cave or the Swamp because the good wood is there. Ours: six new regions, each with its own wrecks and look (item Z tables), each worth the drive.
2. Verticality and spectacle. Mountains, caves, a lake, a ferry. Ours: a quarry you drive down into, a mountain road with a summit, ramps, canyons. This is the biggest gap in the current map. Everything is at y = 0.
3. Secrets everywhere. Hidden rooms, odd props, things you tell friends about. Ours: license plate collectibles, ghost car, vault, blank map square, the developer's lost truck.
4. Toys that are fun with no reward. Ours: jump ramps, an ice drift pit, a speedway, trampoline pads.
5. A living world. Ours: trains, wildlife, balloons, weather, neon signs, a Ferris wheel that turns.
6. Places to hang out. Ours: a town square, a drive-in, campfires, a car meet lot.

The extra twist for us: it is a vehicle game, so the fun verbs are speed, jumping, drifting, climbing and hauling something heavy through something hard.

## Prerequisites (do first, small spikes, results go in MAP_STATUS)

SPIKE 1, height. Roads and ground are flat at y = 0. Add an optional y to road points (sloped segments tilted with CFrame, grade audited, max about 14 percent for the pickup, 10 for the flatbed) and make MapDrive follow it. Without this there is no quarry spiral, no mountain road, no bridge, no ramp road. Acceptance: a test road climbs 40 studs and the bot drives it up and down with the trailer test truck.

SPIKE 2, terrain. Measure Terrain:FillBlock, FillWedge, FillBall and water fill at server start for one 400 x 400 region: seconds taken, memory, and how it streams. If it is cheap, hills, pits, caves and the lake are Terrain (smooth, cheap parts-wise, real water, snow and mud materials). If it is slow, they are blocky Parts (wedges) and we accept the look. Also decide how a hole is cut in the flat ground slab for the quarry pit.

SPIKE 3, budget. The current MAP_STATUS numbers (2,435 parts, busiest chunk 44) are far under 12,000. With six new regions the total will be about 20,000 to 28,000. That is fine with streaming only if what is loaded around one player stays small. New audit check: parts within the 1,024 stud streaming radius of any sample point, target under 7,000, hard cap 9,000 (mobile). MAX_PARTS_TOTAL goes to 30,000 once this check exists.

SPIKE 4, Ground v2. Regions.MAP, Ground.luau and MapAudit assume x -1500..1500, z -500..2500. Move to x -2400..2400, z -500..3400, ground slab per region plus a cheap wilderness slab, and re-run the audit and the loop drive to prove nothing moved. Acceptance: audit still ALL PASS, loop time unchanged, new frontier ground exists but is empty.

## Map v2: bigger, with a free core and gated frontiers

The owner's direction (11:43): the map should be relatively big, the far places should be hard to get to, and there should be our own versions of the Lumber Tycoon 2 classics (the toll bridge, the volcano, the secret snow area).

So the world becomes a CORE you can drive freely (what exists now, plus the interior) and a FRONTIER ring behind gates. Each gate is a different kind of obstacle, so getting anywhere new feels like an achievement and not a longer drive.

New map bounds: x -2400..2400, z -500..3400 (4,800 by 3,900, about 2.5 times the area of today). Regions.MAP, Ground and the audit change in the "Ground v2" spike. Drive times at 55 studs/s: Westfield to Old Smokey about 45 s, to the Dustbowl about 50 s, to Whiteout Valley about 70 s, if you know the way.

```
                         N
        ############ WHITEOUT VALLEY (secret, no road on any map) ############
        #                      (Cold Road from Pine Ridge)                    #
   Pine Ridge ------ forest highway ------ Ironworks
      |   \                                   |            ~~ SLAG GORGE ~~
  DUSTBOWL  Lake Rust  Quarry                 |  FLATS ==TOLL BRIDGE== OLD SMOKEY
 (Widowmaker  (interior, SpineRoad)           |   (volcano, east frontier)
   Pass 4x4)       |                          |
      +------------ Westfield ----------- Speedway
                 (spawn, yards)
```

### The core (free to drive)
Loop highway, Westfield, Ironworks, Pine Ridge, and the interior: SpineRoad (x -20, z 300 to 1345), Crusher Quarry (250,700 / 440 x 440), Lake Rust (-300,800 / 440 x 440), Salvage Speedway (560,-300 / 400 x 300). The loop runs east gate (320,-84), east side x 740..850, forest highway z about 1350, west side x -800..-590. The interior x -540..700, z 320..1250 is empty today.

### The frontiers (gated)
| Frontier | Center (x, z) | Size | The gate | Why it is hard |
|---|---|---|---|---|
| Old Smokey, the smelter volcano | (2000, 600) | 800 x 900 | Rusty Mile Toll Bridge over Slag Gorge | Pay by cargo weight, or take the Ford (4x4 mud) or the Jump (free, risky) |
| Dustbowl | (-2000, 400) | 800 x 900 | Widowmaker Pass | A steep switchback over a ridge, about 20 percent grade: only the 4x4 climbs it, the pickup with a trailer does not |
| Whiteout Valley (secret snow) | (0, 3000) | 1400 x 800 | The Frost Gate at the end of the Cold Road | Hidden: no road on any map, a blank map square, a key from a clue chain |
| Bogwater | (1100, 2500) | 700 x 700 | Boardwalk only, entered from the Ironworks north edge | Mud everywhere off the boardwalk, towing needed to get out |

Between the core and each frontier is open land with its own small things (the Slag Flats east, the Salt Flats west, the Pine Barrens north) so the trip itself has stops.

Connecting roads (data in Config/Roads.luau, junctions snapped to the real LoopHighway points when built):
- SpineRoad, QuarryRoad, LakeRoad in the interior. SpeedwayRoad off the Main Street east end.
- FlatsRoad: off the loop east side at about (850,260) east to the gorge, then the Toll Bridge, then SmokeyRoad climbing the volcano in switchbacks (needs SPIKE 1).
- SaltRoad: off the loop west side at about (-670,260) west to the foot of the ridge, then Widowmaker Pass, then CanyonRoad into the Dustbowl.
- ColdRoad: a dirt road that starts behind the Pine Ridge lumber camp and runs north. It is not on the map screen. Snow line creeps in as you go north.
- BoardwalkRoad: off the Ironworks north edge, on stilts over the bog.
Rule stays: mud never on the way to a shop.

## Region by region (what is in each, and why you would go)

### Crusher Quarry (first, because it is close and teaches verticality)
- Open pit 60 studs deep. A spiral road (14 wide, about 12 percent) winds down the wall. Cliff walls with stripes of rock colors.
- At the bottom: the Crusher plant (big gray building, two stacks, a conveyor that visibly moves), a weigh bridge, a pile of dumped wrecks (heavy, rare, deep-wreck table).
- A narrow plank-style toll bridge across the pit (secret S1 "Crusher Pit toll bridge"), and a 50 stud jump gap beside it for people who do not want to pay (verified with the bot at 50 studs/s).
- Blast siren: every few minutes a horn sounds and a dust puff and shaking come from one wall (visual, cheap, no damage).
- Loot: heavy industrial, engine blocks, crushed bundles. Item Z table "Quarry".

### Lake Rust
- Real water (Terrain, or a Part if SPIKE 2 says no). A wooden pier, a boathouse shop facade, a lighthouse landmark (M5), a small island with a lone shack.
- Sunken wrecks visible through the water at 4 to 8 studs, a shallow ring road around the shore. The developer's lost truck is on the island (secret).
- A ferry across to the island: a moving platform on a rail path (HOOK, or built as a plain anchored platform on a TweenService loop if the bot can ride it).
- Loot: Flood-Soaked wrecks always, copper heavy.

### Salvage Speedway
- A banked oval (about 900 studs per lap), a start/finish gate, 8 checkpoint arches, grandstand, pit lane, a tire wall. Props and layout first. Lap timing and a leaderboard are a HOOK.
- Next to it: the Stunt Park. Three ramps of rising size, a quarter pipe, a big gap with a landing pad, a trampoline pad row (CustomPhysicalProperties elasticity, map only).
- Why go: pure fun, and Westfield is 20 seconds away so it is the best hangout.

### Old Smokey (smelter mountain)
- A 200 stud tall cone built from stacked terrain or wedges, a switchback road to a summit crater with a lookout deck, a telescope prop and a view of the whole map.
- Glowing slag channels (Neon parts, no damage for now) down one side, a smelter at the base with smoke emitters and a furnace glow at night.
- Loot: Burnt, Scorched, heavy cast metal. Rare "Slag-Cast" mutation slot.
- Danger prop only: warning signs. Real hazard is a HOOK later.

### Dustbowl
- Sand ground, red canyon walls, a winding canyon road with rock arches and two jump ramps, dust haze.
- A ghost town (five facades, a saloon-style garage, a dry water tower), the dried-up drive-in with a glowing screen, a wind turbine farm (the blades turn), a motel with a buried sign.
- Loot: Sun-Baked, rust, old classics. A good home for the Barn Find style secret.

### Whiteout Valley (the secret snow area, our Frostbite Pass)
- Snow ground, pines with snow caps, a frozen lake that is the ice drift pit (CustomPhysicalProperties friction very low, map only, so it just works), a ski lodge and a cable car (pylons and cars that slide, visual).
- A snow plow parked on a mountain road, an avalanche scar prop, a small hot spring with a campfire spot.
- Loot: Frozen wrecks, winter tires. Far away and hidden on purpose, the hardest place to find. The map screen shows it as a blank square (PLANNER secret S1).

### Bogwater
- Dark swamp ground, boardwalk roads on stilts, deep mud pools (Config/Terrain mud patches reused), dead trees, fireflies at night, a rotting houseboat.
- The route stays on the boardwalks so mud is never in the way of a shop. Off the boardwalk is the risk and the reward.
- Loot: Mud-Caked, rotten, rare overgrown wrecks.

### Existing regions get more too
- Westfield: a Town Square with a fountain and benches, a car meet lot with trophy pads (HOOK for trophies), neon signs, a drive-in sign, a train station and a freight train that loops around the north edge with crossing gates (visual, non-colliding first).
- Ironworks: a giant crane swinging scrap over the open yard (visual, far from the road), conveyor belts that move, a smokestack that puffs, painted road lines, puddles (Reflectance parts), a huge scrap magnet prop.
- Pine Ridge: a fire lookout tower you can climb (ladder or stairs), a sawmill that actually saws (slow moving blade, visual), deer herd crossing the road at dawn.

## Our own versions of the classics (the gates)

### 1. Rusty Mile Toll Bridge (our toll bridge)
Slag Gorge is a 60 wide, 80 deep cut running north to south at x about 1500, with glowing slag at the bottom. The only paved crossing is a long steel bridge at about (1500, 400) with a toll booth and a Toll Keeper.
What makes it ours: the toll is set by what you are hauling. There is a truck scale at the booth, light and empty is cheap, a full flatbed pays a lot, and the sign says so. Hooks for a bridge that fines overloaded trailers come later.
Three ways across, so nobody is locked out and everyone picks a style:
- Pay: the gate arm lifts for everyone for 20 seconds after one player pays (simple, server side). Map builds the booth, arm, scale, sign and the bridge. Payment is a HOOK.
- The Ford: a long, muddy rock path along the gorge floor in the south. Free, slow, 4x4 only, a tow job if you fail.
- The Jump: a launch ramp on the north end and a landing ramp across a 55 stud gap. Free, fast, and the whole map watches you try. Verified with the bot at full speed before it ships.

### 2. Old Smokey, the smelter volcano (our volcano)
Not a pretend volcano, an old smelter that became one: a 220 stud cone, a switchback road, and a crater where the best scrap melts together.
- Drive into the mountain: a tunnel on the south face leads to the Molten Foundry cave, a lit cavern with slag rivers and a catwalk loop. Rare Slag-Cast wrecks are in there.
- The cycle: about every 15 minutes the mountain goes through Quiet, Rumbling (siren, thicker smoke, glow, screen shake), Eruption (fire bombs on the crater road, tunnel gate closes) and Cooling. Quiet is when the rare loot respawns. Map builds zones tagged "Crater" and "EruptionZone", the lighting and smoke states and the siren. Eruption effects on players are a HOOK, visuals first.
- At night the glow lights the whole east sky, so you can see where you are going from Westfield.

### 3. Whiteout Valley (our secret snow area)
- Nobody tells you about it. A poster at the Local Scrap Dealer, a radio that crackles when you drive north (S1 radio static), and a blank square on the map.
- The Cold Road starts behind the Pine Ridge lumber camp, climbs and gets colder: ground fades to frost, pines get snow caps, the fog thickens, the engine sound drops (slot in M7). It ends at the Frost Gate, a big iron gate with a frozen lock. The Frost Key comes from a clue chain (the barn finds are the natural start, planner decides).
- Inside: a whole snow valley, the frozen lake drift pit, the ski lodge, the cable car, the avalanche scar, hot springs, and the best winter wrecks. A hidden shop (the Snowbound Merchant) lives in the lodge.
- Once opened it stays open for that player, the gate is a per-profile unlock (HOOK), the map just places the gate and the road.

### 4. Widowmaker Pass (gate by vehicle, not by money)
A steep, narrow switchback over the western ridge, about 20 percent grade with a few hairpins and a rockfall lane. The starter pickup stalls halfway, the 4x4 makes it, the trailer makes it harder. The audit measures every grade and MapDrive reports the steepest section so we can tune it against the real vehicle stats later. Once you cross, the Dustbowl has its own garage so you can come back with more.

### 5. Bogwater boardwalk
The only road into the bog is a narrow plank road on stilts (6 wide, no rails, you can fall off). Falling off puts you in deep mud, which is where the tow system pays back.

## Pacing: how it should feel

The core is where you learn. Quarry and Lake are the first "wow" at about 2 minutes of play. The Speedway is the hangout. Then each frontier is a goal: save for the toll, upgrade the 4x4 for the pass, find the key. The first visit to each frontier pays a one-time discovery bonus (item Z landmarks), and each region has a different top-tier wreck, so there is always a reason to go somewhere new.

## The 40 license plates (collectible hunt)

Forty plates hidden around the map, one per spot: on top of the water tower, under the quarry bridge, behind the waterfall, in the ghost town, on the island, inside the lighthouse and so on. Each one is a small Part tagged "Plate" with attribute PlateId. Pickup, per-profile storage and the Codex page are a HOOK (same rules as discoveries: server validated, once per profile). Rewards in tiers (10, 20, 30, 40 plates) are the planner's call. Plates are the LT2 style "go tell your friends" content, and they send players into every corner of the map.

## Life and atmosphere

Cheap and map-only: neon sign flicker, campfires with PointLights (counted against the 40 light cap or the cap goes to 80 with a per-region limit), fireflies in Bogwater, flags and wind turbine blades turning, smoke and steam emitters, per-region Lighting color and Atmosphere fog (M7), the freight train, a blimp and two hot air balloons drifting on long paths, bird flocks.
Weather (rain, dust storm, snow, fog) rides on LightingService. The visuals are map-lane work, the effect on mud is the planner idea 2 and is a HOOK.

## Item Z loot tables (needs the regions)

Each region gets a spawn table of salvage objects and mutation weights, written as data in Config/Regions.luau next to the region entry, so the build lane can read it with one line. Draft tags: Westfield (appliances, metal), Ironworks (industrial, copper), Pine Ridge (barn finds, burnt, mud), Quarry (heavy, crushed, engine blocks), Lake (flood-soaked, copper), Smokey (scorched, cast metal), Dustbowl (sun-baked, classics), Frostbite (frozen, winter), Bogwater (mud-caked, overgrown).

## Order of work (UPDATED 2026-12-02: see docs/MAP_LAUNCH_PLAN.md, flat things first, height and gated regions in live ops)

Soft launch sessions: A landmarks, item Z data, NPC builder, plates. B Town Square, Speedway, flat Stunt Park. C Lake Rust. D atmosphere and mobile pass. Then Quarry (week 5 with the height spike) and Old Smokey (week 8). The list below is the full long-term order.


1. SPIKE 1 height, SPIKE 2 terrain, SPIKE 3 budget check, SPIKE 4 Ground v2 (new map bounds, bigger audit). Small, but decides everything.
2. M5 landmarks (9 as planned, now spread across the new regions) and item Z skeleton.
3. SpineRoad plus Crusher Quarry (verticality, first big wow).
4. Lake Rust plus lighthouse landmark.
5. Salvage Speedway plus Stunt Park.
6. Dustbowl.
7. Old Smokey with the Toll Bridge, Slag Gorge, Ford and Jump.
8. Widowmaker Pass.
9. Whiteout Valley with the Cold Road and Frost Gate, then Bogwater.
10. Westfield, Ironworks and Pine Ridge fun upgrades (square, train, crane, lookout tower), plus the 40 plates placed.
11. M6 secrets props, M7 atmosphere, M8 mobile performance pass over the finished map.

Studio rules stay: take the lock, run DevMapAudit and DevMapDrive for every new road, record real numbers and honest NOT verified lists in MAP_STATUS. MapDrive gets new routes for each region and a "grade" report so a slope too steep for the flatbed fails the audit.

## Decisions I am making by default (change any of them)

- Order above, close to town first, far and hard last.
- Terrain for hills, pit, lake and water if SPIKE 2 is fast, Parts otherwise.
- Visual-only moving things (train, crane, ferry rails, cable car) start non-colliding so they cannot trap a truck. Collision comes later after drive tests.
- Hazards do no damage. Vehicle health is shelved (R1).
- The map grows to x -2400..2400, z -500..3400 as the owner asked. The core stays free, the frontiers are gated, and every gate has a free route (the Ford, the Jump, the pass, the key) so nobody is locked out by money alone.
- The toll is by cargo weight. Whiteout Valley is a hidden per-profile unlock.

## Frontier fun pass (map lane, 2026-12-03)

The frontier is big now, so the job is making every trip out there worth it. Rules of thumb I am building to: every area has one thing to see from far away, one thing to do, and one thing to find; a trip out should pay better than the loop but cost more risk; and nothing out there should be reachable only by luck.

Per area, what is in and what is next:

- Crusher Quarry (250,700): in = pit ramp, crusher plant, dump trucks, bridge. Next: a timed "Quarry Run" (haul down, back up before the shift whistle), loose-rock pockets of Heavy Metal at the pit floor, a hidden cave Plate under the crusher.
- Slag Gorge / Rusty Mile Bridge (1500,400): in = glowing slag river, truss bridge, toll booth. Next: Ford and Jump (a ramp the loop never needs), toll gate that BUILD can price (tag TollGate), a Plate hanging under the bridge deck.
- Old Smokey (2000,600): in = 200-high volcano, lava flows, vents, smelter. Next: make the spiral climbable by the starter pickup (flatter spiral or more torque), summit goodies (a Plate and a rare Smelter Core crate), vent timing puzzle on the way up.
- Dustbowl (-2000,400): in = ghost town, windmill, tumbleweeds. Next: re-drive Widowmaker Pass, a "sheriff's safe" side quest, dust-devil event.
- Bogwater (1100,2500): in = boardwalks, stilt shack, fireflies. Next: a night-only firefly trail to a hidden Plate, slow-mud patch you can cross faster with a heavy truck, a fishing-line gag at the pier.
- Whiteout Valley (0,3000, secret): in = Frost Gate, lodge, frozen lake. Next: the clue chain (three Plates elsewhere each spell one word of the gate code), ice-drift pad, lodge reward crate.

Cross-area hooks for other lanes (not mine to build): salvage spawns for the five new regions need WorldService to read RegionLoot; surface values Mud/Sand/Snow/Rock on region overlays should change grip; TollGate and FrostGate tags are open until BUILD adds rules.

Order I will work in: finish the two failing drives (Old Smokey summit, last stretch of Widowmaker), then by-eye pass on all six areas, then the Plates and landmarks above, then the activities.
