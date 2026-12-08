> READ FIRST (2026-12-08): docs/GAME_BIBLE.md is the top plan for every lane (vision, pillars, rules, decisions) and docs/SYSTEMS_SPEC.md says how every system works. Where this file disagrees with the bible, the bible wins. **Your next jobs, by release: docs/LANE_WORKLIST.md ("Map" lines). Most urgent: salvage spots in the launch regions (docs/ECONOMY_CHECK.md E2, a launch blocker).**

# Map lane (a third chat, planner-created 2026-12-01)

Three lanes share one repo (origin/main, private GitHub) and one Roblox Studio:
- PLANNER chat: docs only (PLANNER.md, QUESTIONS.md, RESEARCH.md, IDEAS.md, LAUNCH.md, this file).
- BUILD lane: gameplay systems (src/server/Services/*, src/client/*, shared Config except the map files below).
- MAP lane (you, if you are reading this as the map builder): the world itself. Terrain, roads, regions, landmarks,
  props, lighting, streaming and map performance.

## Why this lane exists
Today the whole world is a starter field of Parts around the origin built inside WorldService.luau (789 lines). The
Westfield, Ironworks and Pine Ridge regions in docs/WORLD_LAYOUT.md do not exist yet. Exploration, secrets,
regional wreck tables and landmarks (PLANNER item Z) all need a real map. Lumber Tycoon's heart is a big open map you
drive across, with places worth going to.

## File ownership (avoid merge fights)
MAP lane owns, and builds mostly NEW files:
- src/server/World/*.luau (new folder: MapService.luau, Ground.luau, Roads.luau, Westfield.luau, Ironworks.luau,
  PineRidge.luau, Props.luau, Landmarks.luau, GhostRoute.luau, MapAudit.luau)
- src/shared/Config/Regions.luau, Roads.luau, Landmarks.luau, MapBudget.luau
- docs/WORLD_LAYOUT.md, docs/MAP_STATUS.md (new: your log, same format as HANDOFF: built, VERIFIED, NOT verified, next)
BUILD lane owns everything else. Shared touch points, keep them tiny and say so in the commit message:
- src/server/init.server.luau: ONE line to require and start MapService.
- WorldService.luau: when the map lane moves a hub object (shop, dealer, garage, office, board, station) it changes
  only the Vector3 in the makeX call (lines near 396-404). Move hubs only if the new spot is better, and re-run the audit.
- Terrain.luau (mud patches) and Barn.luau (barn spots) coordinates may be changed only with a MapAudit run proving
  nothing breaks.

## Hard constraints: existing anchors must stay valid
Read these before building and keep them reachable, on ground, and not inside a building or road lake:
- Spawn and hubs around the origin: dealer (0,0,-30), shops at x -50/-25/25/50 z -30, garage (45,0,0), yard office
  (-45,0,0), contract board (0,0,-55), sorting station (-12,0,20), pickup delivery (45,0,22).
- Player yards z -160..-240, x -130..144 (Yard.luau, 16 slots, spacing about 70, pad up to 64 studs).
- Mud patches in Config/Terrain.luau (South Pond, West Bog, Far Wallow). Mud must stay off roads to shops.
- Barn spots in Config/Barn.luau: (214,180), (-263,96), (49,-276).
- Event anchors (Cargo Spill, Highway Pileup at about (-110,0,-70)), Night Wreck spots, Storm Wreck spots, Buried
  Cadillac flats (Far Wallow area), Salvage field ring radius about 105 and 160 around the origin.
- Studio dev hooks teleport to these. Do not rename Workspace objects the services look up (Yard_<userId>, Field,
  barn and wreck model names). grep before renaming anything.
Write src/server/World/MapAudit.luau and a Studio hook DevMapAudit that raycasts down at every anchor above and prints
PASS or FAIL with the name and position. Run it after every change. It is the acceptance test for the lane.

## How to work (same rules as the build lane)
1. git status and git log -5 first; the other lane may have uncommitted edits. Commit ONLY your own files
   (git add <paths>), small commits, git pull --rebase origin main, then git push origin main. Never force push.
2. Studio is ONE GUI shared by both lanes. Use the lock file docs/STUDIO_LOCK.md: before any Studio click, read it.
   If it names another lane and is under 30 minutes old, do code and docs work instead and test later. To take the
   lock write "owner: map, since: <UTC time>", commit and push it; release it (write "owner: none") when finished.
   Never Ctrl+S in a fresh place (publish dialog); never publish; no credentials; no spending.
3. Build in code with Rojo (version controlled). Prefer Models per region with ModelStreamingMode Atomic.
   StreamingEnabled must be on (set it in default.project.json Workspace properties and note it in MAP_STATUS.md).
   Keep decor anchored, CanCollide false when not needed to drive on, CanTouch and CanQuery false on decor,
   CastShadow false on small props, box collision for debris. Never place unanchored parts in the map.
4. Budgets (MapBudget.luau, check with MapAudit): first pass under 12,000 parts total, under 1,500 parts in any one
   128-stud chunk, one road segment is one Part (long, flat) not many small ones, trees are one MeshPart-or-cylinder
   pair, no Terrain voxels at runtime (slow, hard to version).
5. Verify with screenshots from Studio (overview, drive along each road, mobile emulator view) and with the audit.
   Label unverified items honestly in docs/MAP_STATUS.md.
6. Do not change gameplay balance. If the map needs a gameplay hook (a Landmark prompt, a spawn table), write a
   Q entry in QUESTIONS.md for the build lane, or build it yourself only for item Z (below).

## Map queue (do in order, each with acceptance tests)
M1 Skeleton, ground and the loop highway (READY). Create MapService (started from init.server), Config/Regions.luau
   (region id, name, center, size, color theme, ambient sound id slot), a large flat ground plate or tiled plates
   under the whole 3000 x 3000 stud map (origin region Westfield south-center, Ironworks north-east, Pine Ridge
   north-west, per WORLD_LAYOUT), invisible kill-floor wall or map-edge fence, and a 2-lane loop highway connecting
   them (gentle curves, no steep grades, trailer safe, one Part per straight, slightly raised kerb optional). Roads
   are gray, dirt shortcuts are brown and set a Part attribute Surface = "Dirt" (a future grip hook).
   Acceptance: DevMapAudit all PASS; drive the starter pickup (DevDrive) from Westfield to Ironworks to Pine Ridge and
   back without falling off or getting stuck (log time, target under 3 minutes edge to edge); screenshot overview.
M2 Westfield town (READY after M1). Main Street along the hubs, building facades with real signs matching shop names,
   a yard ring road reaching every yard slot within 20 s, the starter field kept as is, fuel station and garage props,
   sidewalks and lamp posts (lamps only glow at night: hook Lighting.ClockTime, cheap PointLights capped at 40).
   Acceptance: audit PASS, every hub reachable by road, no building overlaps a yard pad, screenshot day and night.
M3 Ironworks district (READY after M1). Gate road, two scrapyards (one open, one locked placeholder for tier 1 with
   a Part attribute RequiresTier = 1 that the build lane can enforce later), warehouse row with loading docks,
   wide roads for the flatbed, the Cargo Spill anchor on the gate road. Heavy industrial palette.
   Acceptance: audit PASS, the Cargo Spill event spawns on the gate road (use DevStartEvent), screenshot.
M4 Pine Ridge (READY after M1). Forest highway then narrow dirt trails, mud patches kept off the route to any shop, the
   barn clearing with a clue sign, abandoned garage cluster, a hidden merchant clearing (empty for now, tag
   "MerchantSpot"), forest made of cheap cylinder-and-cone trees in chunked Models. Keep every barn spot reachable by a
   trail within 40 studs. Acceptance: audit PASS, drive to each barn spot, part count under budget, mobile
   emulator frame rate screenshot.
M5 Landmarks and item Z (READY after M2 to M4). Place 9 landmarks (water tower, drive-in sign, ruined gas station,
   radio mast, lighthouse-like grain silo, collapsed bridge, quarry edge, wind turbine, old rail crossing), 3 per region,
   tag each "Landmark" with attributes LandmarkId and DisplayName. Then implement PLANNER item Z fully (Regions spawn
   tables, discovery by 30 stud proximity once per profile in discoveries, Codex Places group, "Explored n/9" HUD line).
   Acceptance: see item Z in PLANNER.md.
M6 Secrets props (READY after M5). Props and routes for PLANNER secrets: radio static sign, ghost car route (a closed
   path of waypoints along the highway as Attachments or a Config list for a later driverless car), vault door prop in
   the Scrap Exchange basement, Crusher Pit area with a toll bridge, the blank map square marker, lake with the developer's
   lost truck. Props only; the build lane adds behavior from PLANNER S1 rest. Acceptance: audit PASS, each prop
   reachable, clue visible but ambiguous.
M7 Atmosphere and polish (READY after M2 to M4). Per-region ambient color grade and fog, wind sound slot, day and
   night lamp behavior, road signs with distances, a simple map screen UI is a client item: write it as a Q for the
   build lane or do it yourself in src/client/MapScreen.luau if the build lane has not touched it.
M8 Performance and mobile (do alongside, final pass after M6). Streaming on, Atomic region Models, part counts
   under budget, shadows off on small props, one low-end mobile emulator pass, document draw call and part counts.
   Acceptance: numbers in MAP_STATUS.md under the budgets.

## What a great map gives the game (design intent, from the research)
Biome-native rarities (LT2), landmarks at fixed distances (A Dusty Trip), a road network where mud never blocks the way to a
shop, every landmark a reason to stop (salvage, shop, clue, or event anchor), and places that look different at a glance.
