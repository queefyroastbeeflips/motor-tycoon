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
