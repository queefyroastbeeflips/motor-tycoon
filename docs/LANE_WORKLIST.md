# LANE_WORKLIST: what each lane builds for each release (planner, 2026-12-08)

READ FIRST: GAME_BIBLE.md section 27 says what ships when; the spec docs say how. This file pulls every task out of
those specs and sorts it by lane, so the map and art lanes can work ahead of the build lane instead of waiting.
Each line names the spec section that has the detail. Tick items here (`[x]`) when they are done and verified.
Rule of thumb: map and art work for a release should be ready one release ahead, so the build lane never waits.

---

## Launch (gates green)
**Build**
- [~] LAUNCH BLOCKER: region spawner, richness, Aluminium (ECONOMY_CHECK E2, E3, E6c): BUILT 2026-12-08
      (RegionSpawnService, Config/RegionEconomy; flags regionSpawner, regionRichness), offline tests pass; needs a
      Studio check (HANDOFF 2026-12-08 ~17:30)
- [~] Contracts and convoys scale with tier (ECONOMY_CHECK E6b): BUILT, needs a Studio check
- [~] Yield also on Storm, Ghost, Radio wrecks (ECONOMY_CHECK E1): BUILT, needs a Studio check
- [~] Objective chain new order (LAUNCH_SPECS L11): BUILT 2026-12-08, needs the stranger test
- [~] Daily streak pauses (BUILT 2026-12-08, DailyService); [x] Crusher/Bench hidden until flags (already built: Shops needsParts/needsRestore)
- [~] BUILT 2026-12-08, need a Studio check: L1 combo, L2 FULL LOAD (+ stamp), L9 Flip truck and Bring my truck,
      L10 arrival banner (HANDOFF ~19:15, ~19:50, ~20:20)
- [~] Also BUILT 2026-12-08: L7 time estimate on the goal line, L8 lost-and-found never auto-sells; L9 while-away
      already existed as join toasts
- [~] L6 badges: BUILT 2026-12-08 (BadgeAwardService, 25 of 29 hooked), waiting on Parker to create the badges and paste the ids
- [~] L10 Speedway lap clock and Stunt Park jump distance: BUILT 2026-12-08 (CheckpointService, flag timing), need a Studio drive
- [~] L7 goal pin: BUILT 2026-12-08 (Config/Pin, remote PinGoal, save v14 pinnedGoal), need a Studio check
- [~] L4 settings panel: BUILT 2026-12-08 (Config/Settings, SettingsService, SettingsUi; 6 of 10 settings shown,
      the rest wait for something that uses them), need a Studio check
- [~] L5 minimap: BUILT 2026-12-08 (Config/Minimap, Minimap.client; plain text/shape icons until art), need a Studio check
- [~] L3 headlights (auto at dusk, L / ButtonY / Lights button), dust and mud spray, lower engine note with a full
      bed: BUILT 2026-12-09 (flag headlights), need a Studio check
- [~] First-time tips (bible 22.9, 6 tips once each, setting "First-time tips"): BUILT 2026-12-09 (flag firstTips)
- [~] Codes (Settings > Codes; LAUNCH, SCRAPPY), Crew Member plate frame (needs GROUP_ID), V8 Monster engine (T4),
      personal bests on the Stats panel (lap, jump, biggest sale), horn (code ready, needs a sound): BUILT 2026-12-09
- [ ] Parker: docs/OWNER_SETUP.md (badge ids, group id, horn sound id, squat decision; recommended: no squat at launch)
- [x] Clean-up: Config/Vehicles stale prices (PLANNER): matched to Shops 2026-12-09, test_vehicle_prices keeps them so
**Map**
- [x] Salvage spots in Westfield (45 incl. the field's 18), Open Country (30), Ironworks (35), Pine Ridge (30),
      Lake Rust (20); MapAudit counts them (ECONOMY_CHECK E2)
- [x] Speedway and Stunt Park checkpoint boxes for the timing core (LAUNCH_SPECS L10)
- [x] Region taglines for the arrival banner (DETAILS_BOOK 12), including what each region is rich in
**Art**
- [ ] Aluminium and Aluminium Bundle look (bed and pile visuals, Config/CargoLook)
- [ ] FULL LOAD rubber stamp, combo label styles, horn and headlight parts on every truck, dust and splash particles
- [ ] Minimap icons (you, truck, Dealer, yard, goal star, wreck dot, gold wreck dot)
- [ ] Badge icons (DETAILS_BOOK 5) for Parker to upload
**Parker**
- [ ] Run A in Studio (TIMED_RUN), the stranger test, the phone test, badges in Creator Hub

## Update 1 "Cars are the Trees"
**Build**
- [ ] Turn-on tests with the three flags (UPDATE1_SPECS U1), saved pity (U2), Sell Pad show (U3), crusher
      cinematic (U4), daily jobs (U5), per-area open list (U6), leaderboards (U7), rare wreck announcements (U8)
- [ ] Brass for the Quarry (ECONOMY_CHECK E3); lost-and-found never auto-sells (LAUNCH_SPECS L8)
**Map**
- [ ] Crusher Quarry sign-off (MapAudit, MapDrive) and 32 salvage spots
- [x] Four leaderboard boards in Town Square; Mayor Cho's job board outside the Yard Office
- [x] Sell Pad crane arm prop with a clear lift path over the pad
**Art**
- [ ] Rarity glows and icons (colour-blind safe: icon plus name), part name plates
- [ ] Sell Pad magnet crane, coin pop, crusher press slam animation and cube
- [ ] Brass look; Hollis Voss and quest-item props for HollisHeavy (needed in Update 2)

## Trading (flag `trading`, ships OFF; TRADING_SPEC.md)
**Build**
- [~] BUILT 2026-12-09: Config/Trade + tests, TradeService, TradeLocks, six remotes + limits + REMOTES.md rows, TradeUi.client,
      `allowTrades` setting (hidden until on). Needs the two-account Studio test before the flag turns on
- [ ] Plinth service (one car per plinth, owner and vehicle name, put away when the owner leaves); 3D vehicle preview in the window;
      persistent moderation log; Robux vehicle `acquired` stamp in the shop when such vehicles exist
**Map**
- [ ] Trading Plaza near spawn: 6 numbered trade pads, 4 display plinths, notice board, benches (TRADING_SPEC "Trading Plaza")
**Art**
- [ ] Pad and plinth models, notice board, "Trade" icon (TRADING_SPEC "Trading Plaza")
**Parker**
- [ ] Two-account Studio test of every kind (item, part, paint, vehicle), then say when to turn `trading` on

## Update 2 "Build and Restore"
**Build**
- [ ] Hands-on restoration with save migration (UPDATE2_SPECS R1), First Start (R2), restored cars and Restore Hall
      (R3), trusted friends bolting (A1), Yard Builder blocks (B1), lamp/sign/shelf/paint/rust (B2), likes (B3),
      limits (B4), Completion % (C1)
- [ ] Story quest system and quests GusWeights, PeteHeatTest, PeteSlag, HollisHeavy (SEASON1_SPECS Q)
- [ ] Old Smokey open (O1)
**Map**
- [ ] Old Smokey sign-off, toll bridge, 32 salvage spots; quest objects for GusWeights (three brass weights) and
      PeteSlag (slag molds) placed and tagged
- [ ] Restore Hall display pads in the yard layout (4 pads)
**Art**
- [ ] Restoration ghost outlines; the four visual stages per class; First Start smoke and headlight flash
- [ ] Yard Builder pieces (Cube Block per cube class, Tire Stack, Steel Beam, Sheet Wall, Arch, Stairs), lamp, sign,
      display shelf; rust tint finish
- [ ] Dialogue panel portraits for Gus, Cinder Pete, Hollis (and every later quest giver)
- [ ] A clip of a First Start for the patch notes

## Update 2.5 "Friends and Legends"
**Build**
- [ ] Crews with MemoryStore presence and Join (UPDATE25_AND_3_SPECS A1), Shared Haul (A2), LegendService (A3),
      time trials with ghosts (A4), Car Show (A5), Garage Beacons (A6)
**Map**
- [ ] The Pine Ridge sawmill: storm drain grate with the faded red wrench, trap door, hidden room with three plates
- [ ] Three time trial routes (Pine Ridge Trail, Ironworks Loop, Lake Rust Shore) with checkpoint boxes; the map
      lane drives each 5 times in the starter pickup and writes the medal times
- [x] Six Car Show pads in Town Square; one beacon per region (Westfield uses the Starter Garage; Whiteout later)
**Art**
- [ ] Quest items (Spark Plug Tin, Brass Gauge, Hood Ornament), the Old Rusty Torch and the Haunted Torch flame
- [ ] Crew banners (12 colours, banner shapes), crew tag style; trial ghost truck material; Car Show trophies;
      beacon model; loading-screen picture with the red wrench (the hint)

## Update 3 "Recovery"
**Build**
- [ ] Turn on winch, barnKeys, recipes with tests (UPDATE25_AND_3_SPECS B1); new tow vehicles (B2); HappeningService
      (B3); help flare and Mentors (B4)
- [ ] Weekly drop after Update 2: ReedBell quest (Ledger page 4)
**Map**
- [ ] Winch posts and recovery sites check (done, audited); road shoulders for happenings (done: RoadShoulders.luau + audit; HappeningService itself is build); Captain Reed's sunken
      wreck and bell for ReedBell (both done in LakeRust.luau)
**Art**
- [ ] Heavy Wrecker (or the roster's tow pick) mesh; flare and its sky trail; happening props (broken-down NPC car,
      runaway tire, spilled scrap); Mentor wrench badge

## Season 1 "Desert Heat"
**Build**
- [ ] Pass service and UI (SEASON1_SPECS S2), Skill Ranks (S4), Yard Crew and storage (S5), Legacy stars (S6);
      quests TessaRig and DustyNeon; Pass Rig part; Dustbowl open (S1); Catalytic Converters; Heavy Trailer
- [ ] Two weeks in: the Ironworks Teardown (S7)
**Map**
- [ ] Dustbowl sign-off and 32 salvage spots; Dusty's three lost neon letters placed; the dry Ford route; Teardown spot (done: TeardownSpot.luau);
      dust storm look (done: DustStorm.client.luau; the server weather trigger stays with build)
**Art**
- [ ] Rollback Wrecker, Dump Truck, Dune Buggy, Heavy Trailer, the Sunchaser and the Pass Starter (retro pickup)
- [ ] Every Season 1 pass cosmetic (SEASON1_SPECS S2 table); Yard Crew models and uniforms; storage shed
- [ ] Trailer clip: the Sunchaser climbing Widowmaker Pass in a dust storm

## Season 2 "Mud and Frost"
**Build**
- [ ] Bogwater (SEASON2_SPECS T1), Whiteout keys (T2), the Marlowe ending (T3), Guild Jobs (T4), Region Stars (T5),
      pass 2 (T6), storm happening (T7), in the T8 order; Battery Cells; snow chains part
**Map**
- [ ] Bogwater and Whiteout sign-off and salvage spots; Granny's stuck truck; the three stranded vehicles on the
      logging track; the ridge climb on foot; Bus Graveyard and Whiteout Pile-up spots; Mud Run and Ice Run routes
**Art**
- [ ] Bogwalker, Pass Starter 2, pass 2 cosmetics, Guild livery and plate frame, lantern prop, Battery Cells look

---

## Weekly drops (any week between updates; LIVEOPS_CALENDAR C2)
Truck radio and Radio Rosa (build + audio), photo mode (build), emotes (art + build), Rusty Rascals (build + art),
yard dog (art + build), wheel and horn cosmetics (art), one road happening (build + art), Golden Hubcap hunts on
holidays (map places 25, art makes the themed hubcap).
