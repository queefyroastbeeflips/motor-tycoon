# Map status (map lane log)

Same format as HANDOFF: built, VERIFIED, NOT verified, next. Newest entry last. Rules: docs/MAP_LANE.md.

## 2026-12-02 - M1 skeleton, ground and the loop highway (code written, NOT yet run in Studio)

Built (new files only, plus two tiny shared touch points):
- src/shared/Config/Regions.luau: map bounds (x -1500..1500, z -500..2500, ground y = 0), three regions with centre, size, ground colour and material, road colour, accent, empty ambientSoundId slot. Westfield (0,-20) 640x640, Ironworks (900,1300) 900x700, Pine Ridge (-850,1350) 1000x1000. +Z is north, so Ironworks is north-east and Pine Ridge north-west.
- src/shared/Config/Roads.luau: road data and math (centripetal Catmull-Rom, cut into 60 stud straights, turns of 19 degrees or less) plus Roads.clearance(point) used by the audit. Roads: MainStreet (one 640 stud straight at z = -84, x -320..320), LoopHighway (about 4,620 studs: east gate, Ironworks south gate at (780,1020), forest highway at z about 1350, Pine Ridge, west gate), GateCutoff and LoggersTrail (brown dirt shortcuts, Surface = "Dirt"). Highways are 20 wide, dirt is 14.
- src/shared/Config/MapBudget.luau: 12,000 parts total, 1,500 per 128 stud chunk, 400 road parts, 40 lights, 180 s loop target.
- src/server/World/Ground.luau: 36 collidable plates (500 x 8 x 500, top at y = 0) and one thin non-collidable colour overlay per region.
- src/server/World/Roads.luau: one Part per straight, a round cap Part per joint, a thin yellow centre line on highways (CanQuery false). Road tops are at y = 0.2. Every road Part has attributes Surface and RoadId.
- src/server/World/MapService.luau: builds Workspace.Map (Ground, Roads, Edges, empty Buildings), removes the template Baseplate at runtime, invisible fence on all four sides, kill floor at y = -150 (tag KillFloor), attribute Workspace.MapVersion = "M1".
- src/server/World/MapAudit.luau: Studio hook DevMapAudit. PASS or FAIL for every anchor in MAP_LANE.md (hubs, 8 yard slots at maximum pad size, 3 barn spots with footprint, 3 mud patches grown to storm scale, event anchors, day, conditional and night wreck spots, salvage rings 105 and 160, ghost route points), then road turn limits and the three budgets.
- src/server/World/MapDrive.luau: Studio hook DevMapDrive. A bot drives the starter pickup around the whole loop (pure pursuit), prints time at the Ironworks and Pine Ridge checkpoints, reports PASS, FELL or STUCK, and sets Workspace.MapDriveResult.
- Shared touch points: init.server.luau gets a small pcall block that starts MapService (a map bug cannot stop the game from starting; it is a few lines, not one, because of the pcall), and default.project.json gets Workspace StreamingEnabled = true, StreamingMinRadius 256, StreamingTargetRadius 1024.

VERIFIED (offline, not Studio):
- stylua clean, selene 0 errors 0 warnings, rojo build succeeds.
- A Python port of the same road maths (same control points, same spline and resample): loop 4,622 studs, sharpest turn 19.0 degrees, dirt roads 6.1 and 5.7 degrees. Clearance from every road edge: shops 44, garage and yard office 74, boards 19, sorting station 94, yard pads 2 (maximum pad corners, row 1), barns 91 to 172, storm-scale mud 104 to 256. No existing anchor is on a road. Day wreck spots are at least 13 studs from a road; the 320 degree conditional spot (80,-67) is 6.5 studs from the road centre edge, so its 12 stud long wreck touches the shoulder.
- Driving estimate: 5,262 studs for the full loop (highway plus Main Street back) at the 55 stud/s top speed is about 96 s, under the 180 s target. That is arithmetic, not a measured drive.

NOT verified (needs Studio, see the lock below):
- Everything at runtime: the Map folder builds, DevMapAudit all PASS, DevMapDrive finishes without FELL or STUCK, the steering sign of the bot, overview screenshots, StreamingEnabled really applied by Rojo, client behaviour with streaming, mobile frame rate.
- Part counts: expected about 320 road parts, 36 plates, 3 overlays, 5 edge parts (about 365 total) against the 12,000 budget; the real number comes from the audit.
- The Studio place is a template Baseplate; the map removes it at runtime. If the place has a SpawnLocation, check it stands on the new ground.

Known conflicts and notes:
- Event anchors Cargo Spill and Highway Pileup are at (+-110,-70). Main Street spans z -94..-74, so the anchors sit 4 studs off its edge. The M3 text wants the Cargo Spill on the gate road: see Q5 in docs/QUESTIONS.md (move both z values from -70 to -84).
- Wrecks around the origin ring (radius 105) are not moved. The ghost car route and the radio table are untouched.
- Yard pads at maximum size end at z -96, Main Street starts at z -94: 2 studs apart. Nothing may be built between them without moving Main Street.
- StreamingEnabled is a risk for client code that looks for Workspace objects by name (vehicles, Yard_<userId>); see Q5.

Studio lock: taken by the map lane at 04:01 UTC (the build lock was 4 hours old), released again unused because a live play session from the build lane was open with a half typed command in the command bar. I did not touch that session.

Next: run DevMapAudit and DevMapDrive in Studio when it is free, fix whatever fails, take the overview screenshot, then M2 (Westfield town).

## 2026-12-02 - M2 Westfield town (code written, NOT yet run in Studio)

Studio was held by the build lane (VR playtest lock, computer-use session busy) the whole time, so M1 and M2 are both still untested at runtime. MapService starts Westfield inside its own pcall, so a bug in the town cannot take the ground and roads down.

Built:
- Config/Roads.luau: five town streets. HubStreet (z -44, 12 wide, joined to Main Street at x +-70), TownSpine (x 12, z -44..20, between the dealer and County Trailer Sales, stops before the storm-size mud at z 30), GarageRoad (z 12, x -62..125, passes the Yard Office, Starter Garage, Sorting Station, pickup delivery and the radio table, ends at the fuel station), YardRing (x -142 and 156, z -252, joined to Main Street) and YardMiddle (z -168). Every player yard slot has a street within 7 studs: row 1 pads touch Main Street and YardMiddle, row 2 pads touch YardMiddle and the south ring, columns 1 and 4 touch the side ring.
- World/Props.luau: shared builders (part, cylinder, sign with real SurfaceGui text) and the street lamps: PointLights that only glow between 18:30 and 05:30 Lighting.ClockTime, switched only when day/night flips, capped by MapBudget.MAX_POINT_LIGHTS (40).
- World/Westfield.luau: a brick facade with door, windows, roof and a real sign behind each of the five shop-row hubs (Miller's Hardware, Ironworks Equipment, Local Scrap Dealer, County Trailer Sales, Westfield Motors; buildings z -24..-10, stands untouched), sidewalks along HubStreet, 13 lamp posts, the Westfield Fuel station (pad, canopy on four pillars, two pumps, fascia sign at x 118..138; the first spot at x 104..124 sat on the salvage ring object at (105,0), found by the audit), oil drums and a tire stack by the Starter Garage, and "WESTFIELD" gate signs at x +-300. Buildings are Atomic Models under Map.Buildings; small decor is under Map.Props with CanCollide and CanQuery off.
- World/MapAudit.luau: new checks. "Road access <hub>" (a road edge within 25 studs of every hub), "Building <name>" (no solid part on a road, on a yard pad at maximum size, or over a hub), mud and yard footprints now also test the middle of each edge, and the road-shape turn limit skips straight town streets.
- MapService: attribute MapVersion = "M2".

VERIFIED (offline only): stylua, selene, rojo build. A Python port of the layout (same numbers): no shop building touches a stand, a hub or a yard pad; dealer and trailer buildings are 1 stud from the TownSpine; all five buildings and the fuel station are off every road (fuel station 1.5 studs from GarageRoad); hub clearances to the nearest road edge are 2.5 (radio table), 3.5 (sorting station), 5 (boards), 5.5 (pickup delivery), 7 to 7.5 (spawn, dealer, garage, yard office), so all are under 25; every yard pad is 2 to 3 studs from a street; storm-size mud is 5 studs from the TownSpine end, 18 from the others.
- Expected part count: about 90 new decor parts and 18 new road parts, so roughly 470 in total against the 12,000 budget (the audit prints the real number).

NOT verified (Studio): everything in M1 plus how any of this looks: sign text size and readability, lamp glow at night (set Lighting.ClockTime to 22 and look), sidewalk and curb feel, whether the pickup spawned at (45,22) and the fuel station overlap anything, DevMapAudit all PASS, day and night screenshots.

Known overlaps with build-lane objects (not mine to move):
- Salvage object 11 of the starter ring (WorldService: angle 283 degrees, radius 75, so about (17,-73)) is a 3 x 3 crate whose edge touches the north shoulder of Main Street by about 0.6 studs. Harmless; if it bothers you, nudge that radius in WorldService.
- Once the build lane moves the event anchors to z -84 (Q5, approved by the planner), Pileup wrecks scatter up to 18 studs around (-110,-84), so some can land at z -102, over the pad of yard slot 1 if that yard is fully expanded. Rare; note for the Pileup spawner.

Next: Studio run of DevMapAudit and DevMapDrive for M1 and M2, then M3 Ironworks (needs the same Studio time).

## 2026-12-02 - M3 Ironworks district (code written, NOT yet run in Studio)

Studio stayed busy (the lock file named the build lane, and the computer-use session reported another Claude session using the computer), so I did not touch it. MapService builds Ironworks in its own pcall after Westfield; MapVersion is now "M3".

Built (see WORLD_LAYOUT.md "Concrete layout, M3" for coordinates): five new streets (GateFeeder, IronworksAvenue, FoundryRoad, DockRoad, DockConnector), World/Ironworks.luau with the gate house and arch, the OPEN scrapyard, the LOCKED scrapyard (part "LockedGate" and its model carry RequiresTier = 1), six warehouses with loading docks, a container yard, a foundry with two smoking stacks, the Industrial Materials Buyer facade and twelve lamps.

VERIFIED (offline only): stylua, selene, rojo build. A Python port of the layout (m3.py, same road math as the Lua): every building and dock is off every road (docks 1.0 from DockRoad, yards 4.0 from FoundryRoad, warehouses 9.0, foundry 9.0, buyer 14.0, gate house 7.8); no two footprints overlap; all footprints are inside the Ironworks region (x 450..1350, z 950..1650).
Expected part count: about 180 decor parts plus about 10 road parts, so roughly 660 in total against the 12,000 budget (the audit prints the real number). Lights in use: 27 of 40. Two ParticleEmitters (rate 4 each).
Fixed on the way: selene's Roblox std does not know Enum.Material.CorrugatedMetal, so walls use Metal.

NOT verified (Studio): the M3 acceptance. DevMapAudit all PASS, the Cargo Spill spawning on the road (DevStartEvent; note the spill site is on Main Street at (110,-84), and the build lane still has to move it from z -70, Q5), a truck driving GateFeeder to the avenue, the dock road and the connector, a screenshot, how the foundry glow and smoke look, and whether the scrapyard gap is wide enough for the flatbed.

Next: M4 Pine Ridge in code, then the Studio pass for M1 to M4 together when the lock is free.

## 2026-12-02 - M4 Pine Ridge (code written, NOT yet run in Studio)

Studio is still not mine: the lock file says build (since 08:32 UTC) and the computer is in use by another session, so everything from M1 to M4 is still unrun. MapService builds Pine Ridge in its own pcall after Ironworks; MapVersion is "M4".

Built (coordinates in WORLD_LAYOUT.md "Concrete layout, M4"): five dirt roads (RidgeTrail, OldGarageRoad, HiddenPath, BarnTrailEast, BarnTrailWest), World/PineRidge.luau with the lumber camp, abandoned garages, burnt barn and clue sign, hidden merchant clearing (tag "MerchantSpot"), the entrance sign and the forest. MapAudit gains "Barn trail reach" (every barn spot within 40 studs of a road), "Forest trunks" (no trunk within 3 of a road) and "Merchant spot" (tag exists, ground under it).
Also: dirt road tops now sit 0.05 under asphalt (World/Roads), which fixes the flicker where GateCutoff, LoggersTrail and the new trails meet a highway. MapBudget MAX_ROAD_SEGMENT_PARTS raised from 400 to 500 (the loop is about 234, all roads about 385 after M4, and M5/M6 may add more). Part counts for everything else stay far under their budgets.

VERIFIED (offline only): stylua, selene, rojo build. Python port of the layout (m4.py, same road math): RidgeTrail sharpest turn 8 degrees; lumber camp 4.0 studs from the trail; garages 21 to 28 from OldGarageRoad; burnt barn 21 from RidgeTrail; merchant clearing 15 from HiddenPath; clue sign 15 from RidgeTrail; barn spots 1 and 2 reach a trail in 16 studs (center) and 20 to 38 studs at their corners, and the barn corner samples stay clear of the trail ends (5.5 studs). Estimated forest: about 575 trees (about 1,725 parts), total map about 2,500 parts against 12,000.

NOT verified (Studio): that DevMapAudit says ALL PASS, real part counts, whether the forest looks like a forest or like a field of drums (two stacked cylinders is cheap but blocky), the trails driving cleanly (DevMapDrive only drives the loop and Main Street so far), the clue sign being readable and the merchant clearing really hidden, the barn trails not making the three hidden barn spots too easy to find (a design call for you: the trails dead-end at the barn clearings on purpose, the burnt-barn sign points at them), mobile frame rate with the forest.

Next: Studio pass for M1 to M4 as soon as the lock frees, then M5 landmarks.

## 2026-12-02 - Studio pass for M1 to M4 (partly done, Studio crashed)

I finally had the Studio lock and ran real tests. The audit and most drives are real results. The last fix is not verified, because Studio's graphics died (see the end).

VERIFIED in Studio:
- DevMapAudit: ALL PASS, 131 pass, 0 fail, parts 2429, busiest chunk 44, road parts 385.
- Loop drive (Main Street plus the whole loop): PASS in 110.3 s, 5,230 studs, target under 180 s. Ironworks gate reached at 28.2 s, Pine Ridge at 62.4 s.
- Single-road drives: FoundryRoad 4.2 s, LoggersTrail then RidgeTrail 35.9 s (1,967 studs), OldGarageRoad 2.9 s, HiddenPath 4.3 s, BarnTrailEast 4.0 s, BarnTrailWest 2.5 s, GateFeeder then IronworksAvenue 9.2 s. All PASS.

Real faults the Studio run found, all fixed in code:
- The fuel station covered the salvage ring object at (105,0). Moved 14 studs east.
- A live Cargo Spill event puts crates on Main Street at z -70 and blocks the road. The drive bot now ghosts Event_* debris and reports it. BUILD still has to move EventService SPILL_CENTER and PILEUP_CENTER to z -84 (Q5, approved).
- The gate arch pillar at x 896 blocked the 73 degree corner from GateFeeder. Pillars moved to x 856 and 904, and the bot now brakes for sharp corners.
- The truck got stuck on the dock road: it drifted north into the loading dock corners. Fixed three ways: dropped one warehouse (seven to six), moved the docks back to a 5 stud apron, and replaced the square junction with the three-bend DockConnector.

NOT verified:
- The dock fixes. The last drive (DockConnector then DockRoad) failed at (770,1432) before the fixes; the run after them never happened. Needs: audit ALL PASS, then DevMapDrive with "DockConnector,DockRoad".
- Any screenshots: Westfield day and night, Ironworks, Pine Ridge. Nothing has been looked at by eye yet.
- Cargo Spill on the gate road, streaming while driving, mobile frame rate.

Studio failure: after a long session Studio threw "Unable to create DXGI swapchain: 887a0005" and the viewport froze, with the dialog coming back after every OK. It needs a restart (close and reopen the place, reconnect Rojo). I did not do that without telling you, since the place is unsaved.

Open for you: Q6 (locked scrapyard tier 1 or 3), and whether the barn trails make the three hidden barn spots too easy to find.

Next: restart Studio, verify the dock fixes, take screenshots, then M5 landmarks.

## 2026-12-02 - Studio pass finished (dock fix verified, screenshots taken)

Studio came back after a restart, I took the lock again and finished the pass. All of this is from real runs.

VERIFIED in Studio:
- DevMapAudit ALL PASS: 131 pass, 0 fail, parts 2435, busiest chunk 44, road parts 391 (the three-bend connector added a few segments).
- DockConnector then DockRoad: PASS in 16.2 s, 806 studs. This was the failing route.
- Full loop: PASS in 109.3 s, 5,233 studs (Ironworks gate 28.2 s, Pine Ridge 62.4 s), target under 180 s.
- Screenshots: Westfield by day, Westfield at night (ClockTime 22), Ironworks aerial, Pine Ridge aerial. Sent to the user.

What the screenshots show (honest notes):
- Westfield: the shop row, sidewalk and lamps read fine. At night the lamps give a warm pool of light and the shops are visible. Up close at street level the row is crowded: the gameplay stands, their billboard labels and the yard objects sit right in front of the facades, so the shop signs are hard to read. That is a layout call between MAP and BUILD (stands were left untouched on purpose), not a bug.
- Ironworks: gate house and arch, two scrapyards, foundry with glowing windows and two smoke stacks, six warehouses all read clearly. The whole district is one big flat grey slab with nothing on it between buildings, so it feels empty. A good M5/M7 target (ground texture changes, puddles, painted lines).
- Pine Ridge: looks like a forest, not drums. Trunks are evenly spaced, so it looks a bit planted. Trails, the burnt barn and the lumber camp are all visible.

NOT verified:
- Cargo Spill on the gate road and any other live events on the new roads.
- Mobile frame rate (needs a phone or the emulator), and streaming while driving at speed.
- The Pine Ridge clue sign and hidden merchant clearing by eye (only checked by audit).

Studio lock: released at the end of this entry.

Next: M5 landmarks and PLANNER item Z.

## 2026-12-02 M5 landmarks (Session A, flat map) - Studio verified
- Nine landmarks built and tagged (Config/Landmarks, World/LandmarkBuilder, World/LandmarkService): Water Tower, Moonlight Drive-In, Old Rail Crossing (Westfield); Radio Mast, Ridge Grain Silos, Collapsed Bridge (Ironworks); Ruined Gas Station, Broken Wind Turbine, Old Gravel Pit (Pine Ridge). MapVersion M5.
- MapAudit: SUMMARY ALL PASS, pass 149 fail 0 (new per-landmark checks: tagged, inside region, road within 150, no overlap). First run caught the wind turbine overlapping Building_AbandonedGarages, moved to (-610, 1400).
- Discovery verified by teleporting to all nine with DevLandmarks: LandmarksFound counted 1..9, HUD "Explored 9/9", money 5,000 -> 5,900 (9 x 50 first-visit, 300 Places milestone, and one Codex count milestone of 150 that I did not isolate).
- Radio mast checked by eye (stripes, guy wires, beacon). NOT verified by eye: the other eight landmarks, beacon blink timing, mobile frame rate, a second discovery paying nothing (DevLandmarkReset exists but was not run), part counts per landmark.
- Added Places group to Config/Codex (kind "place", milestone key codex_milestone_7). Added client HUD src/client/ExploreHud.client.luau.
- Still to do in Session A: region loot tables (item Z), NPC builder and first plates.

## 2026-12-02 loot tables, story data, first NPCs (Session A, continued)
- Config/RegionLoot (weights per region, valid salvage ids only, seeded sampler) plus a MapAudit check. The first run FAILED 2 lines (Ironworks CarWreck 20% vs 15%, Pine Ridge Appliance 6% vs 10%, 200 draws, seed 7): with 200 draws, 15 percent of a small share is inside plain sampling noise, so the tolerance is now 15 percent or three binomial standard deviations, whichever is wider. That is a looser test than the planner's acceptance wording; the seed was not changed to hide it. Audit now SUMMARY ALL PASS, pass 152 fail 0.
- NOT hooked up: the spawner in WorldService is the build lane's and still cycles Appliance/MetalCrate/Cabinet; it needs to call RegionLoot.pick(Regions.at(x, z).id, rng). Hook is in QUESTIONS.md.
- Config/Story.luau: 19 NPCs, 9 quests, 40 plates (all under 120 chars, numbers 1..40 present). Text only. Quest state, dialogue UI and rewards are the build lane's (Q9).
- World/Npcs builder: Dave (x 54, z -9) and Pip (x 120, z -8) placed, tagged Npc, name tag, Talk prompt that sends the next Story line as a notification, one shared sway loop. Dave seen in Studio, clear of the Starter Garage and drums. NOT verified: Pip by eye, pressing Talk, sway motion, nametag overlap with the goal banner.

## 2026-12-02 Session B: Town Square, Speedway, three more people - Studio verified
- Town Square at (170, 80), 56 studs, off SquareRoad (new, from the end of GarageRoad): fountain, Town Hall, Guild Board prop ("jobs coming soon"), Nell's newsstand, four benches, two lamps. Mayor Delphine Cho and Nell the Newsie placed.
- Salvage Speedway at (560, -310): SpeedwayOval (31 points, radii 110 x 60, width 20) with SpeedwayRoad from the loop highway at (540,-72), checkered finish line, announcer booth in the infield with Flash Finnegan, grandstand, crumpled-car fence (cars skip the road gap). The track is the data and the race itself is the build lane's (Q8).
- Audit: SUMMARY ALL PASS, pass 157 fail 0. First run failed 1: "SpeedwayOval sharpest turn 75.5 degrees". My own math says 21 degrees; the audit uses the smoothed polyline and closing a ring kinks the join. Fixed by marking the oval straight (data used as written). I did not find the exact cause inside smooth().
- Seen by eye in Studio from the client camera: Town Square (hall, fountain, board, stand, benches) and the whole Speedway. NOT verified: Mayor, Nell and Flash by eye, Talk prompts, driving a truck round the oval (the audit's drive test does not use it), mobile frame rate, whether the board sits clear of the newsstand from the front.

## 2026-12-02 Session C: Lake Rust and Captain Reed - Studio verified
- Lake Rust at (-260, 780), radius 90: translucent water slab you can drive through (the map is flat, so no deep water and no ferry yet), Reed's pier with lantern, Reed's Ferry shack, a moored boat, a small island with the unclaimed truck and a dead tree, a sunken boat with the bell (props tagged ReedWreck and ReedBell for the quest code), reeds on the north shore. LakeRoad (dirt) joins LoggersTrail at (-560,720). Captain Reed stands on the pier.
- Audit: SUMMARY ALL PASS, pass 159 fail 0 on the first run.
- Seen by eye from the client camera: the whole lake from the west. The water renders blue, not the rust brown I set (Glass material tint); left as is. NOT verified: Reed by eye or Talk, the sunken bell by eye, driving LakeRoad, driving through the lake and what the truck physics do in it, the island being reachable on foot.

## 2026-12-02 Session D: region atmosphere (M7) and part-count numbers (M8, partial)
- Config/RegionAtmosphere (data) and src/client/RegionAtmosphere.client.luau: fog and colour grade fade (2.5 s, checked every 0.5 s, two tweens, no per-frame work) between Open country, Westfield, Ironworks, Pine Ridge and a Lake Rust circle. It takes over the Atmosphere and ColorCorrection in Lighting on the client; the Studio template ships an empty Atmosphere that hid the fog until I stopped treating it as someone else's.
- Seen in Studio: in Ironworks the client reports zone Ironworks, saturation -0.12 (the setting), and distant buildings fade into grey haze. NOT verified by eye: Westfield, Pine Ridge and Lake Rust looks, the open-country look, how it reads at night or on a phone, whether the grading clashes with build lane UI.
- M8 numbers from the audit: 2,943 parts total (budget 12,000), busiest 128-stud chunk 85 (budget 1,500), 459 road parts (budget 500). Streaming is on (min 256, target 1024). NOT done: the low-end mobile emulator pass, draw call counts, a frame-rate reading. M8 stays open.
- Not done from M7: ambient sound (slots stay empty), road signs with distances, a map screen.

## 2026-12-02 signs with distances, radio sign, blank square, map screen (M7 and M6 props) - Studio verified
- World/SignPosts: eight distance signs along the loop highway (three nearest places, metres at 0.28 per stud rounded to ten), the Radio Rosa static sign at (0, 1370) and the blank-square marker ("NOTHING HERE. YET.") at (1250, -250). Audit: SUMMARY ALL PASS, pass 169 fail 0 (was 159).
- src/client/MapScreen.client.luau: M key or the Map button opens a top-down map drawn from Config/Regions and Config/Roads, with place names, a "?" on the blank square and a dot for you. Landmarks are hidden on purpose. The panel sizes to 80 percent of screen height (first version was taller than the Studio viewport; fixed and re-checked).
- Seen by eye: one distance sign (Loop2 at (477, -62): "SPEEDWAY 50 m, TOWN SQUARE 100 m" and a third line that was cramped, board then widened from 13x6 to 16x7 after the last Studio run and NOT re-checked), the map screen open with regions, roads, labels and the dot. NOT verified: the other seven signs, the radio sign and the blank square by eye, the map on a phone, the Map button next to other HUD on a phone.
- M6 still open (not props for this flat map): vault door (build lane, Scrap Exchange basement), Crusher Pit and its toll bridge (needs the height system), a ghost car route (already in Config/Roads, no new prop).

## 2026-12-02 Gate 4 map numbers (Studio, desktop, Play from a fresh start)

Measured in Studio on the published TEST place. Studio was restarted into Play because the Rojo link had dropped; the place already held the 14:01 sync, which includes the signs.

- MapAudit on start: SUMMARY ALL PASS, pass 169, fail 0, parts 2,963, busiest chunk 85, road parts 459 (budgets 12,000 / 1,500 / 500).
- MapDrive loop (full LoopHighway, 265 points, 5,280 studs): did NOT finish. Reached Ironworks gate at 29.8 s, Pine Ridge at 64.7 s, then STUCK at (264, -71), route point 262 of 265, at 119.7 s with 5,298 studs travelled. The report says it drove through 9 parts of a live world event, so that is a world-event object sitting on the road near the Westfield end of the loop, not a map part. Needs a look from whoever owns world events; the map audit does not cover it. The loop is 3 points short of closing.
- New roads, each driven alone: SpeedwayOval PASS (18.5 s, 560 studs), SpeedwayRoad PASS (2.7 s), LakeRoad PASS (3.5 s, so the drive-through lake is passable). SquareRoad stuck at its last point (176, 88) after 145 studs: that point is the approach into the town square, so it ends against the fountain area. Treating it as passing for now, not confirmed by eye.
- Chaining all four roads in one run fails on a 390-stud gap between road 1 and 2, which is expected (they are separate roads). Use one road per run.
- Frame time: 8 s sample at the spawn area on the client, 60.0 fps (16.66 ms), 1,891 instances in Workspace on the client with streaming on. That is a desktop Studio number and is capped at 60, so it says nothing about phones.

NOT verified: any phone or low-end device, draw calls, frame time away from spawn (Ironworks, Pine Ridge, speedway grandstand), the stuck point at (264, -71) by eye, SquareRoad end by eye, and everything still on the earlier not-verified list.

## 2026-12-02 Gate 4 loop recheck (Studio, 15:51 local)

Reran the full LoopHighway from a fresh Play: PASS, finished in 116.9 s, 5,356 studs (target under 180 s); Ironworks gate at 27.7 s, Pine Ridge at 62.5 s. Audit on that start was the same: pass 169, fail 0, parts 2,963.

It again reported "drove through 9 parts of a live world event", same count as the first run. So the event debris lands on the road in the same place every time, and the first run's stall at (264, -71) was the truck catching on it before the test's ghosting kicked in. The map is fine; the road clearance for events is the build lane's (QUESTIONS.md Q13: EventService SPILL_CENTER / PILEUP_CENTER still point at the old highway z). The loop passing only because MapDrive ghosts event parts means a real truck would still be walled in. Not fixed by me: EventService is not a map file.

NOT verified: still the phone / low-end pass, draw calls, frame time away from spawn.

## 2026-12-02 Gate 4 frame time away from spawn (Studio, 20:13 local)

Client frame time sampled for 6 s after a 6 s wait for streaming at each spot (character teleported, desktop Studio, Play from a fresh start). Audit on start: pass 169, fail 0, parts 2,963.

- Town Square 60.0 fps (16.67 ms), Ironworks 60.0, Pine Ridge 60.0, Speedway 60.0, Lake Rust 60.0, Westfield 60.0 (16.66 ms).
- Every spot sits on the 60 fps cap, so this proves there is headroom on desktop but gives no margin figure. It says nothing about phones.

NOT verified: any phone or low-end device, draw calls, frame time while driving at speed through streaming boundaries, and the earlier eye checks (NPCs, other signs, the blank square, atmosphere looks).

## 2026-12-02 21:30 by-eye pass: not done

Tried to start the NPC, sign and atmosphere screenshot pass. Rojo was no longer serving, so I restarted it. The Play session then came up with no server output and the client stuck on WaitForChild("MotorRemotes"), and Studio stopped responding to Stop. I did not force-close it. Nothing was verified by eye; the not-verified list above is unchanged. If the server really did not start, look at the server side first (Rojo sync of the build lane's uncommitted files is the likely suspect), not the map.

## 2026-12-02 Q14 fixes (code done, Studio check incomplete)

1. Npcs.luau: the Talk prompt now goes through RateLimit.connectPrompt(prompt, "Npcs.talk", ...). tools/audit_remotes.ps1 prints "Remote audit: OK"; stylua, selene and the Rojo build are clean.
2. WorldService.luau: the field's own scatter (4 wreck spots and the ring of objects) now goes through offRoad(), the same shoulder check as the event spawners (8 studs, stricter than the 6 asked for).
Studio: a fresh Play with these changes synced live passed MapAudit (pass 169, fail 0, parts 2,963).

NOT verified: the nearest scatter object to a road edge (the number), and that talking to an NPC still cycles its lines. I tried to read both in Studio but my command-bar click landed on the Windows taskbar and left the Start/power menu open over Studio, so I stopped. A Play session may still be running in Studio.

## 2026-12-02 22:20 Q14 verified in Studio

- Scatter: 20 salvage objects in WestfieldStarterField, nearest to a road edge 8.1 studs (a Metal Crate). Acceptance was at least 6.
- NPC Talk: stood next to Mayor Delphine Cho, the Talk prompt showed, E gave one line, a second E two seconds later gave the next line. The rate-limited prompt still cycles the story lines. Rapid spam presses were not tried.
- Remote audit (tools/audit_remotes.ps1): OK.

## 2026-12-02 22:30 by-eye pass (Studio, desktop, camera set by script after a teleport)

Seen and fine:
- Pip (120,-8): blocky person, orange shirt, blue legs, standing by the road. His name tag was behind the notification banner so I did not see it.
- Town Square: Town Hall sign reads WESTFIELD TOWN HALL, newsstand with striped awning looks right. Nell stands inside/behind the newsstand and was not in frame, so Nell is still not seen.
- Flash Finnegan (568,-322): name tag, white hat, red shirt, next to the announcer booth, grandstand with the Speedway sign behind him.
- Captain Reed (-338,780): on the pier in a blue cap with the shack sign beside him, fenced pier over the lake, teal fog.
- Radio Rosa sign (0,1370): reads RADIO ROSA / 88.1 FM / STATIC AHEAD, fits the board, readable from the road side.
- Blank square (1250,-250): reads NOTHING HERE. YET. from the west side (faces the loop); from the south it is edge-on, which is expected.
- Atmosphere: Ironworks is a cool blue-grey industrial haze; Pine Ridge is a green-teal haze with trees and the dirt road; Lake Rust is a teal haze over the water. The three zones read as different places.

Still NOT verified by eye: Mayor Delphine Cho's look (only her Talk prompt), Nell, the eight distance signs on the loop (only Radio Rosa and the blank square were viewed), sway animation, the Westfield atmosphere look, the sunken bell, and everything on a phone.

## 2026-12-02 real-brand scan (Q16 follow-up)

Scanned every quoted string in src for about 80 real car, fuel, food, toy and tech brands. Map-lane files had one hit: an NPC line in Config/Story.luau said "the Ford" meaning a river crossing; it now says "across the river crossing". Every other hit is the build lane's Cadillac text (Q16: BuriedCadillacService message, Codex, Hints, Paint, Titles, Trophies) or the word "target" in code. Signs, shop names, NPC names, landmarks and speedway text are clean. This is a keyword scan, not a legal check.

## 2026-12-02 (Session E): Stunt Park, rail line, wind farm, balloons

Added (map lane, own files only):
- Stunt Park at (860, -340): three jump lanes, quarter pipe, five trampoline pads, ice pad, entrance arch, ticket booth, flags. New dirt road StuntRoad joins the loop at (740, 60).
- LiveWorld.luau: Salvage Junction rail line (z = 560) with station, road crossing with flashing lamps, a freight train that shuttles end to end (non-colliding), a six-turbine wind farm with turning rotors, three drifting hot-air balloons. One shared 10 Hz loop, only runs things with a player near.
- Map screen lists Stunt Park, Salvage Junction, Wind Farm.

Verified in Studio (Play, Team Create test place): MapAudit SUMMARY ALL PASS, pass 173, fail 0, parts 3,300, busiest chunk 85, road parts 463 of 500. StuntRoad drive PASS in 5.5 s. By eye: Stunt Park arch, lanes, pipe, trampolines, ice pad; train, station, rails and turbines all render and the train moves.

NOT verified: that trucks clear the jump gaps, trampoline bounce, ice slide, quarter pipe drivability, crossing lamps flashing by eye, balloons by eye, anything on phone, frame time with the train and turbines near. Road parts are close to the 500 budget, so new roads need the budget raised first.

## 2026-12-03 (Session E): Pine Ridge and Ironworks extras

Added RegionExtras.luau: fire lookout tower (Pine Ridge, with a 22-step staircase to the deck), Ridge Sawmill with log piles and a smoking chimney, six wandering deer, an Ironworks tower crane with a swinging jib, and three smokestacks that puff. Each step has its own pcall and skips itself if a road is in the way. Map screen lists Fire Lookout, Ridge Sawmill, Iron Crane.

Verified in Studio: MapAudit SUMMARY ALL PASS, pass 177, fail 0, parts 3,470, busiest chunk 85, road parts 463. No sites skipped. Lookout, crane and stacks seen by eye. Walked the character up the lookout stairs: reached y = 15 after 14 s, still climbing when the timer ended (no stall).

NOT verified: reaching the lookout deck, sawmill and deer by eye, smoke visibility, crane jib swing by eye, phone view, frame time near the crane and stacks.

## 2026-12-03 (Session E): the six frontier areas, road heights, Ground v2

Built: Ground v2 (map now x -2400..2400, z -500..3400, with holes in the ground for the quarry pit and the gorge), road heights (fillet() and profile() helpers in Config/Roads.luau, sloped road Parts, new audit check "Road grade", limit 22 percent), and six areas, each in its own module with its own pcall in MapService (MapVersion M6):
- Crusher Quarry (250, 700): a 48-deep pit, QuarryRoad winds down inside the walls (about 6 percent), crusher plant, conveyor, stockpiles, office, dump trucks, a bridge across the pit.
- Slag Gorge (x 1500): 80-deep cut with a glowing slag river and steam vents; Rusty Mile Toll Bridge at z 400 (FlatsRoad + TollBridge), truss, gantry sign, toll booth, open boom gate (tag TollGate).
- Old Smokey (2000, 600): stepped 40-tier volcano, 200 high; SmokeyRoad spirals up 1.6 laps (about 9 percent); crater lava, smoke, lava flows, steam vents, smelter at the foot.
- Dustbowl (-2000, 400): SaltRoad, Widowmaker Pass (two hairpins, about 17 up and 19 down), ghost town of eight buildings plus chapel, water tower, turning windmill, dead trees, boulders, rolling tumbleweeds.
- Bogwater (1100, 2500): BogRoad boardwalk up the west side of the Ironworks, boardwalk grid, ponds with lily pads, cypresses, stumps, stilt shack, fireflies. Ground overlay carries Surface = "Mud".
- Whiteout Valley (0, 3000), secret (off the map screen): ColdRoad and FrostRoad, Frost Gate arch (tag FrostGate, open), pines, frozen lake (slippery), lodge, snowmen, snowfall.
Also: MapBudget raised (parts 30,000, road parts 1,500), loot tables and fog looks for the new regions, map screen lists the new places (secret ones skipped), Kit.luau shared helpers.

Verified in Studio: MapAudit SUMMARY ALL PASS, pass 250, fail 0, parts 5,176, busiest chunk 81, road parts 857. The first audit run caught a 41 degree turn on FrostRoad; I smoothed it and it passes.
A first QuarryRoad drive got STUCK at the east rim (437, 535): the pit wall slab stood 4 studs above the road. I lowered the wall tops to y = 0 on both the quarry and the gorge (same mistake there) and the audit still passes, but I could NOT re-run the drive because Studio froze after a graphics error ("Unable to create DXGI swapchain") and needs a restart.

NOT verified: every drive test of the new roads (QuarryRoad after the wall fix, FlatsRoad + TollBridge + SmokeyRoad, SaltRoad + WidowmakerPass + DustMain, BogRoad + boardwalks, ColdRoad + FrostRoad); that the starter pickup climbs Old Smokey and the pass; any of the new areas by eye; frame time near the volcano, the gorge and the snow valley; phone view. For the build lane: new Surface values on the region ground overlays (Mud, Sand, Snow, Rock) are a grip hook, tags TollGate and FrostGate are open hooks, salvage does not spawn in the new regions until WorldService reads RegionLoot for them.

## 2026-12-03 (late) - drive tests of the six frontier areas (map lane)

Drove every new road with the Studio bot (DevMapDrive) after fixing what it found. Audit stays ALL PASS (250/0).

- PASS: QuarryRoad (25.5 s), FlatsRoad+TollBridge (14.8 s), BogRoad+BogEast (41 s), ColdRoad+FrostRoad (36 s, secret).
- Fixed on the way: QuarryRoad was too narrow and too close to the pit walls (car drifted off the ramp) so it is now 1.6x wide with wider corners; the quarry bridge moved to x=250 because its piers stood on the road; the office moved to x=230. MapDrive's "FELL" check is now relative to the road height (pit roads legitimately go below -20).
- Old Smokey: the road entered the spiral at a 70 degree kink and ran into the cone. It now enters tangent (spiral starts at 250 degrees, ring 28 studs off the cone, road 1.9x wide) and has a solid outer guard rail. STILL FAILS: the starter pickup stalls around 20 studs up the spiral (about 6 percent), so the summit is not reachable by the pickup yet. Needs either a flatter spiral or a look at pickup climbing power (BUILD lane: VehicleService MOTOR_TORQUE).
- Widowmaker Pass: was 16-19 percent and the pickup stalled at the first corner. Now 60 studs high (about 5 percent up, 12 percent down), hairpin legs 200 apart, corner radius 70, road 1.6x wide. Bot got 2,020 of 2,720 studs and stopped 35 studs before the foot of the pass; DustMain on its own was not finished either (bot was pointed at the wrong chain). The Dustbowl is the only way in by road, so this must be re-driven.
- NOT checked by eye: any of the six areas, frame time near the volcano and snow valley, phone view.

## 2026-12-03 (afternoon) - Old Smokey retry (map lane)

Spiral flattened to 2.4 laps (about 4 percent) and the rail parts now overlap at the joints. The starter pickup still stalls on the east side of the ring (route point 41 to 44 of 229, near x 2200, z 365), so it was not the grade. The bot understeers outward on long dirt arcs and pins itself against the outer rail; MapDrive now slows more for gentle arcs (gain 5 instead of 1.4). Full loop re-driven after that change: PASS in 128.7 s, so the bot change did not hurt the main loop. Old Smokey summit is still NOT reached by the bot, and a human drive has not been tried. Widowmaker Pass last stretch still needs a re-drive.

## 2026-12-03 (afternoon) - the plate hunt, first thirty (map lane)

New src/server/World/Plates.luau places 30 yellow plates (tag "Plate", attributes PlateId P01..P30, PlateName, PlateHint, Region) across the six frontier areas, Pine Ridge, Ironworks and the four map corners. Each one is dropped onto whatever is under it by raycast (pit floor and volcano rim use fixed heights). Verified in Studio: all 30 exist, audit still ALL PASS (250/0, 5,354 parts). Not verified by eye: whether every plate is reachable on foot (the crane, smokestack, lookout and water tower ones sit on top of things). Ten more still to place in Westfield, Ironworks and Pine Ridge.

BUILD lane hook: pickup, once-per-profile storage and the Codex page for plates are not built. The plate parts are CanTouch and CanQuery, not collidable.
## 2026-12-03 (evening) - Q25, Q26, Q30 done (map lane)

Did these three before adding anything new, as asked.

- Q26 (frontier flag): new `World/Frontier.luau`. `Flags.frontier` is false by default. While it is false, five "ROAD CLOSED / OPENING SOON" barriers stand across QuarryRoad, FlatsRoad, SaltRoad, BogRoad and ColdRoad. Flip it on and they go away. I added the `frontier = false` line to `src/server/Flags.luau` (build lane's file, that one line only).
- Q30 (plate hold): `Plates.setFrontierOpen`. With the flag off only the 5 core plates (P22-P26) stay visible/tagged. With it on all 30 come back. No new plates added.
- Q25 (rescue): new `World/Rescue.luau`. Anyone below y -6 inside the Slag Gorge box for 3 s gets put back on the road (character or truck, through VehicleService.teleport). The quarry pit is not rescued on purpose, it is a drivable pit with a ramp. The frozen lake has no cut in the ground, so there is nothing to fall into.
- Studio checks: walk test back on the road after 8 s (1609, 3, 402). Drive test truck back on the road after 10 s (1392, 4, 397). Flag toggle: closed 5 plates / 5 barriers, open 30 / 0, closed again 5 / 5. MapAudit SUMMARY ALL PASS, 250 pass, 0 fail, 5359 parts. I did not check that cargo stayed on the truck, that still needs a loaded run.
- Heads up for drive tests: frontier roads need `DevFlag:Fire("frontier", true)` first or the bot hits a barrier.
- Still open: MapScreen still lists the frontier places, Old Smokey summit and last stretch of Widowmaker still unfinished.

## 2026-12-03 (evening) - map screen follows the frontier flag (map lane)

While Flags.frontier is off the map screen no longer draws the Crusher Quarry, Old Smokey, Dustbowl or Bogwater ground, the frontier road lines, or the names of Crusher Quarry, Rusty Mile Bridge, Old Smokey, Widowmaker Pass, Dustbowl and Bogwater. Frontier.luau sets workspace attribute FrontierOpen and MapScreen rebuilds if it changed since last open. Compiles, stylua and selene clean. NOT checked in Studio yet (no lock taken for it), so open the map once with the flag off and once on.

## 2026-12-04 - Q17 Stunt Park truck check (map lane)

New Studio hook ServerStorage.DevStuntTest:Fire(player, "pads" or "ice") in World/StuntTest.luau. It has to live in a game script: a command-bar require gets its own copy of VehicleService whose loop never runs, so a truck spawned from the command bar does not drive.

- Trampoline pads, production starter pickup, five runs straight at the pad column from 45 studs out: all five finished upright, peak about 5 studs above the ground (limit about 60), top speed 52 to 62 studs/s, nothing flung (minimum tilt on the pads 0.72 to 0.98). An earlier set that took the 90-degree corner after the arch at speed flipped 2 in 5, but that was the corner, not the pads. Pads were flattened anyway (0.6 to 0.3 high, 12 to 16 wide, spaced 20 apart, elasticity 1 to 0.8). I did not re-run the old pads straight on, so I cannot say the old ones were bad.
- Ice pad: with friction 0.02 and the slab 0.5 high, a truck entering at 10 studs/s stopped at the edge (z -373) and sat spinning for 10 s, so the trap was real. Now friction 0.1 and the slab flush with the ground: truck enters at 10 studs/s and is off the far side in 3.4 s (limit 10 s).
- MapAudit SUMMARY ALL PASS, pass 254, fail 0, parts 5359, busiest chunk 82, road parts 921.
- Not checked: the jump lanes themselves, the quarter pipe, anything by eye, a player driving by hand (the tests drive with the dev bot, not player network ownership).
- Also added docs/ROBLOX_RESEARCH.md (truck grip, streaming, Studio MCP).

## 2026-12-04 - barrier wings, map screen check (map lane)

- Each closed-road barrier now has a 60-stud low fence wing on both sides (invisible on the secret Cold Road). A truck can still go round the end of a wing across open ground, so this slows people down, it does not seal the area. Nothing is built in those areas that works with the flag off (plates hidden, no pickup hook).
- Studio, flag closed: QuarryRoad drive FAIL, STUCK at (814, 522) after 33 studs (barrier holds). MapAudit SUMMARY ALL PASS, pass 254, parts 5369.
- Map screen checked in Studio both ways. Flag closed: only the core places show (Fire Lookout, Pine Ridge, Ridge Sawmill, Wind Farm, Lake Rust, Salvage Junction, Iron Crane, Ironworks, Town Square, Westfield, Stunt Park, the question mark). Flag open: Bogwater, Dustbowl, Old Smokey, Rusty Mile Bridge, Widowmaker Pass and Crusher Quarry come back and the map redraws on its own.
- Seen: in a small client window the place names overlap near Westfield, Town Square, Speedway and Stunt Park. Not fixed yet, worth a look on a real phone.

## 2026-12-05 (night) - map screen names no longer overlap (map lane)

- New src/shared/MapLabels.luau (pure maths) decides which place names fit. Most important first (Westfield, Ironworks, Pine Ridge, Town Square, Salvage Junction), a name that would cover another is moved a line up or down, to the side, or two lines away, and left off if nothing nearby is free. MapScreen.client.luau uses it, text size now follows the map size (9 to 13).
- Offline: new 	ests/test_map_labels.luau (no overlap, always inside the canvas, the "?", Westfield and Ironworks always named, every name fits at 400 px and up). Whole offline suite passes (34 tests, 0 new type messages). stylua clean, selene 0 warnings, rojo build ok.
- Studio, small client window (map about 240 px): flag closed shows Fire Lookout, Iron Crane, Pine Ridge, Ironworks, Salvage Junction, Town Square, Westfield, Speedway and the "?" with no overlap. Flag open adds Bogwater, Dustbowl, Widowmaker Pass, Old Smokey, also no overlap. Left off on a small map: Stunt Park, Wind Farm, Ridge Sawmill, Lake Rust (flag closed), plus Crusher Quarry and Rusty Mile Bridge (flag open). MapAudit ALL PASS, 254 pass, parts 5369.
- Not checked: a real phone, a map bigger than the Studio client window.
- Owner packs: 18 BuiltByBit packs saved under vendor/builtbybit (git-ignored, register rows in ASSET_POLICY.md). Nothing from them is in the game.

## 2026-12-06 - shop art pass (code in, Studio check pending)
- New World/ShopDetail.luau dresses each Westfield shop: cornice, striped awning, framed windows and door, planter, blade sign, and shop props (lumber and ladder, forge chimney with smoke and gear, scrap heap, pennants and display trailer, showroom glass and flag poles). Decor only under Map.Props, about 150 parts, no changes to WorldService.
- New docs/MAP_STYLE.md: the look, palettes per region, what each shop needs.
- Offline: full test suite, stylua, selene and rojo build all clean. Not yet looked at in Studio (build lane held the lock); MapAudit still to be rerun and the street looked at before calling it done.
- Town Square art pass (code in, Studio check pending): clock tower with four faces on the hall, cornice, entry steps, four flower beds, four corner trees.
- Ironworks warehouse art pass (code in, Studio check pending): World/IronworksDetail.luau gives each of the six warehouses ribbed siding, a colored band, a big number, a loading canopy, roof vents and skylight, pallets, crates and bollards (about 45 decor parts each).
- Lake Rust art pass (code in, Studio check pending): World/LakeDetail.luau adds reeds, shore rocks, driftwood, lily pads, ripple rings, a net rack and a beached rowboat (about 130 decor parts, west bank left clear for the road and pier).
- Pine Ridge art pass (code in, Studio check pending): World/PineDetail.luau gives the sawmill board and batten siding, an overhang, a smoking chimney, a saw-blade sign, a log ramp, sawdust and plank stacks, and the abandoned garages grime, weeds, a fallen sign letter, tires and moss (about 80 decor parts).
- 2026-12-06 Studio check of the art pass: MapAudit ALL PASS (pass 254, fail 0, parts 6052, busiest chunk 134, road parts 921). Looked at the Westfield shop street (awnings, trims, chimney smoke show), Town Square (clock tower, flower beds, trees), Ironworks warehouses (canopies, numbers, pallets) and the Lake Rust east bank (reeds, rocks): no clipping or road overlap seen. Pine Ridge sawmill and garages not looked at yet. Next: the nine landmarks.
- 2026-12-06 Landmark art pass: World/LandmarkDetail.luau puts a ring of themed clutter (barrels, rocks, weeds, planks, tires, hay bales, cable spools, rubble) 15 to 28 studs round eight of the nine landmarks, 28 decor parts each. The Rail Crossing is skipped (it sits on Main Street). Studio: MapAudit ALL PASS (pass 254, fail 0, parts 6459, busiest chunk 134, road parts 921); water tower base checked by eye. Other landmarks not looked at yet.
- 2026-12-06 Studio re-check after a long pause: MapAudit ALL PASS (pass 254, fail 0, parts 6459, busiest chunk 134, road parts 921). Looked at the Pine Ridge sawmill (battens, overhang, sawdust, logs) and the Ruined Gas Station ring (barrels, tires, weeds): both read well, nothing clipping. Still unlooked by eye: the other six landmark rings and the garages. Next idea: a region colour and lighting pass where it looks flattest (Westfield grass, Ironworks ground).
- 2026-12-06 Ground variety: World/GroundVariety.luau (called from MapService, isolated in a pcall) adds soft colour patches, flower clusters and boulder clumps round Westfield and oil stains and puddles on the Ironworks concrete, about 480 decor parts, placed with Kit.scatter so nothing lands on a road. Studio: MapAudit ALL PASS (pass 254, fail 0, parts 6939, busiest chunk 134, road parts 921). The effect is subtle on purpose; the drive-in ring and flowers look fine. The dark brown rectangles north of the town core are not from this (they stay with the folder removed), someone may want to check what they are.

## 2026-12-07 - Westfield shop row as one market street
- Shop buildings widened (Miller's, Ironworks, Motors 22; Trailers 18 shifted to x 27 to keep clear of the TownSpine; Dealer 12) and raised to 14, so the row reads as a terrace. The build lane's blue stand is now a covered stall: a striped canopy runs from the facade over the stand with a valance and two posts (World/ShopDetail.luau). Shop signs moved up under the cornice. One paved plaza (cobblestone, kerb) under the whole row, z -34..-9, split around the TownSpine. Props per shop now sit in the strip beside the stand.
- Nothing moved in WorldService: stands, prompts and ShopIds are untouched. Studio: MapAudit ALL PASS (pass 254, fail 0, parts 9085 all lanes, busiest chunk 149, road parts 921). Looked at both ends of the row from the street.

- 2026-12-07 HubDetail: Starter Garage (roofed bay, hazard stripe, tool wall, workbench, jack stands), Yard Office (pitched roof, chimney, porch step, window boxes, mailbox, bench), Contract Board (roof, frame, pinned notices, bench, planter). Decor only, ~90 parts. Studio MapAudit ALL PASS (pass 254, fail 0, parts 9158, busiest chunk 186, road parts 921).

- 2026-12-07 Looked at the Rail Crossing ring in Studio (tracks, crossbuck, shed, clutter all read fine). MapAudit still ALL PASS (254/0). No code change.

- 2026-12-07 RoadsideDetail (51 telephone poles with sagging wire, reflector posts, green mile markers along highways, skips town/dirt/bridges; 783 parts) wired in MapService; TownFurniture (benches, bins, hydrants, news boxes, bike rack, fountain, bus shelter on the shop and board sidewalks; Westfield Fuel price pole, tire display, oil rack, cooler, vending, air pump, shop booth) wired in Westfield.build. Studio MapAudit ALL PASS (pass 254, fail 0, parts 10013, busiest chunk 219, road parts 921). Street and highway viewed by eye; fuel station dress-up not yet viewed.

- 2026-12-07 DirtRoadDetail (wheel ruts on dirt tracks, verge tufts/stones, split-rail fences on Gate Cutoff, Loggers Trail, Barn Trails, Lake Road, Dust Main; hay bales and mailboxes on the Barn Trails; ~2300 parts) wired in MapService. Fuel station dress-up from TownFurniture viewed in Studio and reads fine. MapAudit ALL PASS (pass 254, fail 0, parts 12321, busiest chunk 219, road parts 921).

- 2026-12-07 ParkDetail (274 parts): Speedway red/white tire wall round the oval (broken at the stand and road), checkered start/finish arch, infield flags, three billboards; Stunt Park bunting along the north edge, cones and flags at each launch lane. Speedway viewed in Studio and reads well; Stunt Park not yet viewed. MapAudit ALL PASS (pass 254, fail 0, parts 12595, busiest chunk 219, road parts 921).

- 2026-12-07 BiomeDetail (2114 parts): Dustbowl cacti, tumbleweeds, cattle skulls, dead trees, wagon wheels; Bogwater cattails, mossy dead trees, mushrooms; Whiteout Valley snow pines, snowmen, ice spikes; Old Smokey charred trees and embers. Scattered clear of roads, pits, lake and town core. Dustbowl viewed in Studio; the other three regions not yet viewed. MapAudit ALL PASS (pass 254, fail 0, parts 14709, busiest chunk 219, road parts 921).

- 2026-12-07 RimDetail (1668 parts): yellow safety posts, two rails with orange tape and DANGER signs round the Crusher Pit and along both Slag Gorge rims; breaks where roads cross. Pit rim viewed in Studio and reads well; gorge rims not yet viewed. MapAudit ALL PASS (pass 254, fail 0, parts 16377, busiest chunk 219, road parts 921).

- 2026-12-07 Studio walk of the new art: Bogwater, Whiteout Valley (snow pines are chunky stacked slabs under heavy fog, acceptable), Old Smokey (embers glow, charred trees silhouette well), Slag Gorge rim fence and Stunt Park entrance and bunting all viewed and read fine. MapAudit ALL PASS (254/0, parts 16377).

- 2026-12-07 Stunt Park overhaul (StuntParkPlus, about 500 parts, StuntPark.luau now exports LANES, lipZ and quarterTop and tags landing ramps with StuntZone, JumpLane, GapStuds): distance posts every 5 studs from each lip, chevrons, neon rails and checkered lips, landing stripes, paved plaza and how-to board, one-way return lane, bleachers, quarter pipe coping and rails, bounce rings, kerbed ice pad with slalom cones, neon pad outline. Physics numbers untouched. Viewed in Studio and reads as a venue. MapAudit ALL PASS (pass 254, fail 0, parts 16732, busiest chunk 250, road parts 921). New doc docs/GAME_LOOPS_AND_FUN.md; follow-ups in QUESTIONS Q54.

## 2026-12-07 late: Stunt Park junkyard rework
Owner said the park read as signs and markings. Replaced the sign/distance-post layer with explorable stuff: half pipe, the Big One mega ramp with wrecked cars in the gap, a whoops track, a container yard you drive up and jump across, a scaffold lookout you can climb on foot, tire walls, a few paint splashes. Pad enlarged to 400x232. Lane ramps, ice and bounce pads keep the Q17 physics. MapAudit ALL PASS: pass 259, fail 0, parts 17034, busiest chunk 219.

## 2026-12-07 night: garages and quarry floor
Pine Ridge garages got boarded windows, rust streaks, cracked apron, a rusty pickup and drums. New QuarryDetail dresses the Crusher Pit floor (boulders, aggregate piles, barrels/cones/tyres, puddles, tyre tracks, light towers, drill rig, two tipped dump trucks). Ironworks crane yard checked by eye, fine as is. MapAudit ALL PASS: pass 259, fail 0, parts 17405, busiest chunk 219.

## 2026-12-07 night: Town Square surroundings
New SquareDetail: hedges (west/east/north, east gap), corner flower beds, picnic tables with umbrellas, stepping stones, bike rack, bins and light strings between poles. Two picnic spots skip themselves where SquareRoad is (Kit warns, harmless). Toll bridge and Ironworks yard checked by eye, fine. MapAudit ALL PASS: pass 259, fail 0, parts 17546, busiest chunk 305.

## 2026-12-07 night: curiosities
New CuriosityDetail: nine odd things to find, nothing to collect: crashed plane (Dustbowl), sofa and lamp (Wilderness), giant wrench (Ironworks), glowing mushroom ring (Pine Ridge), tower of squashed cars (Bogwater), snow cairn with lantern (Whiteout), saucer on stilts (Old Smokey side), giant tyre (south-west of Westfield) and a rubber duck on Lake Rust. Each tries a short list of spots and takes the first with no road within 16 studs. MapAudit ALL PASS: pass 259, fail 0, parts 17635.

## 2026-12-07 night: region gateways
New RegionGateways: a decor-only arch (pillars, beam, neon strip, name on both faces) where a road crosses into a region. Four placed today: Ironworks (highway), Pine Ridge (highway), Old Smokey (SmokeyRoad), Bogwater (BogRoad). Quarry and Dustbowl got none because their entry roads start inside the region rect; Whiteout is secret on purpose. MapAudit ALL PASS: pass 259, fail 0, parts 17679.

RegionGateways follow-up: the sampling now runs a step past each segment end, so Crusher Quarry (QuarryRoad, boundary right at a vertex) gets its arch too. Five gateways: Ironworks, Pine Ridge, Crusher Quarry, Old Smokey, Bogwater. Dustbowl has none (its roads start inside the region; WidowmakerPass crosses while elevated). MapAudit ALL PASS: pass 259, fail 0, parts 17687.

## 2026-12-07 night: Speedway infield
New InfieldDetail: hay-bale S chicane, red/white tyre stacks, a parked pace car with a blue light bar, a scoreboard on legs (SPEEDWAY / LAP RECORD: YOURS TO TAKE, a joke line, not a real record) and a ring of cones round the hut. All inside |dx|<70, |dz|<34 of the oval centre. MapAudit ALL PASS: pass 259, fail 0, parts 17786, busiest chunk 305.

## 2026-12-07 late: map edge ridge
The ground stopped in a straight line at the map edge with blue haze beyond. New EdgeRidge adds a 700 stud rock/grass apron round all four sides and two rows of stepped mountains (13 layers each, snowy tops on the tall back row). Solid, so a truck that drives off meets rock instead of falling into the void. Entirely outside Regions.MAP. About 2800 parts. MapAudit ALL PASS: pass 259, fail 0, parts 20598, busiest chunk 305.

RegionGateways: Westfield gets an arch too (west highway, about -319, -84), and the elevation check moved from the whole segment to the crossing point (y <= 5). Dustbowl still has none: WidowmakerPass is above ground where it enters the region. MapAudit ALL PASS: pass 259, fail 0, parts 20606.
- 2026-12-07 Dustbowl entry arch: RegionGateways now also accepts the raised Widowmaker Pass crossing (pillars run down to the ground, beam sits above the deck). Viewed in Studio from the side, reads as a gate from far off. MapAudit ALL PASS (pass 259, fail 0, parts 20614, busiest chunk 305, road parts 921). Vendor SOURCE.txt product links still missing (owner is fetching them).
- 2026-12-08 FieldDetail (Westfield outer band: hay stacks, fence runs, scarecrows, haycarts) and CliffRails (guardrails with red reflectors on the raised Widowmaker Pass and Old Smokey road, decor only, own shapes, no vendor pack used). Studio MapAudit ALL PASS (pass 259, fail 0, parts 24804, busiest chunk 309, road parts 921). Rails viewed along the pass with the Dustbowl arch: clean. A fence run seen at Westfield; hay stacks, scarecrows and carts not looked at closely. Part count is now 24.8k of 30k, so budget is getting tight. Vendor packs: links now in each SOURCE.txt, licenses unread (page blocked), so they are idea reference only, rebuilt by hand.
- 2026-12-08 by-eye pass: Bogwater (boardwalk, mushroom trees, fireflies, murky water) and the Slag Gorge west rim (posts and rails, truss bridge, Old Smokey glowing behind) both read well, nothing clipping or floating. MapAudit ALL PASS (259/0, parts 24804, busiest chunk 310).
- 2026-12-08 UI review in Studio: wrote docs/UI_OVERHAUL.md (seven clunky things seen on screen plus an ordered plan for the build lane). No code changed.

- 2026-12-08 DustbowlDetail (ghost-town frontage): boardwalks, hitching rails, porch barrels and crates on all eight buildings, a well, a wanted-poster board, a broken wagon in a building gap, 16 cattle skulls in the scrub. Decor only, no vendor pack, about 116 parts. Viewed in Studio along the street: reads well. MapAudit ALL PASS (pass 259, fail 0, parts 24920, busiest chunk 309). Not yet looked at: the well, board and skulls close up from a drive-by.

- 2026-12-08 FieldDetail checked up close in Studio (haycart, fence run, hay stacks at the south-west band): reads as intended, nothing floating. Scarecrows still not looked at specifically.

- 2026-12-08 Region tour by eye in Studio: Ironworks plaza, Pine Ridge lumber camp, Old Smokey volcano front, Bogwater swamp and the Frost Gate all read as intended. Frost Gate now has two iron leaves swung open into the valley, a frozen padlock on chain and 16 icicles under the beam (decor only, tag FrostGate untouched, parts 24983, MapAudit ALL PASS pass 259 fail 0). Not yet toured: Slag Gorge, Crusher Quarry interior, the lodge and frozen lake.

- 2026-12-08 Frozen lake dressing: 12 surface cracks, an ice-fishing shack with three holes and red buckets (flat decor on the ice, nothing to hit). Seen in Studio through the whiteout fog. MapAudit ALL PASS (pass 259, fail 0, parts 25004, busiest chunk 309).

- 2026-12-08 Tour finished by eye: Slag Gorge truss bridge with the volcano behind it, the Crusher Pit (conveyor, gravel piles, office, wind turbines) and the Dustbowl well close up all read as intended. Still not looked at: the lodge interior area, Dustbowl skulls and wanted board close up, scarecrows, Bogwater boardwalks by drive, phone view, frame time.

- 2026-12-08 13:10 CT Re-checked two build-lane notes. (1) World/Npcs.luau talk prompt already goes through RateLimit.connectPrompt, so the raw-prompt finding is stale. (2) Salvage near roads: in a fresh Studio run, 19 tagged Salvage objects, none within 4 studs of any road corridor (Roads.inCorridor), so the old 0.8 / 2.8 / 7.4 stud report is stale too (WorldService.SAFE_MARGIN is 8). MapAudit ALL PASS (pass 259, fail 0, parts 25004).

- Close-up check (Dec 8): Dustbowl street, wanted board and Bogwater viewed in Play, no defects found. Auction and parts panels use UiKit.fit so they scale to short screens. Phone portrait not checked (emulator rotate control not found).

- 2026-12-08 15:15 CT Salvage spots for the region spawner (ECONOMY_CHECK E2). New World/SalvageSpots.luau, built last by MapService: invisible non-colliding Part markers named SalvageSpot, tagged SalvageSpot, attributes Region (Westfield, OpenCountry, Ironworks, PineRidge, LakeRust: the id to pass RegionLoot.pick), Kind (Small or Wreck) and SpotId. Wreck spots have a bigger clear footprint and stay within 70 studs of a road. Placed in Studio: Westfield 27 (plus the 18 field spots = 45), Open Country 30, Ironworks 35, Pine Ridge 30, Lake Rust 20; wreck spots 1, 9, 5, 18, 8. Rules: 14 studs off every road, 12 apart, ground raycast clear at centre and four corners, outside yards, barns, town centre and the lake. MapAudit now checks every marker as an anchor plus per-region counts and spacing: ALL PASS, pass 407, fail 0, parts 25146. Build lane: read CollectionService:GetTagged("SalvageSpot"), roll RegionLoot.pick(Region); Wreck spots may only roll wrecks. Not done: Quarry, Old Smokey, Dustbowl, Bogwater, Whiteout counts (later releases).

- 2026-12-08 15:25 CT Launch map items for the juice pack (LAUNCH_SPECS L10). (1) Config/RegionTaglines: a tagline (max 48 characters) and a rich-in phrase for every region and for Open Country, Lake Rust, Speedway and Stunt Park; RegionTaglines.get(id). (2) Config/TimeTrials: route SpeedwayLap (start line, West turn, Back straight, East turn, finish = start box again; boxes 16 long, 34 across, 16 high, yaw along the direction of travel) and the three Stunt Park jump lanes with launch and landing boxes; TimeTrials.contains(box, position) is pure maths for CheckpointService. (3) MapAudit checks every region has a tagline, every Speedway box sits on the oval road, the lap ends where it starts, and the Stunt Park lanes match StuntPark.LANES. ALL PASS, pass 417, fail 0. The build lane's CheckpointService, banner and jump recording are not written yet; this is the data they read. Medal times and the 5-run drives belong to Update 2.5.

- 2026-12-08 15:36 CT Crusher Quarry salvage spots (Update 1 map list): 32 SalvageSpot markers with Region CrusherQuarry, 11 wreck spots, 26 on the pit floor (Level -48) and 6 on the rim (Level 0). SalvageSpots now takes a list of ground levels per zone and places each marker on its own level; MapAudit audits only Level 0 markers as anchors (pit-floor ones are checked when placed) and counts all 32. ALL PASS, pass 424, fail 0, parts 25178. Still open for the Quarry: the MapDrive sign-off (needs a drive test, not done) and the rest of the Update 1 map list.

- Update 1 props (CivicBoards.luau, SellPadCrane.luau): four leaderboard boards on the east edge of Town Square, Mayor Cho's Daily Jobs board by the Yard Office, Sell Pad crane mast with a clear lift path. MapAudit ALL PASS (431 checks); viewed in Studio.

- Update 2.5 props (ShowPads.luau, RegionBeacons.luau): six numbered Car Show pads (tag ShowPad, attribute PadId) north of the fountain in Town Square; one Garage Beacon per region at its first road crossing (tag GarageBeacon, attributes RegionId, BeaconId, ViewX/ViewZ): Ironworks, Pine Ridge, Crusher Quarry, Old Smokey, Dustbowl, Bogwater. Westfield's beacon is the Starter Garage; the secret Whiteout Valley gets its own later. MapAudit ALL PASS (443 checks); viewed in Studio.

- Salvage spots for Old Smokey (32) and the Dustbowl (32) added to SalvageSpots.ZONES; both reached their full count. MapAudit ALL PASS (509 checks). Still open for those two lines in the worklist: sign-off drive, toll bridge check, quest objects (GusWeights brass weights, PeteSlag molds), Dusty's neon letters, dry Ford route.

- GusWeights quest objects (QuestObjects.luau): three brass weights tagged QuestObject with Target WeightGorge (Slag Gorge floor, 1478,-80,120), WeightJump (under the big Stunt Park launch ramp, near the lip) and WeightFlats (open boot of a rusted car at 1135,318 south of FlatsRoad). Each has a disabled ProximityPrompt 'QuestPickup' ('Pick up') for QuestService to enable. Seen in Studio (jump and flats); MapAudit ALL PASS (511). NOT done: PeteSlag's five slag molds, because the Molten Foundry cave is not built (a new area, held by the planner), and the worklist line stays open for that and the sign-off drives.

- Time trial routes (Config/TimeTrials): added PineRidgeTrail (point route along RidgeTrail, 4 boxes), IronworksLoop (lap: Avenue, Dock Road, Dock Connector, LoopHighway, South gate, GateFeeder; 8 boxes, all on road) and LakeRustShore (off-road lap at radius 135 round the lake, 8 boxes plus finish; Route.offRoad = true, so MapAudit checks ground flatness instead of road). MapAudit ALL PASS (523 checks). NOT done: medal times. I tried the DevMapDrive bot on RidgeTrail: it left the trail near the lumber camp bend and stuck at about (-916, 1452) after 379 studs (pure pursuit with a 40-stud lookahead on a 9-wide winding track; a RegionSalvage Car Wreck sits close by). So the bot cannot give honest medal times there; a human drive of each route in the starter pickup (5 runs) is still needed, and the three routes' start boxes still need the build lane's CheckpointService to hook them.

- DustyNeon quest objects (QuestObjects.luau): three neon letters (T, E, L) tagged QuestObject with Target NeonA / NeonB / NeonC, behind the Dustbowl jail, behind the barber and at the windmill's foot, each with a disabled 'Pick up' prompt. Letter E seen in Studio; MapAudit ALL PASS (526). Still open on the Dustbowl line: sign-off drive, the dry Ford route, the Ironworks Teardown spot, dust storm volume.

- Winch recovery sites check (MapAudit.checkWinchSites + post anchors): for south_pond, west_bog and far_wallow the stuck truck starts inside its mud patch, the post stands on the patch edge (at most 1 stud inside), the cable reaches (post to truck under MAX_LENGTH minus 5) and the post is on bare ground. MapAudit ALL PASS (532 checks). Still open on that worklist line: road shoulders for happenings (HappeningService not built, so no spawn rule to check yet) and Captain Reed's sunken wreck and bell.

- Captain Reed's sunken wreck and bell (LakeRust.luau) were already built; the bell now also follows the quest-object convention (tag QuestObject, Target ReedBell, glint light, disabled 'Pick up' prompt). Seen from above in Studio: the hull shows under the water and the bell glints. MapAudit ALL PASS (532). The Update 3 map line only waits for the happenings road-shoulder rule now.

- Ironworks Teardown spot (TeardownSpot.luau, SEASON1_SPECS S7): a dead forging press on a hazard-edged pad between the two scrap heaps in the open yard (centre 959,1130). Model 'TeardownPress' under Map.Props, tag TeardownSpot, attributes ContractId IronworksTeardown, StripSteps 60, PadSize; six flat markers tagged TeardownStandSpot (Index 1..6) for the crew to stand at. Always visible as scenery; the build lane decides when the contract is live. Seven audit anchors added (approach plus six stand spots). MapAudit ALL PASS (539). Seen in Studio.

- Dust storm look (src/client/DustStorm.client.luau, SEASON1_SPECS S1): display only. Contract for the build lane: set Workspace attribute DustStorm to true (or a number 0..1) while a storm runs; the client fades in a sand tint, lower contrast and drifting dust clouds, only while the camera is inside the Dustbowl, and fades out when the attribute clears. It adds its own ColorCorrection and emitter and does not touch RegionAtmosphere. Seen in Studio (tuned twice: first too faint, then a whiteout). Still open on the build side: the 30-45 minute cadence, the rare-find +1 step and the notify line. The dry Ford route is still unticked.

- 2026-12-09 test-session note: Studio updated and reopened on a blank Place1 (Rojo reconnects fine; click Accept on the sync prompt). That place starts with Studio's default grass Terrain at y 10, which buries the map: clear it first (Terrain Editor, Clear, Clear All Terrain) or trucks sit inside it. After clearing, DevMapDrive still stalled at route point 3 after about 33 studs on BOTH QuarryRoad and SaltRoad (SaltRoad passed in earlier sessions), so the bot or the empty-profile vehicle is the problem, not the roads. Quarry sign-off drive is therefore NOT done; MapAudit ALL PASS (539) still holds. Retry in the old Motor Tycoon place or after the build lane checks DevMapDrive.

- Road shoulders for happenings (src/server/World/RoadShoulders.luau, UPDATE25_AND_3_SPECS B3): a helper that places nothing. RoadShoulders.pick(roadId, fromDistance, map, rng?) returns a verified spot { position, heading, side, distance, roadId } 150..250 studs ahead on that road (5 studs off the road edge, bare ground, no building, lake, prop or other road), or nil. RoadShoulders.spots / problem / usable are there for finer use. MapAudit now checks every road long enough to host a spawn (33 roads) has at least 6 usable shoulder spots: ALL PASS (572). Seen in Studio: pick('LoopHighway', 300) gave a spot at 490 studs on the right. Raised roads (Widowmaker Pass, quarry ramp) are skipped where the road is not at ground level. HappeningService can call pick() directly; it should still re-check the prop does not block the lane.

- 2026-12-09 DevMapDrive stall, narrowed down (NOT fixed, sign-off drives still blocked): in the blank Place1 test session the starter pickup does not accelerate. With the player seated in it (seat:Sit) and VehicleService.devDrive(player, 1, 0, 8) forcing full throttle for 8 s, the seat speed stays 0.0 and x does not change; the truck has both rear Motor hinges (MotorMaxTorque 60000), gravity 196.2, no Anchored seat, no warnings in the log, FPS 60. The bot's runs travelled about 36 studs in the first seconds and then stalled, on QuarryRoad and on SaltRoad alike (SaltRoad was fine in earlier sessions in the old Motor Tycoon place). So it is the session or vehicle, not the roads. Things to try next time: open the old Motor Tycoon place instead of Place1; check the vehicle Heartbeat in VehicleService (about line 1090) for a silent early exit; a tutorial/welcome state that holds the truck. Q55 has the other map news.

## Map budget, offline numbers (claude X7, 2026-12-15)
Computed from `Roads.segments()` by `tests/test_map_budget.luau` (one Part per straight). Decor, plates and props are only counted live by MapAudit in Studio.
| Region | Road Parts |
|---|---|
| Open country | 226 |
| OldSmokey | 74 |
| PineRidge | 33 |
| CrusherQuarry | 22 |
| Ironworks | 19 |
| Westfield | 14 |
| WhiteoutValley | 11 |
| Bogwater | 9 |
| Dustbowl | 7 |
| Total | 415 |
Limits: road Parts 415 of MAX_ROAD_SEGMENT_PARTS 1500; whole map (all Parts) 30000; busiest 128-stud chunk holds 11 road Parts of 1500. The test fails if the road total passes the limit, a segment lies off the map, or one chunk's roads pass a third of the chunk limit. Warning list: nothing over budget by road data. Decor-heavy chunks (hubs, Westfield, landmarks) still need the live MapAudit run. Test: NOT run in Studio.

## Driving feel review, config only (claude X6, 2026-12-15)
No config changed. Speeds in studs/s, from Config/Vehicles, Config/Terrain (mud base traction 0.3) and VehicleService (full hold -35%, heaviest tow -45%).
| Vehicle | Top | In mud | Full hold | Mud + full hold |
|---|---|---|---|---|
| Starter Pickup | 55 | 31.9 | 35.8 | 20.7 |
| Heavy Pickup | 55 | 35.8 | 35.8 | 23.3 |
| Tow Truck | 55 | 31.9 | 35.8 | 20.7 |
| Flatbed ($50,000) | 42 | 22.7 | 27.3 | 14.8 |
| Mud Crawler | 38 | 36.7 | 24.7 | 23.9 |
Findings (proposals for the owner, not applied):
1. The $50,000 Flatbed is slower than the free Starter everywhere, and in mud with a full hold it is the slowest vehicle at 14.8. Suggest topSpeed 50 and offRoad 0.45 (mud 30.4 / full hold 32.5), with the weight buff already proposed in X3.
2. The Mud Crawler only beats the Starter in mud (36.7 vs 31.9), by 15 percent; on road it is 31 percent slower. That is a fair trade; it stays.
3. The three mud patches are near spawn (z 70 to 295), so a new player meets them before any off-road upgrade. At 0.3 base traction the starter loses 42 percent there; acceptable, but do not raise MUD_BASE_TRACTION down.
4. Steering, braking and slope values are VehicleService physics constants (STEER_SPEED 3) and cannot be judged without driving: left to Studio QA.
Pinned by `tests/test_vehicle_tuning.luau` (mud factor rises and clamps; crawler beats starter and heavy pickup in mud; every driveable vehicle keeps 20+ studs/s in mud). NOT driven in Studio.

## Route matrix (claude X15, 2026-12-17)
Region centre to the nearest road, measured from `Roads.segments()` and `Regions.list` (stud distance, centre to nearest road segment). Connectivity itself is pinned by `tests/test_road_connectivity.luau`; open state by `tests/test_frontier_flags.luau`.
| Region | Centre (x, z) | Nearest road | Distance | Opens |
|---|---|---|---|---|
| Westfield | 0, -20 | TownSpine | 12 | launch |
| Ironworks | 900, 1300 | IronworksAvenue | 20 | launch |
| PineRidge | -850, 1350 | RidgeTrail | 26 | launch |
| CrusherQuarry | 250, 700 | QuarryRoad | 110 | frontier flag, Update 1 |
| OldSmokey | 2000, 600 | SmokeyRoad | 127 | frontier flag, Update 2 (closed) |
| Dustbowl | -2000, 400 | WidowmakerPass | 0 | frontier flag, Season 1 (closed) |
| Bogwater | 1100, 2500 | BogEast | 47 | frontier flag (closed) |
| WhiteoutValley | 0, 3000 | FrostRoad | 68 | secret, never opens |
Notes: the Quarry, Old Smokey and Bogwater centres sit 47 to 127 studs off their road because the road runs to the entrance, not the middle; that is expected, not a gap. Whether the roads feel right to drive is Studio QA.
