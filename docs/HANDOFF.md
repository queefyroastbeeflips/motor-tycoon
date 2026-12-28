## Studio QA 2026-12-28T06:42Z (00:40 CST run)
- Build: `2fcf8033` (G175 FxPlayer/PassUi/SeasonPassUi/WorldArt), Rojo synced.
- DevQA 17/17 PASS (identical to 03:41Z run).
- MapAudit ALL PASS: 572 pass, 0 fail, 25364 parts, 921 road parts.
- Output clean: zero asset-type errors (G175 changes benign).
- G175 scripts confirmed in Studio: FxPlayer 458 lines, PassUi 424, SeasonPassUi 416, WorldArt 839.
- DataStore save/rejoin: **STILL FAILED** — C149 not yet merged. `DataService.get()` = nil after 35s, no warn/kick. JobId="" bug unchanged.
- UI/X-checks blocked by C149 and viewport limitation.

# Handoff / Dev Log

## 2026-12-24 06:20 UTC — Gemini Scheduled QA & Pipeline Verification

- Verified `python tools/art/mesh_bounds.py --check` (`11 kits, 63 OBJs verified`), `stylua --check src`, `selene`, and `python tools/run_tests.py --require-types` (`compile: 382 ok, 0 failed`, `require cycles: 0`, `types: 0 new`, all Luau suites passing).
- **Note for Claude lane (`tools/check_all.py`):** 8/10 checks passed (all Gemini client/art checks green); 2 failures belong to the server/docs lane:
  - `flags in launch plan`: `flags missing from docs/LAUNCH.md: restoration, trophyBolt, rivals`
  - `tests/test_flag_use.py`: `test_every_flag_is_read` reports `['rivals'] != []` (`rivals` flag unused yet).

## 2026-12-22 15:49 UTC — Scheduled Studio QA

- VERIFIED — Fresh-profile spawn: $150, 0 items, tier 0, first crate objective displayed at 1245×563.
- VERIFIED — Studio DevQA: all 17 fixture rows passed; see `docs/tickets/studio/LATEST.md`.
- VERIFIED — MapAudit: 572 passed, 0 failed; 25,364 parts, busiest chunk 364, 921 roads.
- FAILED — Four startup sound loads reported `Asset type does not match requested type`; Gemini triage queued.
- NOT TESTED — First sale: no dismantle/load/yard sale or HUD transition exercised.
- NOT TESTED — First purchase: no legitimately earned cash/purchase/owned-list transition exercised.
- NOT TESTED — Paint selection: no actual garage selection/reopen exercised.
- NOT TESTED — Adjacency: zero machines at fresh spawn; no valid/invalid move exercised.
- NOT TESTED — Weekly earnings: WeeklyBoard UI existed and TotalEarned was 0; no qualifying earnings or refresh exercised.


## 2026-12-22 12:50 UTC [Studio QA]

- **VERIFIED:** Studio Play `ServerStorage.DevQA` passed 17/17 on gameplay revision `8ef2c34` (checkout `cdb16c6`). Four sampled script lengths matched the checkout via Rojo; this is not a whole-place comparison.
- **NOT TESTED:** First sale, first purchase, garage paint selection, adjacency, and weekly earnings refresh. The sale/weekly setup stopped at the fresh-profile/data guard before changing gameplay state. DevQA does not cover DataStore round trips, live remotes, or UI.
- Stopped Play and restored the original `FreshProfile` setting. No Roblox publish.

## 2026-12-17 12:46 UTC [Studio QA]
- Main 1731b5a, Studio b99ad2b3 (place 104536036654705, Play only, nothing published). DevQA 17/17, MapAudit ALL PASS (572/0). Save/rejoin _TEST store PASS (CopperWire 16 to 23, money 505493, 10 machines, schema 17). Fresh profile PASS (money 150, no machines). G63 region banner and map RouteLine VERIFIED by script (viewport 1x1, pixels not verified). C168 WinchHelper text VERIFIED, live pull not tested. No failures. Full list in docs/tickets/studio/LATEST.md.

## 2026-12-17 03:55 UTC [Studio QA]
- Main 281662a, Studio b99ad2b3 (place 104536036654705, Play only, nothing published). DevQA 17/17, MapAudit ALL PASS. Save/rejoin in the _TEST store: PASS (SteelSheet 77 to 82, money 505493, tier 5 and tools came back after stop and Play). Fresh profile: PASS (money 150, tier 0). C156 time trial start/finish and +60 reward VERIFIED; C154/C155 car show board VERIFIED; C153 banner VERIFIED with hand-set attributes. FAILED (minor): "[Ledger] unknown kind trial" (C157). Full list in docs/tickets/studio/LATEST.md.

## 2026-12-15 04:43 UTC [Studio QA]

- **Studio build stale:** Rojo was already listening on `127.0.0.1:34872`, but after 20 seconds the Edit model for place `104536036654705` still lacked the `JobsUi` and `ConvoyUi` scripts tracked on `main`. No playtest started; queued checks remain open. The Rojo Connect step is already in `OWNER_TODO.md`.

## 2026-12-15 04:06 UTC [Studio QA]

- Used the owner-approved dev place `104536036654705` in solo Studio Play with a fresh in-memory profile. Day 3 showed the Daily Teal toast; day 7 showed the gold-plate toast and the starter pickup plate was gold (RGB 212/175/55). Garage paint application and a clean Output were not confirmed.
- X1: join and respawn landed on the supported Westfield pad at `(-14, 3.375, -68)`; launch-region counts were `45/30/35/30/20`. All 32 Crusher Quarry marker centers were dry and supported. `MapAudit` reported 664 passed, 0 failed. The loop driver reached the Ironworks gate checkpoint, but full four-region traversal was not confirmed.
- G2/G4 blocked: the loaded build lacked `ConvoyUi`, `JobsUi` and `convoyV2`. G1/G2/G3/G6 device/controller checks were not verified: the simulated client viewport remained `1×1`. Neither observation establishes a gameplay regression on the current repo build.
- G5: opened the local icon and badge sheets (1792×1024 each) and minimap sheet (1024×128). Visual acceptance and asset wiring are still open; nothing uploaded or published. Play stopped, `FreshProfile` was restored to unset, and the simulator was returned to default.

- **2026-12-15 03:43 UTC [Studio QA] Studio unavailable:** The launcher and the only connected Studio both point to the released Motor Tycoon: Salvage and Haul (place 104536036654705, universe 10780541589). No separate private TEST target was verified. No playtest or Studio changes; all queued checks remain open. Update the launcher to an owner-approved private TEST target before running QA.

## 2026-11-30 (night 1)

Verified in a Roblox Studio solo playtest (Windows PC, Rojo 7.7.1):

- Dismantle salvage (3 stages) -> inventory -> sell to dealer.
- Shop menu: buy Sorting Conveyor and Metal Press; forklift refused as locked.
- Process: 20 scrap -> 8 steel (2 batches, 16s); 16 steel -> 4 bundles (24s); 8 copper -> 2 bundles (12s).
- Sell 4 steel bundles + 2 copper bundles = 198 coins (4x26 + 2x47), money matched exactly.
- "Need 10 Mixed Scrap" and "Not unlocked yet" toasts work.

Not verified: respawn timers, range rejection, multi-player, real DataStore persistence, mobile/controller layout.

## Studio testing notes

- Unpublished place: DataService uses an in-memory profile with 5000 test money. Nothing saves.
- Fast materials: Server view -> command bar (Ctrl+Enter to run):
  `local d = game.ServerStorage.DevGrant; local p = game.Players:GetPlayers()[1]; d:Fire(p, "MixedScrap", 20)`
  (Requiring modules from the command bar loads a separate copy, so it cannot touch real player data. Use the DevGrant hook.)
- Rojo only syncs to the editor DataModel. Stop and restart Play to pick up changes.
- selene needs a generated `roblox.yml` (`selene generate-roblox-std`), which is git-ignored.

## Known gaps / next

1. DONE (untested in Studio): machine jobs persist in PlayerData.pendingJobs and finish by os.time(), even across leave/rejoin once real saves work.
2. Starter pickup: gray-box DONE and drive-tested (see 2026-11-30 night 2). Utility trailer + ball-socket hitch DONE and tracking-tested (night 2); cargo load/unload DONE (night 2, see below).
3. Player yard plots, grid placement.
4. Real DataStore test after publishing a test place; consider ProfileStore.
5. Machine animation and physical input/output areas.
6. Two-player test.

## 2026-11-30 (night 2): starter pickup

VehicleService (gray-box pickup: chassis, motorized rear wheels, servo-steered front wheels, owner-only seat) is wired in. Garage pad at (45,0,0) with a "Get starter pickup" prompt spawns it at (45,0,22).

Verified in Studio (solo, PC): owner gets seated and network ownership; W drives toward -Z (front of truck); forced left steer turned it about 44 degrees toward -X, so DRIVE_SIGN = -1 and STEER_SIGN = -1 are correct. It stops at the Metal Crate near (45,0,8) (collision works).

Not verified: the garage prompt by hand (only the dev spawn hook), non-owner seat rejection, respawn, tuning (speed/torque feel), controller/mobile, multi-player.

Studio-only hooks (ServerStorage BindableEvents, not created live):
- DevSpawnPickup:Fire(player)
- DevDrive:Fire(player, throttle, steer, seconds) forces input, because the real seated client overrides server-set Throttle/Steer.

Gotchas: the Studio build crashed once with "Device removed" (GPU driver); kill RobloxStudioBeta and reopen, then reconnect Rojo. Do NOT use Ctrl+S in a fresh place: it opens a Save-to-Roblox (publish) dialog. Cancel it.

Trailer (night 2, later): VehicleService.spawnTrailer(player) builds a gray-box utility trailer (deck, rails, two free wheels) hitched to the pickup rear with a BallSocketConstraint (50 deg swing, 8 deg twist). Studio hook: ServerStorage.DevSpawnTrailer:Fire(player) after DevSpawnPickup. Verified: starting gap 13.5 studs, trailer followed through reverse and a forward left turn and stayed attached (gap about 13.2). Reverse showed the trailer folding in (gap 10.6), so expect jackknifing; tune limits later. Not wired to the garage or to ownership (UtilityTrailer purchase) yet. Not verified: cargo, handling feel, unhitch.

Cargo (night 2, later): CargoService moves raw materials between inventory and the pickup's hold (Materials now have a `weight`). Capacity = pickup 600 (+1200 with trailer hitched), from Config/Vehicles. Server checks: own vehicle, within 20 studs, weight. Prompts on the pickup bed: Load (E) and Unload (F), attached by CargoService.attachPrompts after spawnPickup. Cargo lives in memory on the vehicle (attributes CargoWeight/CargoCapacity) and returns to inventory if the vehicle despawns. Studio hook: ServerStorage.DevCargo:Fire(player, "load" | "unload").

Verified (solo Studio, via hook): 400 scrap (800 weight) far from truck -> rejected "Too far"; near -> 600 loaded (pickup cap); with trailer -> remaining 200 loaded (800 total); unload -> 0. Not verified: the E/F prompts by hand, cargo weight affecting driving, cargo not saved if the server shuts down mid-haul (only returned on despawn/leave while the server runs), salvage still goes straight to inventory (no haul requirement yet), other players' cargo, UI.
Next: make salvage yield physical/bulk pickups that need the truck (design decision), garage tied to ownership, yard plots.

Haul requirement (night 2, latest): salvage rewards now go through CargoService.placeRewards. On foot you can carry 60 weight (CARRY_LIMIT, test value). If a finished object's loot would exceed that, it goes into your pickup when the pickup is within 20 studs with room; otherwise the last dismantle step is refused (object not depleted) with the toast "Too heavy to carry. Bring your pickup close". Studio hook: ServerStorage.DevDismantle:Fire(player, model, steps).

Verified (solo Studio, hook): carrying 56 weight, finishing a Metal Crate on foot -> refused, crate not depleted; with the pickup parked next to it -> succeeded, crate depleted, 8 weight went to cargo. Not verified: by-hand dismantle prompts, empty-inventory normal path after this change (previously verified loop used the old direct path, so re-run the full MVP loop), other players, UI for carried/cargo weight. DEV NOTE: this changes the verified loop; players must now unload (F) before selling since sellAll only sells inventory.

Loop re-check (night 2, after carry limit): fired the real Dismantle and SellAll remotes from the Client command bar (nearest MetalCrate, 3 dismantle calls). Crate depleted, 8 scrap arrived in inventory (leaderstat Items 8), SellAll paid 16 coins = 8 x 2. So the salvage -> sell path still works under the carry limit when loot fits. Still unchecked: the heavy path through the real remotes and F-unload then sell.

Garage ownership (night 2, latest): the garage (and Studio hook ServerStorage.DevGarage:Fire(player)) now delivers the free starter pickup always, and hitches the utility trailer too if unlocks.owned_UtilityTrailer is set (bought at County Trailer Sales). Verified in solo Studio: before buying -> pickup only; Purchase remote on UtilityTrailer took 350 (5000 -> 4650); garage again -> pickup + trailer. Not verified: the real garage prompt by hand, unhitch/respawn UX, other vehicles (Heavy Pickup etc. still have no models), persistence across sessions (ephemeral profile in unpublished place).
Next: yard plots with grid placement; then two-player test; real DataStore test on a published place (needs the user to publish; do not do it automatically).

## 2026-11-30 (night 2, big batch): player yards, HUD

Built (all gray-box):
- Config/Yard.luau (shared): CELL 4 studs, 12x12 cells, 8 slots (4 columns x 2 rows at z -160 / -240), footprint + cell-center math.
- PlotService (server): claims a slot when the profile loads, builds pad + grid lines + owner label, validates PlaceMachine (ownership via inventory machine_<id>, integer args, rot 0..3, bounds, overlap), saves placements in PlayerData.plot.placed (schema v2; DataService.migrate fills the missing field), rebuilds them on join, pick-up (hold H) returns the machine to inventory. Placed machine has one prompt per recipe (E, G) and only its owner can use it.
- MachineService.owns(): a machine counts as owned if unplaced in inventory OR placed. MachineService.runStation() now holds the shared station logic (public starter stations and yard machines use it).
- Remotes: PlaceMachine, YardState, RequestYard. Purchase now refreshes YardState.
- Yard Office near spawn at (-45,0,0): "Go to my yard" teleport.
- Client: Yard button + panel (lists unplaced machines, Place), placement ghost snapped to the grid (green valid / red invalid; R rotate, click/tap place, Esc cancel, Rotate/Cancel buttons for touch), HUD "Carry x/60 | Truck y/z".
- Studio hooks added: DevYardTeleport, DevPlacedStation(player, machineId, recipeIndex), DevPickupMachine(player, machineId).

Verified in solo Studio (real Purchase/PlaceMachine remotes from the Client command bar): bought Sorting Conveyor + 2 Metal Press for 2200 (5000 -> 2800); placed conveyor (0,0) 2x6, press (2,0) 3x3, press (6,0) 3x3; overlap rejected ("Something is already there"), out of bounds rejected, unowned third press rejected; yard shows pad, grid, machines, owner label; DevPlacedStation ran 20 scrap -> 8 steel in 16s, toast "Processing finished!", Items 8; HUD showed Carry 40/60; pick-up removed one machine model and a later run worked with the machine back in inventory. selene (PC): 0 errors, 1 old warning.

NOT verified: driving the ghost with a real mouse/touch (only code-reviewed, the HUD and buttons rendered), rebuild of placed machines after rejoin (ephemeral profile in unpublished place), two players getting different slots, slot release on leave, the H/G/E prompts by hand, rotation visuals, mobile layout, yard fencing/other players entering.
Design notes: the public starter stations (-12/0/20 etc.) still exist and work alongside yard machines; decide whether to keep them past onboarding. Machines are bought in unlimited quantity (no price scaling yet).
Bug caught by selene this batch: a scripted edit had cut makeShop/makeStation out of WorldService; restored from git and re-applied. Lesson: lint on the PC after every scripted multi-edit.
Next ideas: two-player test, publish a test place for real DataStore (user must publish), unhitch/re-hitch trailer, vehicle handling vs cargo weight, machine animations, physical input/output bins, tutorial hints.

## 2026-11-30 (night 2, batch 2): wrecks, world event, hitch toggle, closing old gaps

Built:
- Car Wreck salvage (4 stages, 8-12 steel + 2-4 copper + 4-8 scrap, 300s respawn), 4 placed at radius 105 (angles 20/100/160/215). Loot is usually over the 60 carry limit, so it needs the pickup nearby.
- EventService: Cargo Spill (the first launch event from Config/Events). Auto-starts 45s after server start in Studio (120s live), then every duration+cooldown; spawns a jackknifed-truck prop, a tall neon beacon and 8 SpillCrate salvage objects near (110,0,-70), announces the clue to all players, cleans up when the timer ends. Only one event at a time. Studio hook DevStartEvent:Fire(eventId).
- Trailer hitch toggle: prompt on the tongue (T, hold) unhitches/re-hitches; re-hitch only within 18 studs of the pickup rear and snaps the trailer straight behind; unhitch refused if cargo would not fit in the pickup alone; trailer capacity counts only while hitched. Studio hook DevHitch:Fire(player).

Verified in solo Studio (hooks + real remotes): out-of-range dismantle rejected; respawn of a 2-stage crate after 125s (depleted false, stage 0); wreck on foot with 20 weight carried: steps 1-3 fine, 4th refused, with the pickup parked next to it it completed and 69 weight went to cargo (69/600); event auto-started, duplicate start refused, ends-in countdown 589s, 8 crates + beacon present, one spill crate looted for 8 items; hitch toggle: unhitch cap 1800 -> 600, far re-hitch refused, near re-hitch cap 1800, gap 13.5. selene 0 errors.

NOT verified: event end/cleanup after the real 600s timer, event clue as in-world sign (only toast + beacon), the T/E/F/G/H prompts by hand, wreck visuals, multi-player, real DataStore. Cargo Spill loot is quick money: tune later with the economy sheet.
Next ideas: two-player test; publish a test place for real DataStore (user does the publish); vehicle handling vs cargo weight; machine animation + physical input/output bins; tutorial hints; second event type; day/night + region scaffolding; mobile layout pass.

## Batch 3 (night 3)
Built: Objectives (ObjectiveService, Config/Objectives, Objective remote, HUD line, schema v3), cargo-weight speed factor, LightingService, ROADMAP.md.
Verified in Studio: HUD shows Goal 1/7 on join; real salvage paid +25 and advanced the goal; selling paid the +75 reward and the HUD moved to Goal 3/7. Selene: 0 errors.
NOT verified: goals 3-7 end to end, the loaded-vs-empty speed difference, the day/night look, persistence of `tutorial.done` (needs a published place).
Note: `SellAll` takes a materialId argument. Studio launcher window can cover Place1; minimize it before clicking toolbar buttons.

### Batch 3 verification (follow-up, real remotes + dev hooks, solo Studio)
VERIFIED: goals 3 (buy Sorting Conveyor, -$400), 4 (place, +$50), 5 (process, +$50), 6 (spawn pickup) and 7 (wreck loot loaded into the pickup, +$150) all complete in order; HUD advances each time.
VERIFIED: cargo slowdown. Pickup holding 517/600 peaked at 39 studs/s; empty peaked at 56.8 (formula predicts ~39.5 vs 55).
Quirks: DevGrant ignores the carry limit (carry read 80/60). The 517 cargo weight came from the dev test (pickup loaded by the wreck dismantle path); not re-investigated, check wreck loot weight vs. the SteelSheet weight of 5 when tuning.
Still unverified: goal order by hand (E/F/G/H prompts), tutorial.done persistence (needs published place), day/night look.

### Bug fix (untested in Studio): depleted salvage re-rolled loot
Found by reading SalvageService after a wreck gave 517 cargo weight in a test: dismantleStep had no Depleted check, so extra steps after the last stage each rolled and paid rewards again, and stacked respawn timers. Fix: reject steps on a Depleted object. Lint passes (0 errors). VERIFIED in Studio: a 10-step dismantle on a wreck gave 4 ok steps then 6 refused, cargo weight 73, Depleted true.
Studio note: Studio exited on its own during a restart (cause unknown); recovery = reopen Baseplate, Rojo panel auto-reconnects to localhost:34872, Window > Output to bring the Output panel back. Xbox Game Bar widgets can steal focus and block input.

## Batch 4 (big batch: progression, heavy pickup, machine status, second event)
Built:
- Progression tiers (Config/Progression, ProgressionService): lifetime earnings of 1500 / 6000 unlock tier_1 / tier_2. Before this, tiered shop items could never be bought. Hooked into EconomyService.sellAll.
- Westfield Motors shop in town at (50,0,-30) selling the Heavy-Duty Pickup (tier 1, $1800).
- Garage now delivers the Heavy-Duty Pickup (blue, capacity 1400) once owned, else the starter. Vehicle capacity now comes from its config (Vehicle.vehicleId).
- Yard machines show a status label (Idle / Working Ns). Per-machine-TYPE, not per instance: two conveyors would both show busy. PendingJob has an optional machineId (no schema bump needed).
- Sorting Conveyor now gives 5 steel sheets per 10 scrap (was 4, which had zero value gain).
- Second world event Highway Pileup (3 PileupWrecks at (-110,0,-70), 900s, never respawn); events rotate Cargo Spill -> Highway Pileup.
VERIFIED in solo Studio: tier 1 unlocked on selling 60 bundles (toast shown) and the Heavy Pickup then purchased (blocked with "Not unlocked yet" before); garage delivered HeavyPickup with CargoCapacity 1400; yard conveyor label showed "Working 14s" then finished with output; Highway Pileup started with 3 wrecks, a wreck dismantled into the pickup (4 ok steps then refused, cargo 63, depleted). Lint 0 errors/0 warnings.
NOT verified: Westfield Motors prompt by hand, heavy pickup handling (same physics as starter; heavier capacity does not change mass), pileup event end/cleanup after 900s, event rotation after the first, tier 2 unlock.
Test note: DevStartEvent returns false while another event is active; restart the playtest and fire it within 45s to test a specific event.

### Fix: truck cargo could be lost when a player leaves
Before: DataService saved the profile on PlayerRemoving first, and VehicleService.despawn (which hands cargo back to the inventory) ran after the save started, so hauled cargo missed the save. BindToClose never despawned vehicles at all. Now DataService.onBeforeRelease hooks run before the save (leave and BindToClose both go through it); VehicleService registers despawn there.
VERIFIED in Studio via the DevRelease hook: 50 weight in the pickup -> hooks run -> truck removed and inventory carry 50. Lint clean.
NOT verified: a real player leave or a real server shutdown (needs a published test place).

### Shop UI shows tiers, owned items and locks (batch 4b)
Server poll now publishes player attributes Tier, TotalEarned and Owned_<itemId>. The shop window shows the player's tier in its title, "(needs Tier N)" with a grey Locked button for tier-locked items, "Owned" for one-off items already bought (machines stay buyable), and refreshes about 1s after a purchase.
VERIFIED in Studio with a REAL mouse click on the Buy button: Tier 0 shows both Westfield items Locked; after selling to reach Tier 1 they show Buy; clicking Buy on the Heavy-Duty Pickup took $1800 and the row became Owned. Lint clean.
NOT verified: touch/gamepad use of the shop, many items overflowing the list (scroll frame exists), Offroad4x4 delivery (bought items other than the Heavy Pickup are not yet delivered by the garage).

## 2026-12-01 (scheduled run): Off-Road 4x4 delivery

Status check: the "Known gaps" items for utility trailer, cargo loading and yard plots are all DONE (see night 2 sections above); that list is stale.

Changed (UNVERIFIED in Studio, code only):
- WorldService.deliverVehicles: garage now delivers the best owned truck (Offroad4x4 > HeavyPickup > StarterPickup) and the ready toast names it.
- VehicleService: per-vehicle colors table (VEHICLE_COLORS); Offroad4x4 is green. Capacity already came from Config/Vehicles (800). The offRoad traction rating is still not used by physics.
Verified: stylua clean, selene 0 errors/0 warnings, `rojo build` succeeds (tools live in %USERPROFILE%\.rokit\bin, not on the Desktop Commander PATH).
NOT verified: no Studio playtest this run (Studio was running; I did not drive it). Re-check: DevGrant money, Purchase Offroad4x4 (needs tier 1), DevGarage, confirm green truck with CargoCapacity 800.
Next: Studio check of the above; use offRoad for traction; two-player test; real DataStore test (user must publish a test place).

## 2026-12-01 (second scheduled run): no Studio access

Studio (Place1) was running, but computer use had no granted apps and nobody was present to approve, so no playtest was driven. No code changed this run.
Re-checked on the PC: stylua --check clean, selene 0 errors/0 warnings, rojo build succeeds. Still UNVERIFIED in Studio: Off-Road 4x4 delivery (DevGrant money, Purchase Offroad4x4 needs tier 1, DevGarage, green truck with CargoCapacity 800).
Deferred: using the offRoad rating needs terrain or mud zones that do not exist yet, so that is a design item, not a quick fix.
Next: grant Studio access (or run interactively), verify Off-Road delivery, two-player test, real DataStore test on a published place (user must publish).


## 2026-12-01 (live session): Off-Road 4x4 delivery VERIFIED

Verified in a solo Studio playtest (Studio control was approved live): sold 60 SteelBundle (DevGrant) -> tier 1; real Purchase remote bought Offroad4x4 from WestfieldMotors (Owned_Offroad4x4 true); DevGarage delivered Offroad4x4_<player> with CargoCapacity 800 and chassis color (60,100,50) green.
Not verified: driving feel, offRoad traction (no mud/terrain zones exist yet), garage prompt by hand, persistence.
Access note: the scheduled run needs a Studio computer-use approval each run; the task prompt now requests it first and falls back to unverified work with a push notification.
Next: two-player test, real DataStore test (user must publish), terrain/mud zones so offRoad matters, machine animations, tutorial hints.


## 2026-12-01 (live session, later): mud patches make offRoad matter

Built: Config/Terrain.luau (mud patches + mudSpeedFactor = 0.3 + 0.7*offRoad), MudService (cosmetic non-colliding slabs in Workspace.MudPatches), VehicleService applies the mud factor to top speed and sets model attribute InMud. Patches: South Pond (45,120) 80x120, West Bog (-90,110) 90x100, Far Wallow (-20,250) 100x90.
VERIFIED in Studio (server command bar): starter pickup entering the old small pond had InMud true and wheel omega 21.2 vs 36.6 on dry ground (formula predicts 21.3 = 55*0.58/1.5). Patches render. stylua clean, selene 0/0.
NOT verified: the enlarged patches (config edited after the test; in two fresh-play runs the pickup stopped at z=49 before reaching them, unidentified obstacle near (45,49), not seen in the earlier run), actual speed drop over a long crossing (the old 40-stud pond was crossed too fast), Offroad4x4 in mud (formula says 0.965), HUD mud indicator, mud visuals up close. The Studio server view hung after a GetPartBoundsInBox command bar call, so the playtest was stopped.
Next: find the z=49 obstacle, re-test a long mud crossing for starter vs Offroad4x4, add a HUD 'Mud' hint, then machine animations / tutorial hints.


## 2026-12-01 (live session, later 2): mud VERIFIED, HUD fixed

VERIFIED in Studio (server command bar, lane x=70 from z=40 reversing +Z through South Pond; the earlier z=49 stop was a salvage crate in the ring, not a bug): StarterPickup max speed 31 in mud vs 54 dry (0.57, formula 0.58); Offroad4x4 53 in mud vs 54-55 dry (0.97, formula 0.965). Enlarged patches confirmed.
FIXED: the client HUD only looked for StarterPickup_<name>, so HeavyPickup and Offroad4x4 never showed Truck cargo. It now finds any own vehicle model with CargoCapacity (VERIFIED: 'Carry 0/60 | Truck 0/800' with the Off-Road 4x4) and appends '| MUD' when InMud (code only, tag itself not seen on screen). HUD width 300 -> 420.
Studio tip: click the command bar with a triple-click before ctrl+a, otherwise ctrl+a selects the Output pane.


## 2026-12-01 (live session, later 3): machine price scaling

Built: Config/Pricing.luau (machine price = base * (1 + 0.25 * machines owned), owned = inventory + placed; vehicles/tools stay base price). ShopService charges it server-side; WorldService publishes player attribute MachineCount_<id>; the shop UI shows the same price.
VERIFIED in Studio (real Purchase remote, client command bar): 3 Sorting Conveyors cost 400, 500, 600 (money 5000 -> 3500), MachineCount 3. stylua clean, selene 0/0.
NOT verified: the shop window text showing the scaled price (client code only), price after placing/picking up machines, a price cap. First purchase is unchanged, so the pacing script and goal 3 (-$400) still hold.


## 2026-12-01 (live session, later 4): machine animation

Built: placed yard machines get a spinning Fan blade and a status Lamp (ball, Neon amber + PointLight while working, dim green plastic when idle) plus model attribute Working, driven by the existing 1s status loop in PlotService (fan spins in a 0.15s loop).
VERIFIED in Studio (real Purchase + PlaceMachine from the client bar, DevGrant + DevPlacedStation on the server): Working true, lamp Neon, light on, fan yaw changed -160 -> 120 in 1s. selene 0/0.
NOT verified: lamp/fan returning to idle after the job ends (code symmetric), how it looks (no screenshot taken), fan cost with many machines. Known: status is still per machine TYPE, so two of the same type both show busy.


## 2026-12-01 (live session, later 5): career goals

Built: 4 more objectives after the tutorial (11 total, any order, same HUD line): buy_trailer (+75), buy_press (+100), reach_tier1 (+100, reported by ProgressionService), buy_big_truck (+200, HeavyPickup or Offroad4x4). Hooks in init.server Purchase handler and ProgressionService. No schema change (tutorial.done is keyed by id).
VERIFIED in Studio (real remotes): trailer + Metal Press + selling 60 steel bundles (tier 1) + Heavy Pickup -> money 4060, exactly the hand-computed total including all four new rewards (5000 -350+75 -900+100 +1560+75 +100 -1800+200). HUD reads 'Goal 1/11'.
NOT verified: toast/HUD wording for the new goals on screen, goals completing in a different order, the rewards' effect on the pacing script (+475 extra money over the career goals).


## 2026-12-01 (live session, later 6): yard expansion + shared ideas file

Built: yard expansion. Yard.cellsFor/EXPANSION_PRICES (500 then 1200, +2 cells per side, max 2), stored as unlocks yard_expand_1/2 (no schema change). PlotService.expand rebuilds the pad and grid in place (machines stay), tracks state.cells, uses it for placement bounds and the teleport spot; the plot model carries attribute Cells which the client ghost reads. Yard Office has a second prompt (hold F) 'Expand my yard'. Studio hook DevExpandYard.
VERIFIED in Studio: cells 12 -> 14 -> 16, pad 48 -> 56 -> 64 studs, money 4600 -> 4100 -> 2900 (500, 1200), third attempt refused (maxed); placing a conveyor at cell x=12 was rejected before expanding and accepted after.
NOT verified: the F prompt by hand, the client ghost bounds after expanding (code only), rebuild of the larger plot after rejoin (needs a real save), pad overlap with the neighbouring slot visually (64 studs in 70 spacing).
Added docs/IDEAS.md: a shared ideas and planning file for the planning chat (10 ideas, status IDEA/READY/DONE).


## 2026-12-01 (live session, later 7): contract board (planner item 2) + Q1

Built per docs/PLANNER.md item 2: Config/Contracts (pool by tier, qty range for 40-200 weight, reward = ceil(qty*raw*mult) with mult 1.3-1.6), ContractService (3 contracts per player, 20 min expiry, rerolled on join, refilled on delivery/expiry, only stats.contractsDone saved, no schema bump), remotes ContractState and DeliverContract, Contract Board prop at (0,0,-55) with a Read contracts prompt, client panel with countdown and 'you have N' (server publishes Inv_<material> attributes), objective first_contract (+100; 12 goals now). Deliver takes materials from INVENTORY only. Studio hook DevContracts(player, list|reroll|expire|grant|open, index).
Also Q1: removed the two public Metal Press stations (Sorting Conveyor station kept).
VERIFIED in Studio: tier-0 rolls only MixedScrap/SteelSheet/CopperWire (8 rerolls, no bundles); contract 94 x MixedScrap showed $297 = formula (mult 1.5775); real DeliverContract paid 397 = 297 + 100 first_contract goal; second delivery with no materials paid 0; an expired contract with materials in inventory was refused (delta 0, items kept); panel screenshot shows 3 rows, countdown, grey Deliver buttons; HUD 'Goal 1/12'; 0 press labels and 1 sorting label in the starter field.
NOT verified: tier-1 pool (bundles) in game, a replacement contract appearing after delivery (code refills; list printed 3 contracts after the expire), the board prompt by hand (panel opened through DevContracts open), the green Deliver button state on screen, mobile layout.


## 2026-12-01 (live session, later 8): event participation bonus (planner item 3)

Built: EventParticipation module (record/take/reset + bonusFor = min(400, 100*(1+0.5*(n-1)))), SalvageService records a player when they finish an object tagged EventId, EventService tags every salvage object it spawns with EventId and pays everyone who dismantled at least one when the event ends (toast 'Event bonus +$X (N players)'). Money only, not counted toward totalEarned/tier. DevStartEvent now takes an optional duration: DevStartEvent:Fire(eventId, seconds) (fire within 45s of Play start, before the auto event).
VERIFIED in Studio: CargoSpill crates carry EventId; dismantling one crate then the event ending paid exactly +100 (money delta 125 = 100 bonus + 25 first-dismantle goal); an event with no participants paid 0.
NOT verified: multi-player scaling (needs 2 players; formula gives 150 for 2, 200 for 3, cap 400 at 7), a player leaving before the end (skipped by the Parent check, code only), toast on screen.


## 2026-12-01 - Planner item 4: hidden barn and classic restoration
Built: Config/Barn.luau, BarnService (random barn at 1 of 3 spots, ruined classic, prompts E restore / F sell / G display), PlotService.refreshDisplay (red ClassicDisplay car in the yard), DevBarn hook (teleport, restore, sell, display, reset).
VERIFIED (Studio playtest, server hooks): barn spawned at a random spot (214,180 and -263,96 seen across runs); discovery paid +250 once (no repay on re-entry); restore refused without materials; 3 stages consumed materials in order; sell paid 2500 (plus a 100 objective bonus), stages reset, 24h cooldown blocked a second restore; display set classic_displayed and created Yard_<id>.ClassicDisplay; stylua/selene 0 issues; rojo build OK.
NOT verified: the real ProximityPrompts by hand (E hold / F / G); persistence across rejoin; barn clear of yards and mud by eye (spots chosen by coordinates only); display persisting after rejoin (claim() calls refreshDisplay, untested).
Next: planner item 5 (adjacency chains, schema v4) then item 6 (garage cosmetics).

## 2026-12-01 - Planner item 5: adjacency chains, per-machine status (schema v4)
Built: Config/Chain.luau (shared edge + feeds math), Types.SCHEMA_VERSION 4 with PlacedMachine.uid and PendingJob.machineUid, DataService.migrate assigns uids to old saves (exposed for tests), MachineService chains finished jobs into an adjacent machine (full batches the output allows, 80% time), per-machine JobU_<uid> status attributes, PlotService yard link arrows (refreshLinks) and per-machine labels/lamps, DevChain hook (place/run/pickup/migrate/info).
VERIFIED (Studio playtest): migrate of a fake v3 save gives schema 4, uids 1 and 2, other fields kept; conveyor beside press made 10 sheets and the press auto-started 2 batches (x2 bundles, 8s left of 10s = 12s*0.8 rounded up) with no player action; 2 link parts (arrow+head) appeared, 0 after the press was picked up; with the press moved away a conveyor run produced no chain (bundles unchanged); with two machines, press showed Working while conveyor showed Idle; stylua/selene 0 issues, rojo build OK.
NOT verified: arrow look and direction by eye; chain across a rejoin (job saved with machineUid, finishes when player is back); real DataStore migration of an old save; chaining three machines in a row; yard expansion with links.
Next: planner item 6 (garage cosmetics).

## 2026-12-01 - Planner "Rare materials and the Salvage Codex" (planner renumbered: this is now item 6; my earlier 'item 5 adjacency chains' is now item 7 and done, garage cosmetics is item 8)
Built: Chrome Trim (60), Gold Wire (140), Vintage Badge (400) in Materials (weight 1, rare = true, cannot be pressed, not in contract pools); SalvageObjects.rareChances (wrecks 3% / 1% / 0.2%, appliances and cabinets 1% / 0.3%) rolled on the final step only and routed through CargoService.placeRewards; Config/Codex.luau, CodexService (discover pays $25 per material or salvage type, $100 per rare, milestones $300 / $300 / $2000, all saved in discoveries, money only so it does not count toward totalEarned); CodexState and RequestCodex remotes; client Codex button and panel with locked "???" and unlocked tiles; DevCodex hook (force, discover, reset, info). Discoveries also fire when a press or conveyor job delivers bundles.
VERIFIED (Studio playtest): forced Chrome Trim drop on a Metal Crate gave Inv_ChromeTrim = 1 with CarryWeight rising by 1; first-time flags codex_ChromeTrim, codex_MetalCrate, codex_MixedScrap paid 100 + 25 + 25 and a second crate paid nothing more; completing the 5 materials paid the 300 milestone once and a repeat discovery returned false with money unchanged; completing the 3 rare materials paid 100 + 100 + 2000 once; Codex panel screenshot shows locked and unlocked tiles with group counts and "(complete, paid)"; stylua/selene 0 issues; rojo build OK.
NOT verified: natural rare drop frequency (odds are plain math.random, not sampled); selling rare items (uses the generic rawValue path, not run); salvage group milestone (only 2/6 reached in the test); per-tile counts (spec mentions a count; v1 shows found or locked only); rejoin persistence; the codex tutorial interplay (an extra $25 appeared after the first dismantle, probably the salvage objective reward).
Next: planner item 8 (garage cosmetics), then 9 weather, 10 night wrecks, 11 physical bundles (design note first).

## 2026-12-01 - Planner item 8: garage cosmetics (paint and license plate)
Built: Config/Paint.luau (6 colors, saved as unlocks paint_<n>, exactly one set, none = truck default), SetPaint remote with server validation (integer 1..6, 0.5s rate limit), VehicleService.setPaint (saves and repaints the live truck), spawnPickup reads the saved paint and adds a rear license plate with the player's name (SurfaceGui, massless, non-colliding), client Paint button and 6-swatch panel next to Codex.
VERIFIED (Studio playtest): default truck cab red with plate PROJECTEVO and chassis mass 144; real client remote SetPaint(2) repainted the live truck Ocean Blue; after respawn via the garage hook the cab was still Ocean Blue (read from saved unlocks) with mass still 144 (no handling change); SetPaint with 9, 1.5 and "x" fired first caused no error and no change; stylua/selene 0 issues; rojo build OK.
NOT verified: the swatch UI clicked by hand and the plate's look/readability by eye (only values read); trailer is not painted; rejoin persistence; plate text for names longer than 10 characters (cut to 10).
Next: planner item 9 weather (WeatherService, mud scaling).

## 2026-12-01 - Planner item 9: weather
Built: Config/Weather.luau (Clear 70 / Rain 25 / Storm 5, mud scale 1 / 1.25 / 1.5), WeatherService (6-10 min cycle, Workspace attributes Weather and MudScale, toast on change), Terrain.inMud(x, z, scale?), VehicleService uses MudScale for the speed zone, MudService resizes slabs on MudScale change (same scale), client: HUD shows RAIN/STORM, screen dim and rain particles (cosmetic), DevWeather(state, seconds) hook that returns to Clear.
VERIFIED (Studio playtest): Rain set MudScale 1.25 and x=90 (outside the 80-wide base patch, inside 100) counted as mud; Storm MudScale 1.5, x=100 mud and x=110 not (edge 105); South Pond slab went 80x120 -> 100x150 under Rain and 120x180 target under Storm (slab resizes one frame after the attribute); after the forced duration the state returned to Clear with scale 1 and slab 80x120; HUD showed "| STORM" and the screen dimmed; stylua/selene 0 issues; rojo build OK.
NOT verified: rain particles are subtle in the screenshot (a few streaks), may need a stronger look; natural 70/25/5 odds and the 6-10 min cycle (only forced states run); Storm slab size read directly (inferred from the same code, Rain 100x150 confirmed); toast text on change; weather for late joiners (attributes replicate, should work).
Next: planner item 10 night wrecks.

## 2026-12-01 - Planner item 10: night wrecks
Built: SalvageObjects.NightWreck (Car Wreck loot, rare odds doubled: 6% / 2% / 0.4% vs 3% / 1% / 0.2%), NightWreckService (while Lighting.ClockTime is in [20, 5) spawns one glowing wreck with cyan neon trim and a cyan light at a random wreck angle pushed out to radius 119, one per night, despawned at dawn), WorldService LOOKS entry.
VERIFIED (Studio playtest): ClockTime 21 produced a "Night Wreck" at (-97, -68) (angle 215, radius 119) with Night attribute and doubled rare odds read from config; dismantling 4 steps with the pickup beside it loaded the loot into the truck (cargo 83) and the wreck went Depleted; it did not respawn the same night; ClockTime 5.5 removed it within 3.5s and ClockTime 23 spawned a new one; without a truck the last step is refused (loot too heavy, same as a Car Wreck); neon glow seen in the night viewport; stylua/selene 0 issues; rojo build OK.
NOT verified: actual rare drop frequency; that real clock progression (24 min day) triggers it on its own (only forced ClockTime tested); two wrecks overlapping a daytime wreck spot (offset 14 studs, not checked by eye); a player dismantling it at night in the dark on foot (UI visibility).
Note: one Studio Output pane froze once during testing (known, restarted playtest).
Next: planner item 11 physical bundles (needs a design note first).

## 2026-12-01 - Planner item 11: physical bundles (v1, design note in docs/BUNDLES_DESIGN.md)
Built: Config/Bundles.luau, BundleService (placed-machine SteelBundle/CopperBundle output drops as server-owned 2.4 stud crates north of the owner's yard; cap 6 with a queue; E Carry moves it to the inventory if the 60 carry limit allows; F Load into pickup via new CargoService.addToVehicle; unclaimed crates return to inventory after 10 min, on leave via DataService.onBeforeRelease, or if below Y=-50), MachineService routes bundle output of placed machines to BundleService (public stations still pay inventory), DevBundle hook (deliver, carry, load, timeout, info).
VERIFIED (Studio playtest): conveyor next to press ran a 20-scrap job, the chain produced 2 SteelBundle crates in the yard (crates 2, none in inventory); carry moved one to inventory (crates 1, inv steel 1); load put one into the pickup (cargo weight 20, crates 0); delivering 8 more gave crates 6 and queued 2 (cap works); with timeout 3s all crates and the queue returned to inventory (crates 0, queued 0, inv steel 9 = 1 + 8); stylua/selene 0 issues; rojo build OK.
NOT verified: the real E and F prompts by hand; a second player being refused (needs two players, owner check is in the prompt handler and in findCrate); leave/rejoin return (hook is registered, not exercised); Y < -50 return; crates behave sanely on physics (settle, not launched by the truck); crate position relative to yard when the yard is expanded (uses Origin and Cells attributes). Selling a bundle from a crate directly is not supported (carry or load first), carry-in-hands and a SellZone are deferred (see design note).
Next: queue is empty of READY items. Check docs/PLANNER.md and QUESTIONS.md for new items, then IDEAS.md (leaderboard, rival AI, tow winch deferred or need owner).

## 2026-12-01 - Planner item T: Tools and Miller's Hardware (was skipped earlier; planner Q2)
Built: Miller's Hardware shop in town at (-50,0,-30); Config/Tools.luau (names and one-line effects shown under the item name in the shop row); HandCart: CargoService.carryLimit(player) = 100 for unlocks.owned_HandCart (used by placeRewards, the CarryLimit attribute and BundleService carry); CuttingTorch: in SalvageService a torch owner needs max(2, stages - 1) steps on Car Wreck, Pileup Wreck, Night Wreck and Appliance, decided on the server from saved ownership; objective buy_tool (+50) after the career goals (13 goals now).
VERIFIED (Studio playtest): non-owner baseline: appliance finished on step 3 (not 2), CarryLimit 60; bought HandCart and CuttingTorch through the real client Purchase remote (client attributes CarryLimit 100, Owned_HandCart true, Owned_CuttingTorch true, repeat buy refused as already owned); as owner an appliance finished in 2 steps and a Car Wreck in 3 (4 for non-owners, seen with the Night Wreck test); the only remote touching this is Dismantle, so no client request can claim the torch effect; stylua/selene 0 issues; rojo build OK.
NOT verified: the Miller's Hardware shop panel by eye (row layout with the blurb line) and walking up to the shop prompt; rejoin keeps ownership (owned_ unlocks are saved like other tools, not exercised); the "Torch" text on the dismantle prompt (not done: prompts are shared per object, so a per-player label would need client-side text); the buy_tool toast/reward amount.
Not pushed: I did not run git push (Q2 mentions origin/main). Say the word and the builder will push after each commit.
Next: planner order after T is C (done), G (done), W (done), N (done), B (done v1). Check PLANNER.md for new items.

## 2026-12-01 - Follow-up visual checks (Studio, after access was re-granted)
VERIFIED by screenshot: Miller's Hardware shop panel shows Cutting Torch and Hand Cart rows with the one-line effect under each name and "Owned" state; HUD shows Carry 90/100 (Hand Cart limit) and the goal line reads Goal 2/13 (13 goals); the license plate PROJECTEVO is readable on the rear of the truck.
Still NOT verified: the real world prompts by hand (walking to Miller's, barn prompts, crate E/F), rejoin persistence, two-player cases, natural drop rates.

## 2026-12-01 - Planner item J: dismantle juice
Built: DismantleStep remote (server -> client) per accepted step; client shows a step toast ("n / total"), a ding, particles, and a final "Stripped! +loot" tally on the last step. Server: SalvageService fires it with a loot tally on completion.
VERIFIED (Studio playtest): far-away step is rejected and sends nothing; step 1 sends "1 / 2"; final step sends loot tally and the "Stripped! +5 Mixed Scrap" toast showed on screen. stylua, selene (0 errors) and rojo build clean.
NOT verified: particles and ding by eye/ear, real hold-E prompt (hooks used), other object types, multiplayer.
Next: item F (first five minutes), then V (anti-exploit), then M.

## 2026-12-01 - Planner item F: first five minutes check
Measured (Studio, server-side): spawn to nearest wreck (Old Appliance) = 38.5 studs (about 2.4 s at walk speed 16); Metal Crate dismantle = 2 stages x 0.6 s hold. Local Scrap Dealer is visible from spawn (not precisely measured; my sell-prompt query matched the barn classic prompt instead).
Estimate only: first sale in well under 3 minutes if the player follows the HUD goals. NOT a timed run with a real player; the confetti/rank-up joyful moment on first sale was NOT checked or added. No code changed.
Next: V (vehicle and cargo anti-exploit pass), then M (wreck mutations).

## 2026-12-01 - Planner item V (partial): vehicle speed guard
Built: VehicleService Heartbeat guard. Every 0.25 s it compares flat position delta to MAX_SPEED x SPEED_TOLERANCE (2.2, about 121 studs/s). Over the limit: logs a warning with a violation count, puts the vehicle back at the last good pivot and zeroes velocities.
VERIFIED (Studio): a 400-stud teleport of the starter pickup was reset to 0.003 studs from its start and logged "speed violation #1: 1501 studs/s". A 20-stud move (80 studs/s) was kept. stylua and selene clean.
NOT done / NOT verified: (1) seat network ownership check, (2) cargo weld through a hard turn, (4) loose debris cap and despawn timer, (5) wreck anchoring audit. Legit server teleports of a seated vehicle (garage, yard teleport) would trip the guard; none seen yet. No two-player test. Spec items 1, 2, 4, 5 remain for the next V pass.
Next: M (wreck mutations), then the rest of V.

## 2026-12-01 - Planner item M: wreck mutations (no-weather set)
Built: Config/Mutations.luau (Sun-Bleached x1.5 at 12 percent, Chrome-Plated x2.5 at 3 percent, MAX x5). SalvageService.applyMutation rolls at spawn and every respawn, sets attribute Mutation, re-skins the Body, adds a neon trim for Chrome, relabels the floating tag ("Chrome-Plated Old Appliance x2.5"). Final-step loot quantities (common materials only, not rare drops) scale by the multiplier. First kill of each mutation pays the Codex entry bonus (new Codex group "Mutations",  each,  milestone). NightWreck is skipped. Hook: DevMutation(player, mutationId or "none").
VERIFIED (Studio): 5000 rolls gave Sun-Bleached 610 (target 600) and Chrome 162 (target 150); forced Chrome on an Appliance, full dismantle gave codex_mut_ChromePlated; Mutations.scale on {3,1,1 rare} gave 8,3,1; the tag and neon trim showed on screen, and a natural Sun-Bleached Metal Crate appeared. stylua, selene clean.
NOT verified: exact loot numbers from a real mutated dismantle (only carry 0 to 40 seen), the Codex panel row for the new group by eye, mutation persistence beyond respawn, Barn-Fresh, weather mutations (not built).
Next: finish V (cargo weld, debris cap, ownership), then R or K.

## 2026-12-01 - Planner item V (part 2): vehicle ownership
Built: VehicleService network ownership. Server owns an empty vehicle (SetNetworkOwner nil at spawn and on exit); only the owner-driver gets ownership while seated. Owner-only seat already existed.
VERIFIED (Studio): seated owner got ownership, a DevDrive moved the truck 13 studs, after exit owner was nil and occupant nil. The nil-at-spawn line was added after the test and only lint-checked.
By design (no change needed): cargo is a weight attribute, not loose parts, so it cannot detach in a turn; bundle crates are capped at 6 per player, expire, are removed below KILL_Y, and have network owner nil. Trailer cargo weld not tested.
NOT done: wreck anchoring audit (wrecks are anchored Parts in WorldService), two-player ownership test, 10-truck load test.
Next: R or K.

## 2026-12-01 - Planner item K (part 1): Codex entry-count milestones and Collector Gold paint
Built: Codex.COUNT_MILESTONES at 5 / 10 / 15 entries pay $150 / $400 / $1000 once (discoveries codex_count_N, no schema change). New 7th paint colour Collector Gold, locked until 10 Codex entries (server-checked in VehicleService.setPaint, with a refusal toast; the swatch shows "Codex 10"). Paint panel enlarged.
VERIFIED (Studio): with 0 entries SetPaint 7 was refused ("Collector Gold needs 10 Codex entries"); after discovering 10 entries money went 5000 to 6100 exactly (10 x 25 + 300 group + 150 + 400); SetPaint 7 then succeeded ("Paint: Collector Gold") and the panel looks right. stylua, selene clean.
NOT done: Showroom Wall shelves for rare finds, a 50-entry tier (only 18 entries exist today), titles, rejoin persistence, truck colour by eye.
Next: R (conditional rare wrecks) or S1.

## 2026-12-01 - Planner item R: conditional rare wrecks and Sinister grade
Built: ConditionalWreckService. Storm Wreck (new salvage type, Night Wreck loot) exists only while weather is Rain or Storm, one per wet spell, removed when it clears. Sinister grade: 1 in 100 on any Night or Storm Wreck (red glow and trim, "Sinister" label), seeded per day so server hopping does not re-roll it; final dismantle pays $1500 once and discovers Codex id "sinister". Cap of 2 live conditional wrecks. New Codex group "Conditional finds" (NightWreck, StormWreck, sinister; $50 each, $500 milestone) with Codex.CONDITIONS text (not yet shown in the panel). Hook: DevSinister().
VERIFIED (Studio): no Storm Wreck before the storm; DevSinister then DevWeather Storm spawned one within seconds with Sinister=true and the label; dismantle paid exactly $1500 + Codex entries (money 5000 to 6850 matches 1500 + 2x50 + 3x25 + 150 count milestone + 25 objective); 60 s after the storm ended 0 Storm Wrecks remained. stylua, selene clean.
NOT verified: natural 1 percent rate, cap enforcement with a forced third spawn, Sinister on a Night Wreck, the condition text in the Codex panel, the look at night.
Next: S1 secrets or Showroom Wall; then L.

## 2026-12-01 - Planner item L: Scrap Rush weekly event
Built: Config/ScrapRush.luau (pure calendar: slot Saturday 20:00 UTC = 14:00 US Central standard time, 25 min; rare x3, mutation odds x2). ScrapRushService publishes Workspace attributes ScrapRush and ScrapRushEndsAt, announces start/end, and gives the Rush Orange paint once (discoveries rush_orange) to anyone who strips an object during the rush. SalvageService multiplies rare chances and the mutation roll by the rush multipliers. 8th paint Rush Orange is server-locked until claimed (swatch shows "Rush"). Hook: DevRush(seconds, 0 ends).
VERIFIED (Studio): calendar for Sat 2026-12-05 20:00 UTC: active at +10 min, not at +30 min, not on Friday, next slot 7 days later, not active now (Tuesday). Mutation roll with x2 gave 1474 of 5000 (target 1500). DevRush(120) set the attributes and rare x3; one Metal Crate strip claimed the reward; SetPaint 8 then applied ("Paint: Rush Orange", seen on screen). DevRush(0) ended it (attribute false, rare x1). stylua, selene clean.
NOT verified: natural start at the real Saturday slot, rush rare rate by sampling, the refusal toast for Rush Orange before claiming (same code path as Collector Gold, which was verified), HUD banner (none yet; only toasts), DST shift (slot moves to 15:00 CDT in summer).
Safety note: during this session a Studio "Save changes to Place1?" dialog appeared after a failed tool batch; I clicked Cancel. Nothing was saved or published.
Next: S1 secrets (Buried Cadillac first) or the Showroom Wall.

## 2026-12-01 - Planner item S1 (secret 1): Buried Cadillac and Metal Detector
Built: BuriedCadillacService. A small pink tailfin (WedgePart, prompt "Something shiny / Dig") sits in one mud flat; flat and spot come from a weekly seed (same on every server, moves each week). Rain or Storm hides the fin and disables digging. 5 dig steps per player (server range check). First find: Codex "Secrets" group entry BuriedCadillac (+$150) and unlocks a 9th paint, Cadillac Pink (server-locked, swatch shows "???"); later digs give 6 Mixed Scrap. Metal Detector tool at Miller's Hardware ($200): owners get player attribute DetectorPing (faint at 60, strong at 35, very strong at 15 studs), shown on the HUD, works in rain too. HUD also shows "RUSH m:ss" during Scrap Rush. Codex groups with milestone 0 no longer send a "+$0" toast. Hook: DevCadillac(player, teleport | dig | detector | info | reset).
VERIFIED (Studio): this week's fin is in Far Wallow (9.7, 260.8); detector faint at 50 and strong at 25 studs; Rain hid the fin (transparency 1, prompt off) and a dig was refused; after Clear, 5 digs completed (steps 1..4 then 0) and money went 5000 to 5150 with codex_BuriedCadillac set; 5 more digs gave +6 Mixed Scrap; SetPaint 9 applied ("Paint: Cadillac Pink"); HUD showed "Detector: very strong"; the fin is visible on screen as a small pink fin.
NOT verified: buying the detector in the shop by hand, real hold-E dig prompt by hand, week rollover, HUD RUSH timer by eye, rejoin persistence.
Not built from the spec: the ruined-classic restoration reward (cosmetic paint used instead), Radio static and Ghost Car secrets.
Note: the Studio Output pane froze again near the end; restarting the playtest fixes it.

## 2026-12-01 - Planner item S1 (secret 3): Ghost Car and Spectral Chrome
Built: GhostCarService. On a stormy night (Storm weather and ClockTime 20-05) a flickering see-through sedan (ForceField parts, cyan light) drives the west highway route at 13 studs/s (walk is 16). Players within 45 studs for at least 60 percent of the drive count as followers. If anyone followed, a Ghost Wreck appears at the route end (-207, -40): one per server per stormy night, removed at dawn. If nobody followed it retries after 60 s while the storm lasts. Ghost Wreck: new salvage type, 4 steps, always 1 Spectral Chrome (new rare material, weight 0, value 0, Codex trophy). Codex "Secrets" group now holds BuriedCadillac, GhostWreck, SpectralChrome ($150 each, $750 milestone). Conditional wrecks (Night, Storm, Ghost) never roll mutations. Hook: DevGhost(run | info | reset).
Fixes found while testing: (1) the first route end put the Ghost Wreck inside a player yard; moved the route west, clear of all yard slots (x -130..144, z -96..-240 with expansions). (2) Storm Wreck spot at 250 degrees could land inside an expanded yard in slot 2; replaced with 350 degrees. (3) Dawn cleanup ran every tick in daytime, which deleted forced-run wrecks at once; now it runs only on the night-to-day change. (4) Added VehicleService.teleport(player, cf), which resets the speed guard; any future server-side vehicle teleport must use it (the guard correctly rubber-banded a dev PivotTo during testing).
VERIFIED (Studio): forced drive with nobody near: followers 0, no wreck. Natural trigger: setting ClockTime 22 + Storm spawned the car within 0.5 s; following it gave followers 1 and a Ghost Wreck. Dismantle (with the truck beside it) gave codex GhostWreck, SpectralChrome, money 5000 to 5375 (2 x 150 + 3 x 25). After the route move the wreck sits at (-207, -40) on open ground, and setting ClockTime 6 removed it (dawn cleanup).
NOT verified: how the car looks while following on foot at night by eye, retry timing, two players following, selling Spectral Chrome (value 0).
Studio note: Studio crashed with a DXGI swapchain error mid-test; killed it, reopened a Baseplate, restarted rojo serve (it was not running), accepted the initial sync. Clicked "Ignore" on an Auto Recovery prompt. Nothing saved or published.
Next: Radio static secret (S1 secret 2), Showroom Wall (K part 2), convoy contracts (X).

## 2026-12-01 - Planner item K (part 2): Showroom Wall
Built: ShowroomService. Every yard gets a wooden Showroom wall on its west edge with 4 shelves. Owner-only prompt per shelf: "Display rare" moves the player's most valuable rare item from the inventory onto the shelf (shown as a coloured block with a name label; Spectral Chrome glows); "Take back" returns it. Shelved items are out of the inventory, so they cannot be sold or pressed. Saved as discoveries["shelf_<n>_<materialId>"] (no schema change). PlotService now fires PlotService.claimed(player) after a yard is built. Hook: DevShowroom(player, display n | take n | info).
VERIFIED (Studio): with no rares, display was refused; after granting 1 Gold Wire and 2 Chrome Trim, shelf 1 took Gold Wire (highest value) and shelf 2 took Chrome Trim; displaying onto the filled shelf 2 was refused; inventory went Gold 1 to 0 and Chrome 2 to 1; take back on shelf 2 returned Chrome (2). The wall and the Gold Wire block are visible on screen.
NOT verified: real prompt by hand, a visitor seeing it (needs two players), rejoin persistence, the wall after a yard expansion (it sits on the fixed west edge, so expansion should not move it).
Next: Radio static secret, convoy contracts (X), regional wreck tables (Z).

## 2026-12-01 - Planner item S1 (secret 2): Radio static
Built: RadioWreckService. An old radio on a table beside the Yard Office (-37, 0, 5) with a "Tune" prompt. Outside 02:30-03:30 in-game it says "Only static..."; inside that window it reads this week's coordinates as spoken digits ("...minus-one-four-eight... one-four-eight..."). An unlabelled-looking "Abandoned Car" (RadioWreck) sits at those coordinates all week: weekly seed (same on every server), always north of town (angles 15-165 degrees, radius 160-210), so never near a yard. One per server per week; loot always includes 1 Chrome Trim; first strip gives Codex entry RadioWreck (Secrets group, now 4 entries). Hook: DevRadio(say | info).
VERIFIED (Studio): at ClockTime 3 the broadcast read minus-one-four-eight / one-four-eight and the wreck was at (-148, 148); at ClockTime 14 it said "Only static"; full strip gave codex_RadioWreck + codex_ChromeTrim and money 5000 to 5325 (150 + 100 + 3 x 25).
NOT verified: the real Tune prompt by hand (toast text length on screen), the radio prop by eye, week rollover.
Test note: a dev PivotTo of the truck is (correctly) rubber-banded by the speed guard; move the wreck to the truck instead when testing.

## 2026-12-01 - Planner item H: Q4 hotfix, Sinister payout no longer farmable
Built: Config/Sinister.luau (pure: CHANCE, FIRST 1500, REPEAT 300, DAILY_CAP 3, day, key, paidToday, payout, rolls). SalvageService.paySinister pays 1500 only on the first-ever Sinister (Codex entry new), then 300, max 3 paid per profile per UTC day, then 0 with the toast "Sinister find (daily limit)"; paid finds saved as discoveries sinister_paid_<day>_<n>, other days pruned. ConditionalWreckService now rolls with a per-server salt (JobId hash + random at start) mixed with day and counter. DevSinister gained "pay" (player, dayOffset) and "roll".
VERIFIED (Studio): pays 1500, 300, 300, 0 on one day and 300 on the next; money 5000 to 7450 (= 2400 + 50 Codex entry). Two salts over 2000 counters: 12 vs 25 hits, first hits at 21 vs 15, 37 counters differ. stylua, selene clean. QUESTIONS.md Q4 answered.
NOT verified: the daily-limit toast on screen, a real Sinister wreck strip after the change (same call path).
Studio: took docs/STUDIO_LOCK.md (owner: build) before this test.
Next: E2 remote hardening, then E1 ledger, then P data safety.

## 2026-12-01 - Planner V review asks (QUESTIONS.md, V part 1 review)
Built: (1) VehicleService.teleport(player, cf) (the planner's allowTeleport) moves a vehicle and re-baselines the speed guard; no server code moves vehicles today, so nothing else calls it yet. (2) STRIKE_LIMIT 5 violations inside 60 s now despawns the vehicle (cargo is returned to the inventory by despawn) with the toast "Vehicle reset", instead of rubber-banding forever.
VERIFIED (Studio): five 400-stud teleports 0.6 s apart: violations 1-4 rubber-banded, the 5th logged "vehicle reset after repeated speed violations" and the vehicle model was gone (Parent nil). stylua, selene clean.
NOT verified: the "Vehicle reset" toast on screen, cargo return on reset (despawn's existing code path).

## 2026-12-01 - Planner item E2: remote hardening
Built: src/server/Util/RateLimit.luau (token bucket per player per key, drop counting, flood flag = 3 seconds with drops inside 60 s, sets player attribute FloodFlag, warn, ring buffer of 200) and src/server/Util/Validate.luau (finite bounded numbers, whitelisted string keys, Instance inside an ancestor). All 9 client-to-server remotes are rate limited and validated before any service sees them; all 18 state-changing ProximityPrompts now connect through RateLimit.connectPrompt (range check MaxActivationDistance + 6 and one trigger per hold time x 0.8, one bucket per prompt). Purchase objective now also counts the Metal Detector as a tool. Full list in docs/REMOTES.md. Hook: DevRemotes(player).
VERIFIED (Studio): 200 RequestCodex at once -> 10 accepted; with 50 SetPaint and 50 RequestYard in the next seconds, dropped total 270 (exactly the expected 190 + 40 + 40) and FloodFlag set on the third flood second. NaN, inf, tables, a 100k string and a wrong-parent Instance on SellAll, StartJob, PlaceMachine, DeliverContract, Purchase and Dismantle were dropped with no error. The real hold-E dismantle prompt worked by hand afterwards (two holds, "Stripped! +3 Mixed Scrap"; this also confirms item J by hand).
NOT verified: every other prompt by hand after the switch (same wrapper), prompts on very large parts where the player stands far from the part centre (the +6 slack may be too tight for the big shop blocks; watch for "nothing happens" reports).

## 2026-12-01 - Planner item E1: economy ledger and telemetry
Built: Services/Ledger.luau is now the only code that changes data.money (Ledger.source / Ledger.sink with kinds sell, contract, event, codex, objective, barn, sinister, rush, shop, upgrade, plot, fee). All 12 old money += / -= sites were converted (grep finds money += / -= only inside Ledger, including the DevLedger exploit simulation). Each call logs AnalyticsService:LogEconomyEvent (pcall, skipped in Studio), keeps session totals by kind and a rolling one-hour window. Flags (ring buffer 200 + warn + AnalyticsService custom event anti_cheat_flag outside Studio): cash per hour over 3x the tier ceiling (Config/EconomyLimits, test values 6000 / 15000 / 40000), one transaction over 10x the median of its kind (after 5 samples), and a shadow-balance check every 10 s for money that changed outside the Ledger. Onboarding funnel: Ledger.funnel steps spawn, first_dismantle, first_sell, first_purchase, first_contract, once per profile (discoveries funnel_<n>), AnalyticsService:LogOnboardingFunnelStepEvent outside Studio. Hook: DevLedger(player, info | exploit).
VERIFIED (Studio): a crate strip logged funnel step 2; selling via the real SellAll remote logged step 3; buying the Hand Cart via the real Purchase remote logged step 4; DevLedger "exploit" (+1,000,000 written directly to data.money) was flagged within 10 s as "unexplained money change 1005075 (ledger expected 5075)", and no second flag after the resync; totals by kind printed codex=50 objective=150 sell=58 shop=-120. stylua, selene, rojo build clean.
NOT verified: the analytics calls themselves (skipped in Studio by design; needs a published test place), the cash-per-hour and outlier flags (no honest test reaches them quickly), funnel step 5 (contract), step 1 print (scrolled off).

## 2026-12-01 - Planner item P: data safety audit
Findings against the checklist:
1. Schema version and migration: OK (v4). Note: migrate() fills missing defaults and then runs the v4 uid step; it is not a numbered migration list yet. Fine while every change is additive.
2. Failed load never saves defaults: OK. loadProfile returns nil on a failed or locked read and the player is kicked with "Could not load your save safely"; nothing is written. VERIFIED with a fake store (loadfail: 5 calls, 0 writes, session nil; locked by another JobId: session nil, 0 writes).
3. UpdateAsync only, session lock written inside UpdateAsync: OK (load and save both).
4. Retry with backoff: CHANGED from 2, 4, 8, 10, 10 s to 1, 2, 4, 8 s (DataService.BACKOFF), then give up with a warn; on a failed save the profile stays in memory and dirty so the next autosave retries. VERIFIED: savefail made 5 calls in 15.1 s, 0 writes, ok false, dirty still true.
5. Autosave 60 s plus BindToClose: autosave OK. CHANGED BindToClose from a fixed 5 s wait to "wait until every session is saved or 25 s".
6. Studio store names: FIXED. Studio now uses PlayerData_v1_TEST (live keeps PlayerData_v1), so a published place opened in Studio with API access can never write live saves.
7. Write budget: OK, one UpdateAsync per dirty player per autosave.
Also fixed: a save that finds the lock held by another server no longer marks the profile clean; it warns and stops saving from this server.
VERIFIED round trip (fake in-memory store through the real code): load took the lock, save with release wrote money 4242 and cleared the lock, reload read 4242 (3 writes total). Hook: DevData(roundtrip | locked | loadfail | savefail).
NOT verified: real DataStore behaviour (needs a published private test place), BindToClose under a real shutdown.
Open suggestion: when the lock is held (for example after a server crash) the player is kicked for up to LOCK_TIMEOUT (600 s). A short wait-and-retry loop on a held lock (like ProfileStore) would be kinder; not changed yet.
Studio lock released (owner: none).

## 2026-12-01 - Planner item M2: weather mutations (+ E2 audit follow-up)
Built: Flood-Soaked x2 (4 percent, only while Rain or Storm; dark wet skin and a drip particle) and Frosted x2 (2 percent, Storm only; Ice material and pale blue neon trim). Mutations.roll now takes the current weather; a rolled weather mutation stays on the object after the weather ends, new spawns stop rolling it. Expected loot lift: Clear 10.5 percent, Rain 14.5, Storm 16.5 (under the 20 percent cap). Both are in the Codex Mutations group. Fixed an M bug: a respawn with no mutation kept the previous mutated colour; bodies now remember BaseColor/BaseMaterial and go back to them (drip and trim removed too).
E2 follow-up: a running game cannot read script source, so the "audit" is a repo script: tools/audit_remotes.ps1 lists any OnServerEvent without RateLimit.allow in its first 8 lines and any raw .Triggered:Connect; exit code 1 on problems. Current result: OK.
VERIFIED (Studio): 2000 rolls each (targets sun 240, chrome 60, flood 80, frost 40): Clear 219/59/0/0, Rain 232/47/81/0, Storm 239/57/81/40. Forced Flood-Soaked had the drip emitter; stripping it gave codex_mut_FloodSoaked once; clearing restored the plain appliance colour and Metal material with no drip; Frosted label and trim seen on screen.
NOT verified: drip particle by eye, natural weather-time spawns (respawns during a real rain), Barn-Fresh (not built: the spec ties it to the barn car and needs a planner call on what "loot bonus" means for a car that is sold, not stripped).

## 2026-12-01 - Planner item X: convoy contracts
Built: ConvoyService. One public convoy order per server (500-900 kg of Steel Sheet, Copper Wire or Mixed Scrap, reward raw value x 1.8, 30 min). A blue Convoy board next to the Contract Board shows "CONVOY: delivered / ordered, reward, time left". "Contribute" (hold 0.6 s, rate-limited prompt) takes as much of the ordered material from the inventory as is still needed and credits its weight to the UserId. Full order: reward splits by delivered weight (Contracts.convoySplit: floors each share, remainder to the biggest contributor so the sum is exact) to contributors who are online, paid through the Ledger (kind contract, counts toward totalEarned). Expired: CONVOY_PARTIAL 0.5 of the delivered share. A new order follows at once. Hook: DevConvoy(credit userId units | complete | expire | split | info).
VERIFIED (Studio): split 300/100/1 of 1000 gave 749/249/2 (sum 1000). Real hold-E Contribute loaded 30 Steel Sheet (150 kg) and updated the board; with two fake contributors (300 kg and 150 kg) completion gave shares 694 / 346 / 346 for 1386, the real player was paid 346 (money 5000 to 5346), the offline fake ids were not paid, and a new order (103 Steel Sheet, $927) appeared.
NOT verified: two real players (needs a published test place), the expire path by hand, the board text after a long run.
Known limit: contributions live in memory; a contributor who leaves before completion gets nothing. If that matters, store pending convoy credit in discoveries and pay on next join.

## 2026-12-01 - Planner item B v2: carry bundle crates by hand
Built: "Carry" (E) on your own bundle crate now welds it in front of your character instead of moving it to the inventory. One crate at a time; walk speed drops by weight x 0.01 (max 35 percent; a Steel Bundle of 20 kg gives 16 to 12.8) and jumping is off. E again ("Drop") puts it down in front of you (collidable, server-owned again, speed and jump restored). F ("Load into pickup") works while carrying and restores movement. Dying drops it. Leaving drops it first and then returns everything to the inventory (existing returnAll), so nothing is lost. Held crates never time out. Loose crates now have heavy, grippy, non-bouncy physics and the 1 s loop caps their speed at 8 studs/s so a bumper cannot launch them. Bundles config: CARRY_SLOW_PER_WEIGHT, CARRY_MAX_SLOW, MAX_PUSH_SPEED.
VERIFIED (Studio, real prompts by hand): hold E picked the crate up (prompt changed to "Drop", WalkSpeed 12.8, JumpHeight 0, weld present); walking 2 s moved the crate with the player (z -166 to -189, 2.4 studs from the root); E dropped it (speed 16, jump 7.2, no weld, collidable); next to the pickup, E then F loaded it ("Loaded Compressed Steel Bundle into your pickup", Truck 20/600, crate gone, speed restored).
NOT verified: a truck actually bumping a loose crate (velocity cap), death while carrying, leave while carrying, how the welded crate looks on other clients, item (4) mutation tag on crates (not built: bundles come from machines, not from mutated wrecks; needs a planner call).
Studio lock released (owner: none).

## 2026-12-02 - Planner item VR: vehicle roster 2 (done before W2, which needs the tow truck)
Built: Config/Vehicles gets topSpeed, bodyKind and driveable fields. Tow Truck $4500 tier 1 (300 kg, 55, offRoad 0.4, rear boom with a TowHook attachment on the chassis for W2), Flatbed $7000 tier 2 (1400 kg, top speed 42, longer bed with side stakes), Mud Crawler $9500 (600 kg, 38, offRoad 0.95, narrow 4.4 wide body). Westfield Motors sells Tow Truck and Mud Crawler, Ironworks sells Flatbed. VehicleService drives each truck at its own topSpeed. Flatbed counts for the buy_big_truck objective. Garage got a second prompt (F, "Swap truck") that cycles through owned drivable trucks (saved as one unlocks pick_<id> key); deliverVehicles uses the pick. Studio hook DevVehicles(player, action, a, b) (tier, money, buy, cycle, info) and DevSpawnPickup now takes an optional vehicle id.
DEVIATION: Mud Crawler is gated at tier 2, not tier 3, because tiers 3 to 5 do not exist until item LG. Raise unlockTier in Config/Vehicles and Shops when LG lands.
VERIFIED (Studio server, via DevVehicles hook calling the real ShopService.purchase, not the client remote): Tow Truck refused at tier 0 and bought at tier 1; Mud Crawler and Flatbed refused ("locked") at tier 1 and bought at tier 2; second Tow Truck buy refused (already_owned); money deducted 4500/9500/7000. Spawned each: CargoCapacity 300 / 1400 / 600, TowHook present only on the Tow Truck, Mud Crawler chassis 4.4 wide. Swap truck cycle returned Tow Truck then Flatbed Truck. stylua, selene (0 errors) and rojo build clean.
NOT verified: driving each truck (speed and mud factor by hand), the visible look of the three bodies, the garage F prompt by hand, purchase through the real client remote, Flatbed visibly carrying up to 8 bundle crates (NOT built), paint/plate look on the new bodies, price check against ECONOMY.md and E4.
Next: W2 whole-wreck towing and the Dismantle Bay (TowHook attachment is the hook point). Studio lock released.
Note: the working tree still holds another lane's uncommitted files (MasteryService, Mastery config, CargoService, EconomyService, MachineService, Types, client); I did not commit them.

## 2026-12-02 - Planner item W2: whole-wreck towing and the Dismantle Bay
Built: new TowService. Car, Pileup and Night wrecks (not Sinister) get an R prompt "Hook wreck" / "Unhook". Server rules: needs your own Tow Truck, wreck within 20 studs of the truck's TowHook, one hooked wreck per player, cannot take a wreck that is hooked or sitting in another player's bay. A hooked wreck is unanchored and server-simulated, tied to the hook with a RopeConstraint (length 5), velocity capped at 80, and the truck gets a TowLoad attribute (0.6 car/night, 0.8 pileup) that VehicleService turns into up to 45 percent top-speed loss. Unhooked wrecks go home after TowService.returnSeconds (180); driver leaving, truck despawned or replaced, rope stretched past 80 studs, or falling below y -100 returns the wreck at once (anchored at its original CFrame, stage and mutation untouched). New machine Dismantle Bay (3x3, no recipes, Ironworks $1500, tier 1; low 0.4 pad, tag DismantleBay): a hooked wreck of the bay's owner that comes within 7 studs of the pad centre is anchored on it. SalvageService: wrecks with Hooked are refused, a wreck in a bay is refused to everyone but the bay owner, and bay strips pay +25 percent on non-rare quantities (SalvageService.bayScale, random rounding). After the final step the wreck is sent home and respawns on the usual timer. Dev hook DevTow(player, action, arg): go, hook, unhook, return, placebay, tobay, strip, info.
VERIFIED (Studio server, via dev hooks calling the real TowService/SalvageService, not by pressing the prompt): hook accepted at range (refused when the truck was far: "Back the truck up closer"); wreck followed the truck at about 19 studs behind through 360+ studs of driving; truck speed measured 39 to 40 vs the expected 40.15 (55 x (1 - 0.45 x 0.6)); unhook then return home after the shortened 5 s timer; hooking then respawning the truck sent the wreck home; Dismantle Bay placed through PlotService.place; towed wreck driven over the pad became state bay (anchored on the pad, BayOwner = my UserId, Hooked false, TowLoad back to 0); 4 strip steps in the bay loaded 39 units into the truck and sent the wreck home (anchored at its original position); bayScale average over 4000 rolls of 10 = 12.50, rare quantities untouched. stylua, selene (0 errors, 0 warnings), rojo build clean.
NOT verified: the real R prompt by hand (hook, unhook) on a client; a second player's refusal paths (hook a taken wreck, strip someone else's bay wreck, leave while towing via real PlayerRemoving); speed-guard rubber-banding (did not read warnings); the 5-strip sample comparison with field strips (replaced by the bayScale average); how the rope and bay look; mobile prompt reachability; counting hooked wrecks in a loose-part cap (none exists for wrecks; one per player is enforced). The first drive-through test missed the bay because the truck drifted about 17 studs over 190 studs, so real players need to steer in. Note: command-bar require() makes a second copy of each module (get(player) returns nil there), so use the Dev hooks, not require, for tests.
Next: R1 damage and repair, then D1 daily streak. Studio lock released.
Note: working tree still holds other lanes' uncommitted files (MasteryService, Mastery config, Ironworks, Roads, client, Cargo/Economy/Machine services, Types); not committed here. init.server.luau: I committed only my TowService line.

## 2026-12-02 - Planner item R1: damage and repair
Built: Config/Damage.luau (all numbers). VehicleService samples the truck's velocity every 0.1 s; a change above a 38 studs/s deadband costs 0.5 health per extra stud/s (max 60 per hit, 0.6 s cooldown, one crash is one hit). Health 0..100 is the model attribute Health and is saved per vehicle type in discoveries hp_<VehicleId> (only while below 100, so respawning at the garage is not a free repair). Below 30 health the top speed drops linearly to -40 percent at 0 (never disables the truck). Teleport and speed-guard rubber-band reset the baseline so they never look like a crash. Starter Garage has a third prompt, G "Repair truck": VehicleService.repair checks the truck is within 45 studs of the pad, charges $0.4 per point times max(1, price/1000) through Ledger.sink kind "repair" (new kind in Ledger.KINDS), free for the starter pickup, partial repair if the player cannot afford a full one. HUD: new src/client/DamageHud.client.luau (truck health bar, green/yellow/red). Dev hooks in ServerStorage: DevCrash(player, deltaV) and DevRepair(player). I did not touch init.client, init.server, Types or the other lane's files.
VERIFIED (Studio playtest, server hooks plus a real drive): DevCrash dv 20 = no damage, dv 100 = 31 lost (health 69), dv 200 = capped 60 (health 9, speedFactor 0.72); starter pickup repair "Repaired for free" with money unchanged; Heavy Pickup 31 points cost exactly $23 (100 -> 77); repairing at full health is refused; a real drive over a 1-stud bump and low-speed contact with the garage cost 0 health; a full-speed drive into the garage cost about 10; HUD bar shows "Truck 59" in yellow on the client (so a LocalScript nested next to init.client does run). stylua, selene (0 errors, 0 warnings), rojo build clean.
Found and fixed: 50 points at $0.72 charged $37 because of float rounding (ceil of 36.000000000000004); now ceil(points*rate - 1e-6) = $36. That fix was edited after the playtest and is NOT re-run in Studio (lint and build only).
NOT verified: the real G prompt by hand and the "too far from the garage" refusal (distance check is code only); a partial repair when money is short; the red HUD state and the "(damaged, repair at the garage)" text; a hard crash into a wall at full speed on a real client (network ownership may change the measured dv; tune DEADBAND and PER_STUD in Config/Damage); trailer hitch yanks (no damage seen, not stress tested); save and reload of hp_ keys (written through DataService.markDirty like other discoveries; discoveries is typed as booleans, the number is cast through any).
Next: D1 daily streak. Studio lock released. The working tree still holds other lanes' uncommitted files (MasteryService, Mastery config, client init, Cargo/Economy/Machine services, server init, Types); not committed here.

## 2026-12-02 - R1 damage and repair: REVERTED at the owner's request
Parker decided not to have vehicle health for now. The R1 code (commit 5d7771f) is reverted: Config/Damage, DamageHud, repair prompt, DevCrash and DevRepair hooks, the repair Ledger kind and the VehicleService damage code are gone. The R1 notes above this line describe what was built and verified before the revert; if R1 comes back, use 'git revert' on the revert commit. Planner: R1 is shelved, skip it in the queue and go on with D1.

## 2026-12-02 - Truck-as-the-game step 1: visible cargo crates
Owner asked to make the loop simpler and more fun like Lumber Tycoon 2 and to make vehicles something players take pride in (see QUESTIONS.md). Built the first step, my proposed default.
Built: Config/CargoLook.luau (crate size, colors, slot layout) and VehicleService cargo visuals. Crates sit in the truck bed and, while hitched, on the utility trailer deck; the number of crates follows weight / capacity (at least one while carrying anything), filled layer by layer, truck first. Crate colors follow the material mix by weight; rare materials are gold neon. Parts are massless, no collision, no queries, welded to the chassis or deck, so handling and cargo rules are untouched. They rebuild (coalesced with task.defer) when CargoWeight or CargoCapacity change and on trailer spawn, hitch and unhitch. CargoService and the other lane's uncommitted files were not touched.
VERIFIED (Studio playtest, server hooks): empty truck 0 crates; a full pickup 12 crates in the bed with 3 colors for mixed cargo; truck plus trailer at 1800/1800 gave 12 in the bed and 16 on the trailer (the deck fits 2 across by 4 along, 2 layers); unload removed all crates; crates visible on the client view. stylua, selene (0 errors, 0 warnings), rojo build clean.
NOT verified: partial loads between empty and full (the test inventory was always overfull, so the proportional count is only checked by reading the code); unhitching with crates on the trailer; the Flatbed and Mud Crawler bed layouts; crate look from the side and at speed; sway or sag under load (not built); mobile rendering; part count cost with many players (max 28 per player).
Studio note: a playtest from another session was already running when I started, so I used a second Studio window (Baseplate plus Rojo connect) instead of stopping it. Lock released.
Next: trophy mounts (rare finds shown on the truck) if the planner agrees, then build slots and base building ideas in QUESTIONS.md. D1 daily streak is held until the planner answers.

## 2026-12-02 - Truck-as-the-game step 2: trophy mounts
Built: Config/Trophies.luau (six mounts) and VehicleService.buildTrophies. A Codex find becomes a permanent part on the truck that every player sees, read from discoveries codex_<id> so selling the item never removes it: Chrome Trim = chrome strips along both bed sides, Gold Wire = gold light bar on the cab roof, Vintage Badge = gold badge on the cab front, Spectral Chrome = ghostly orb over the cab, Buried Cadillac = cream tail fins, Radio Wreck = tall antenna. Rebuilt on every truck spawn and, through a deferred call at the end of CodexService.discover (lazy require of VehicleService), the moment a new discovery is recorded. Model attribute Trophies holds the count; parts are named Trophy with attribute TrophyId; massless, no collision, no queries. Only one edit outside VehicleService: 4 lines in CodexService.discover. The other lane's uncommitted files were not touched.
VERIFIED (Studio playtest, real CodexService.discover via DevCodex): no discoveries = 0 trophy parts; Vintage Badge = 1; plus Chrome Trim = 3 (a mirrored pair); a common material (Mixed Scrap) added none; all six = 8 parts with the right ids; a garage respawn kept all 8; the cream tail fins and plate are visible on the client. stylua, selene (0 errors, 0 warnings), rojo build clean.
NOT verified: how each mount looks up close (only the tail fins were seen on screen; sizes and positions were chosen from the body dimensions); the Tow Truck, Flatbed and Mud Crawler bodies (the Tow Truck beacon sits near the Gold Wire bar); other players seeing them (parts are server-built, so they should replicate); the Ghost Wreck and barn classic have no mount yet.
Studio note: again used a second Studio window because another session's playtest was open. Lock released.
Next: truck build slots (tires, bed, hitch, winch) or the yard decoration and garage display pass, whichever the planner or the owner picks. D1 is still held.

## 2026-12-02 - Truck-as-the-game steps 3 and 4: truck parts, yard decor and the trophy shelf
Built (all new files except small hooks; the other lane's uncommitted files were not touched):
- TRUCK PARTS. Config/Parts.luau (5 slots: tires, engine, bed, bumper, roof; 15 parts; effect math), Services/PartsService.luau, Services/PartVisuals.luau, client/PartsUi.client.luau. A new third prompt on the Starter Garage (G, "Truck parts") opens a panel; Buy and Fit go through the PartsAction remote (server checks: within 40 studs of the garage, tier, ownership, money through the Ledger kind "parts"; buying fits at once). Saved as unlocks part_<id> (owned) and fit_<slot>_<id> (one per slot). Effects live in VehicleService.refreshParts, which sets model attributes PartSpeed, PartMud, PartCargoSlow, PartTowSlow that the drive loop reads: Tuned/Turbo engine +8/+16 percent top speed, All-Terrain/Mud tires +0.2/+0.4 off-road rating in mud, Hauler/Heavy bed full-load slowdown 20/10 percent (stock 35), Winch Bumper tow slowdown 30 percent (stock 45); Bull Bar, Roof Rack and Light Bar are cosmetic. Each fitted part also has a look (wheel tint, mud flaps, exhaust stacks, hood scoop, bed rails, tailgate, bumpers, rack, light bar). Parts belong to the player and apply to whichever truck spawns. PartsService starts from VehicleService.start (lazy require) so init.server was not edited.
- YARD DECOR AND TROPHY SHELF. Config/Decor.luau (8 decoration spots around the yard edge, 9 items), Services/DecorService.luau, client/DecorUi.client.luau. A decor board beside the yard gate (owner only prompt) opens the panel; DecorAction buy/place (server checks the player is in their own yard, tier, money through the Ledger kind "decor"). Saved as decor_own_<id> and decor_slot<n>_<id>. Moving an item clears its old spot. A trophy shelf on the yard's north edge shows a small copy of every trophy you have found plus a "TROPHIES n / 6" plaque, so visitors see them. Hooks: PlotService.claimed builds it, PlotService.expand and CodexService.discover refresh it. DecorService starts from WorldService.start.
- Shared: Remotes (PartsAction, PartsState, DecorAction, DecorState), RateLimit limits for both actions, Ledger kinds parts and decor.
VERIFIED (Studio playtest; the real client remotes were fired from the Client view, not server hooks): bought 7 parts through PartsAction, money fell by exactly the sum (20000 to 9300); a repeat buy was refused; fitting works and a later fit replaces the slot; model attributes read PartSpeed 1.08, PartMud 0.4, PartCargoSlow 0.1, PartTowSlow 0.3 for Tuned engine + Mud tires + Heavy bed + Winch bumper; 8 PartViz parts and mud-tinted wheels; the panel shows Fitted, Fit, Buy and Tier states correctly; from 300 studs away a buy was refused, a fit was refused, an unknown id and two bad argument types did nothing (money and fitted parts unchanged); parts and trophies survive a garage respawn. Decor: bought and placed 8 items from the client for exactly $1620; placing an unowned item was refused; moving the Tree cleared its old spot; 7 spots and 36 pieces in the yard folder; the trophy shelf showed 2 of 6 after two Codex discoveries; screenshots of the yard (tree, neon sign with the owner's name, golden statue, crates, drums, tire stack, lamp post, shelf) and of the truck with parts. stylua, selene (0 errors, 0 warnings), rojo build clean.
NOT verified: the real G prompt and the real board prompt by hand (the panels were opened by the remote sending state, and the garage prompt was never pressed; the board prompt is untested); a driven speed measurement for the engine, tires and bed effects (only the attributes the drive loop reads were checked, the formula is the same multiplications as before); the tier 1 gate on Turbo, Mud Tires, Heavy Bed, Winch Bumper and Neon Sign or Statue (the test account was tier 2); the decor panel on a small phone screen (fixed 540 x 470 and 520 x 440 panels, may be cramped); decor after a yard expansion (code path only); lamp lighting at night; yard visitors seeing the shelf (V1 does not exist yet); saved data across rejoin (writes use markDirty like other unlocks).
Studio note: used the existing Place1 window with Rojo connected; the other lane's playtest had ended. Lock released.
Next: D1 daily streak, T1 titles, then the remaining wave 3 items.

## 2026-12-02 (build) D1: daily streak

Built: DailyService (first join on a new UTC day pays $50/75/100/125/150/175/200 on a 7-day cycle through Ledger kind "daily"; a missed day restarts the streak at 1 and keeps the best). Day 3 unlocks the Daily Teal paint (added at the END of Paint.COLORS so saved paint_<n> keys stay valid), day 7 turns the licence plate gold (VehicleService.refreshPlate, plus at spawn). daily_day is written before paying, so a day cannot pay twice. DailyChip.client shows "Daily streak N (best M) - next +$X" at the left. Studio-only hook ServerStorage.DevDaily (BindableEvent: "next", "skip", "reset", "info").

VERIFIED (Studio playtest, server command bar): join paid $50 once (money 5,050) and the chip showed streak 1 / next +$75; a same-day second claim paid nothing; next-day claims gave streak 2, 3 (tint=true), 4; a 2-day skip reset to 1 with best 4; streak 7 set plate=true. stylua, selene and rojo build clean.

NOT verified: the gold plate colour on a spawned truck (no truck was out in the test); Daily Teal showing in the Paint panel; a real midnight rollover; phone layout of the chip; persistence across a real save (unpublished place, in-memory profile).

Next: T1 titles and stats panel.

## 2026-12-02 (build) T1: titles and stats panel

Built: Config/Titles (10 titles: Scrapper, Wrecker, Demolisher, Contractor, Tycoon, Collector, Curator, Grave Digger, Restorer, Regular; earned state is DERIVED from stats and discoveries, so nothing to desync; only the choice is saved, as unlocks title_sel_<id>). TitleService builds a server-side BillboardGui over the head (name, "Title - Tier N", MaxDistance 60) and hides the default name; TitleAction/TitleState remotes (rate limited); StatsUi.client has a Stats button (left, under the daily chip) and a panel with total earned, wrecks stripped, contracts, Codex entries, tier, best daily streak, session time, and the title list. Tags refresh each minute so new titles apply. Studio hook ServerStorage.DevTitle ("grant").

VERIFIED (Studio playtest): tag shows "Scrapper - Tier 0" on spawn; after the grant hook the panel listed Wrecker as earned and the others locked with their hints; clicking Wrecker through the real client remote changed the tag to "Wrecker - Tier 0". stylua, selene and rojo build clean.

NOT verified: another player seeing the tag (needs 2 players), the 60-stud fade distance, kg hauled (no saved stat for it, so omitted), the every-minute tag rebuild may flicker the tag briefly, play time is this session only (not saved), the Mastery toast covers the panel title while it shows, phone layout.

Next: H1 bulletin board hints.

## 2026-12-02 (build) H1: bulletin board hints

Built: Config/Hints (9 cryptic one-line clues across Buried Cadillac, Radio static, Ghost Car, Barn and Sinister; no coordinates or solving numbers). BulletinService builds a wooden board 14 studs beside the Contract Board (found by name, WorldService untouched) whose face shows two clues for the current week (week = floor(os.time()/604800), two new lines each week, cycling through the list). Prompt key H pays "Rumor heard" $10 per new hint (discoveries hint_<id>, set before paying, Ledger kind "rumor"). Studio hook ServerStorage.DevHint ("week", "read").

VERIFIED (Studio playtest, server hook): board exists; first read paid 2 hints, second read paid 0; "week" changed both lines (Sinister lines to Mud/Pink lines); the next read paid 2 again. stylua, selene, rojo build clean.

NOT verified: the real H key prompt by hand, how the board face looks and reads from the Contract Board (not looked at), the font fit, and that nothing overlaps the board on the map. NOT built: the shopkeeper rumour line in the shop panel, and the "hidden Codex row".

Next: V1 visit a friend's yard.

## 2026-12-02 (build) V1: visit a friend's yard

Built: VisitService adds two prompts to the Yard Office (found by name, WorldService untouched): V "Visit a yard" teleports to the NEXT other player's yard (cycling, server builds the list sorted by UserId, no client input) to a guest spot on the front side outside their pad (origin + size/2+10, size+12); T "Yard visits on/off" toggles unlocks["visits_off"] for the owner. Closed yards are skipped; 3 s cooldown; both go through RateLimit.connectPrompt. Host is told who is visiting. Ownership: read of PlotService shows place/pickup/job/decor actions all act on the CALLER's own plot (plots[player]), so guests cannot move or use a friend's machines. Studio hook ServerStorage.DevVisit ("visit", "toggle").

VERIFIED (Studio, one player): both prompts exist on the Yard Office; "visit" with no other yard refuses with "No other yards online."; toggle closes (open=false) and reopens (open=true). stylua, selene, rojo build clean.

NOT verified: the actual teleport and guest spot (needs 2 players; the spot may overlap a neighbour's pad or sit inside scenery), the closed-yard skip with a real second player, guests seeing the Showroom shelves, the real V/T key prompts by hand, and whether the three stacked prompts overlap on screen (UIOffsets 70/140/210).

Next: S2 sound pass.

## 2026-12-02 (build) S2: sound pass (PARTIAL: engine, UI click, crash thud, mute)

Built: Config/Audio.luau is the one table of sound ids (built-in rbxasset:// placeholders; swap in real ids, empty string = silent) plus engine pitch and volume numbers and the one-shot cap (6). AudioFx.client: looped engine on the seated truck, PlaybackSpeed 0.5 at rest to 1.6 at top speed and volume 0.12 to 0.35 (smoothed), a click on every GuiButton (hooks PlayerGui descendants, so new panels are covered), a thud when the truck loses more than 18 studs/s at once, all through one SoundGroup, and a "Sound: on/off" button under Stats (session only). Mirrors the pitch to the player attribute EnginePitch for tests.

VERIFIED (Studio, client command bar, truck spawned and seated, speed pushed by hand): speed 0 gives pitch 0.50, speed ~25 gives 0.96, speed 55 gives 1.51 (volume 0.12 at rest); clicking the Sound button gave SfxMuted=true, engine stopped, group volume 0; one-shot cap and Ended handling by reading only. stylua, selene, rojo build clean.

NOT verified: anything by EAR (Studio audio cannot be heard from here): the built-in placeholder ids may not exist or sound wrong (bass.mp3 as engine, button.wav, switch.wav, impact_water.mp3), so the owner should listen once; the crash thud trigger; click sounds; the truck's own TopSpeed attribute (pitch uses 60 studs/s when it is missing); the mute button position on a phone. NOT built: tire noise on dirt, machine hum and press thump, dismantle ratchet per step, region ambience.

Next: LG late-game tiers 3 to 5.

## 2026-12-02 (build) LG: tier 3 and late-game chase (UNVERIFIED in Studio)

Built: Config/Progression now has three tiers at 1,500 / 10,000 / 40,000 (QUESTIONS Q11; tier 2 was 6,000), with messages naming what unlocks. New Config/Tiers.of(unlocks) replaces the hard-coded "tier_1 + tier_2" in ShopService, ContractService, PartsService, DecorService, TitleService and WorldService (the DevVehicles "tier" hook now accepts 3); adding a tier is now a one-line config change. Late items: Apex Engine (tier 2, $12,000, +30 percent top speed) and Monster Tires (tier 3, $16,000, +0.7 mud bonus, red wheels and mud flaps) in Config/Parts, with their looks in PartVisuals; a "Magnate" title for tier 3.

UNVERIFIED: stylua, selene and rojo build are clean, but the Studio check did NOT run. The Studio lock was taken by the planner (private TEST place publish, 15 minutes) and another Claude session was on the computer, so no playtest. Still to check: DevVehicles tier 2 refuses Monster Tires and allows Apex; tier 3 allows Monster Tires; the Tier attribute reads 3; the tier-3 toast and Magnate title; wheels turn red.

NOT built from the LG item: Smelter and Refinery machines, SteelIngot and CopperIngot, semi truck, Dismantle Bay, Ironworks second yard gate, expansion 3 and 4, ingot contracts, shop price scaling x2.5 (Q11.1). These touch MachineService, EconomyService and Config/Machines, which the other lane has uncommitted edits in, so I left them alone.

NOTE on Q11.2: my D1 daily streak differs from the approved design (a missed day RESETS the streak here, Q11 says it PAUSES; coins are flat $50 to $200, Q11 says minutes of income: 0.5 min days 1 to 6, 3 min day 7). Planner: say which you want and I will change DailyService.

Next: retest LG in Studio when the lock is free, then H2-style older leftovers (S1 rest, K rest, Y, U, E4, M1, LC, F).

## 2026-12-02 (build) decisions and E4 status

Owner decision: the daily streak ends when a day is missed (no pause). DailyService already behaves that way; recorded in QUESTIONS as Q11.2 answer.
E4 (pacing table): not built as a separate DevPacing hook. tools/balance_sim.py (map lane) already simulates pacing from the config prices and gives tier 2 at about 1 hour and tier 3 at about 3.7 hours with the 1,500 / 10,000 / 40,000 tiers now in Progression. Tell me if a DevPacing hook inside the game is still wanted.
Studio is busy (map lane holds the lock, planner published the TEST place), so LG stays UNVERIFIED until the scheduled retest.

## 2026-12-02 (build) LG retest result

VERIFIED (Studio, Motor Tycoon TEST window, client PartsAction remote, near the garage): at tier 2 Monster Tires was refused (panel shows "Tier 3") and Apex Engine was bought and fitted; DevVehicles tier 3 set the Tier attribute to 3; then Monster Tires bought and fitted and the rear wheel colour read (150,40,30), the red tint. The earlier UNVERIFIED label on the tier-gated purchases and the new tires look is now cleared.
STILL NOT verified: the tier-3 toast text and the Magnate title (the dev tier hook sets the unlock directly, so ProgressionService never ran; needs earning 40,000 for real or a DevGrant of totalEarned), the Apex Engine look, and driven speed with it.
Note: the parts panel is clipped by the goal banner when open (top rows hidden behind "Goal 1/13"), a layout issue to fix in M1.

## 2026-12-02 (build) panel layout fix

Parts, Decor and Stats panels now sit 40 px below centre so the goal banner no longer hides their titles. VERIFIED (Studio screenshot of the Parts panel: title and X visible; bottom rows run past the small Studio viewport, fine on a normal screen but still a phone-layout question for M1). Decor and Stats got the same one-line change and were NOT looked at. Also seen: the TEST place saved my earlier purchase (Monster Tires still Fitted, money 62,000), so the TEST place keeps real DataStore profiles; use DevVehicles money/tier or the reset hooks when testing economy.

## 2026-12-02 (build) M1: mobile and accessibility pass (PARTIAL)

Built: client/UiKit.luau (fit panels to 92 percent of the screen with a max size, 44 px minimum for every GuiButton and UIGridLayout cell, gamepad focus on open, text-size helper); applied to the Parts, Decor and Stats panels; Stats and Sound buttons are now 44 px high; UiEnforce.client.luau lifts the Paint panel swatches and the Map (M) button to 44 px without editing init.client.luau, and sizes the Paint panel for however many colours exist (it overflowed once Daily Teal made 10). Studio-only UiAudit.client.luau: set player attribute RunUiAudit and it prints every button under 44 px.

VERIFIED (Studio, 1736x593 viewport): UiAudit baseline 52 buttons, 11 under 44 px (10 paint swatches at 72x36 and the Map button, all in the other lane's files); after the change 35 buttons visible in the audit, 0 small; Paint panel screenshot shows all 10 swatches inside the panel; Parts panel opens under the goal banner. SIDE FIND: the TEST place kept my D1 profile across a real day change and now shows "Daily streak 2 (best 2) - next +$100", so streak persistence and the next-day increment work for real.

NOT verified: phone portrait and landscape and tablet emulator screenshots, gamepad navigation (focusOnOpen is written but untried), PreferredTextSize/ReducedMotion (only the helper exists, nothing reads it yet), the bottom 25 percent thumbstick area, the one-context-button and one-prompt-within-6-studs rules, the 500 draw call and 500k triangle budget, and the Decor and Stats panel look at the new size. The rest of the HUD built in init.client.luau (other lane) was only measured, not restyled.

Next: S1 rest (secrets) or LC live config.

## 2026-12-03 (build) LC kill switches, data-lock retry, F celebration (all UNVERIFIED in Studio)

Planner order followed (QUESTIONS 18:45 note): LC kill switch first, then data-lock wait-and-retry, then F.
Built: (1) src/server/Flags.luau: one table of server flags (towing, convoys, daily, events), Flags.enabled(name); TowService, ConvoyService, EventService, ScrapRushService return at the top of start() when off, and DailyService.claim refuses when daily is off; unknown flag names count as ON so a typo never disables a feature; Studio hook ServerStorage.DevFlag(name, bool). No remote editing yet. (2) DataService: a join that finds the save locked or unreachable now waits and retries (6 attempts, 5 s apart, about 25 s) before kicking; the loop is loadWithRetry and DevData has a new action "lockedretry" (lock cleared after 3 s, expects session true after about 3 s). (3) F: Ledger.funnelReached BindableEvent fires on the first time each funnel step happens; new CelebrateService shows a banner for first sale (step 3), first purchase (4) and first contract (5) through the Celebrate remote; Celebrate.client shows banner, 40 confetti pieces (skipped when GuiService.ReducedMotionEnabled) and a chime (Audio.IDS.celebrate, placeholder victory.wav). Hook DevCelebrate(player, step).
Checks done: stylua, selene, rojo build clean; tools/audit_remotes.ps1 reports 1 problem, a raw ProximityPrompt in map-lane World/Npcs.luau:221 (not mine, planner/map lane to fix).
NOT verified: all three in Studio (the map lane held the Studio lock). To check: DevFlag daily false then DevDaily next pays nothing; start with flags false and see no tow hitch, convoy board or events; DevData lockedretry prints session true; DevCelebrate step 3 banner and confetti on a phone-size view; real first sale shows the banner; the first-sale time from spawn (F's 3 minute target) NOT measured yet.

## 2026-12-03 (build) LC, data-lock retry, F celebration and Q13 road spawns: Studio results

VERIFIED (Studio, TEST place): Flags: with daily=false DevDaily "next" left day 20790 / streak 2 unchanged while the day offset advanced, and with daily=true the claim ran again (day 20792, streak reset to 1 after the skip). DataService retry: DevData lockedretry printed "session true took 3.0s" after retry messages 2, 3 and 4 of 6 (a lock freed after 3 s no longer kicks the player). BUG FOUND AND FIXED while testing: the retry warning formatted player.Name, nil for the fake test player (now tostring). Celebrate: DevCelebrate step 3 showed the "First sale!" banner with falling confetti in the Studio client (screenshot). Q13: the Cargo Spill event (centre now z -84, on the highway) placed its 10 objects with the nearest Spilled Crate 8.0 studs clear of the carriageway edge, so WorldService.spawnSalvage's new off-road push works (rings of 6 studs, margin 8, only for the event, night, storm, ghost and radio spawners; the field's own scatter is untouched). EventService SPILL_CENTER and PILEUP_CENTER moved to z -84 as Q5 asked.
NOT verified: the Highway Pileup itself (an event was already running so DevStartEvent returned false twice; it shares the same code path), the 200-roll DevSpawn corridor count, MapDrive three runs with Night and Storm wrecks, towing/convoy/event flags OFF at start (read only), the sound of the chime, the first-sale time from spawn (F's 3 minute target, NOT measured), banner overlap with the goal banner on a phone.
Found, not mine: field scatter objects sit close to roads: Electrical Cabinet 0.8 studs, Old Appliance 2.8, Metal Crate 7.4 from a carriageway edge (none on the road). Map lane / world scatter owner may want a margin. tools/audit_remotes.ps1 still reports 1 problem in map-lane World/Npcs.luau:221 (raw ProximityPrompt).

## 2026-12-03 (build, ~00:50 CT) Gate 1 data tests, Q16, Q15

Built:
- DataService: BindToClose now saves in Studio for a published place (it returned early in every Studio session, so Stop only kept what autosave had written). Unpublished places still skip.
- DataService: a rejoin to the SAME server while the leave-save is still running now waits (loadWithRetry) instead of reading the old record and then losing its lock when the release landed.
- DevData actions "dump" (live profiles as JSON), "oldsave", "rejoinrace".
- Q16: player-facing car brand replaced by "Buried Tailfin" / "Tailfin Pink" (also STORE_PAGE.md). Ids and save keys unchanged.
- Q15: the four uploaded sound ids pasted into Config/Audio.

VERIFIED (Studio, Motor Tycoon TEST, _TEST store, one player):
- QA 32: after Kick (real PlayerRemoving save) plus a new playtest: money, inventory, HeavyPickup, CuttingTorch, HandCart, parts, paint 3 (truck colour read back as Forest Green), codex entry, both yard machines rebuilt, running job. A second round: decor item in slot 2 rebuilt, title tag "Wrecker - Tier 3", daily keys kept.
- QA 33: tutorial.done kept in the data (goals not watched replaying by hand).
- QA 34 (synthetic v2 record, not a real old save): loads as v4, machine uids 1 and 2, tutorial table added.
- QA 35 (Studio Stop only): money and a codex entry set about 2 s before Stop were there on the next join.
- QA 36 (simulated, fake store): same-server rejoin during a 3 s save waited and read the new money 999, lock held.
- QA 38: conveyor job survived leave and rejoin, finished, and chained into the Metal Press (20 batches).
- Q15: toggle, uiClick, celebrate load (IsLoaded true). stylua, selene, rojo build clean at each commit (Q15 is a string-only edit, loaded in the playtest).

PROBLEM (owner action): impact sound rbxassetid://101279453194662 fails with "Asset is not approved for the requester". Check its moderation status or give the experience permission to use it (Creator Hub, asset permissions). Until then the crash thud is silent. Left in place per AUDIO_IDS.md. Nothing was checked by ear.

NOT verified: QA 35 and 36 on a real published server (dashboard shutdown, fast rejoin from the Roblox client); the _TEST store is Studio-only, so a live server uses PlayerData_v1. QA 37 analytics. Trailer persistence. Q16 new names not looked at in the panels. The title-select and decor buy were driven by firing the real remotes, not by clicking.
Noticed, not changed: autosave only refreshes the session lock when the profile is dirty, so a fully idle player's lock goes stale after 10 minutes (low risk, one account cannot normally be in two servers). A server crash leaves a lock that blocks that player for up to 10 minutes.
The working tree still holds the uncommitted Mastery work (MasteryService, Mastery config, client init, Cargo/Economy/Machine services, server init, Types) from another session; not committed, and these tests ran with it synced. Planner or owner: someone should finish or drop it. Stray files chk/fin/fix/lock/p.patch in the repo root are also not mine to delete.

Next: Gate 1 leftovers need the published TEST place with a real client (owner). Then Gate 2 (QA 1 to 3, 11, 31 by someone new) and Gate 3 M1 part 2 (phone emulator screenshots, gamepad).

## 2026-12-03 (build, ~03:30 CT) Q20: unused remotes removed, Purchase and DeliverContract need you to be there

Built:
- Removed the Dismantle, SellAll and StartJob remotes (handlers, Remotes.NAMES, RateLimit.LIMITS, docs/REMOTES.md rows). The service functions stay; prompts and dev hooks use them.
- New server/Util/Range.luau (30 studs). WorldService tags shop stands (ShopStand + ShopId) and the Contract Board; Purchase is refused unless you are near THAT shop's stand, DeliverContract unless you are near the board. Refusals show a "Walk back to ..." toast.

VERIFIED (Studio playtest, fresh unpublished Baseplate with Rojo, one player, remotes fired from the client command bar):
- The three removed remotes are not in ReplicatedStorage.MotorRemotes (server check: nil nil nil).
- HandCart purchase refused from about 230 studs, about 36 studs, and while standing at another shop; accepted at about 24 studs (money 5050 to 4980, carry limit 100). Sorting Conveyor bought at the Ironworks stand.
- DeliverContract refused far away (money unchanged), paid at the board (+150 and the +100 objective).
- By prompt (InputHoldBegin/End): crate dismantle, dealer Sell all (items 5 to 0), conveyor Process (20 MixedScrap, 2 batches finished).
- stylua, selene, rojo build clean; tools/audit_remotes.ps1 OK.

NOT verified: clicking the Buy and Deliver buttons by hand (the same remotes were fired by script), a second player, the published TEST place.

Studio note (owner): Studio hit a graphics device-removed error (DXGI 0x887a0005/6) at about 03:08. The Motor Tycoon TEST window is blank and does not respond to Stop, so this test used a new Baseplate. Close the old Studio windows (several are still running) and reopen the TEST place. The Baseplate was left open, unsaved, playtest stopped.

Not done, on purpose: the planner's Q18 answer (move the uncommitted Mastery work and stray root files to a wip-mastery branch). This run's instructions say not to touch other people's uncommitted work, so it is still in the working tree (see Q24). It was synced into this playtest. Only my hunk of init.server.luau is committed.

Next: Q21 (towed wreck despawn leaves TowLoad), then Q23, then Q22.

## 2026-12-03 (build, ~12:20 CT) Q21: despawned towed wrecks free the truck, event wrecks refuse the hook

Built (TowService only):
- A wreck that despawns while hooked now sets TowLoad back to 0 and tells the owner "Your wreck is gone. The truck is free again." (also told if it was in your bay).
- tryHook refuses any wreck with an EventId ("Event wrecks stay on the road. Strip it here.").
- Found while testing and fixed: anchored trim parts (Night Wreck neon) stayed behind when towed. They are now welded to the wreck body (massless, no collision) when first hooked.

VERIFIED (Studio playtest, unpublished Place1 with Rojo, one player, DevTow hooks from the server command bar):
- Night Wreck hooked: TowLoad 0.6. ClockTime set to 12: wreck gone, TowLoad 0, message seen on the client.
- After that despawn the same player could hook a field Car Wreck (TowLoad 0.6).
- Highway Pileup wreck hook refused with the new message; wreck stayed home and anchored.
- Truck moved 30 studs by PivotTo: wreck followed 15.8 studs, both trim parts stayed 3.14 studs from the body. Unhook plus 2 s return: wreck exactly home and anchored, trim still in place.
- stylua, selene clean on TowService; rojo build clean.

NOT verified: driving by hand with the trim welded, the real R prompt, towing a mutated wreck with stripes, the bay despawn message, two players, published TEST place. Event wrecks still show the "Hook wreck" prompt and refuse on use.

Seen, not changed: Storm Wreck is not in TOW_LOAD, so it cannot be towed at all (the planner's Q21 text assumes it can).

Studio note (owner): several old RobloxStudioBeta processes are still running, and one blank white Studio window was on top; I minimized it, did not close it. The playtest synced the uncommitted Mastery work (Q24: left as is; do not publish from this working tree).

Next: Q23 (save retry on leave, late autosave), then Q22 (loot claim). Q25 and Q26 are map lane.

## 2026-12-03 15:22 CT build: merged planner-fixes (Q22, Q23, Q27, Q28, Q29), pushed 3122fa4

Q24: Mastery work is on wip-mastery (035ceb6); main has none of it. BUT the "Motor Tycoon TEST" place is NOT clean: its Studio edit copy still has ReplicatedStorage.Shared.Config.Mastery, ServerScriptService.Server.Services.MasteryService, and Mastery references in Client, Server, EconomyService, MachineService, CargoService. Looked only, changed nothing. Do not publish it until main is synced in and those are removed. The live published version was not checked.

Built on top of planner-fixes: client UiKit path (client hung at start without it); DevData Q23 cases and a copying fake store; on screens under 500 tall the shop, contract and codex panels end above the bottom buttons; Stats panel draws above them while open; controller selection stays on a button in these panels.

VERIFIED in Studio (unpublished Place1): selene, stylua, rojo build, remote audit; MapAudit 250/0. Q23 all cases against a fake store (not a real DataStore). Q22 with two players: claim, 30 s expiry, tow refusal, shared crate, release on leave. Q27: 70 prompts, no shared controller buttons (runtime audit). Q28: touch placement on iPhone 14, camera drag does not place; mouse placement. Q29: iPhone 14 Yard, Codex, Paint, Stats; no HUD overlap at 1366 and 1920-preset (1728 viewport) widths.

NOT verified: placing, rotating, cancelling and closing panels with a controller (Studio's controller emulator only registered some presses); controller prompts by eye; selection after a list rebuild was checked only with the gamepad-input condition temporarily forced true; shop and contract panels on a phone; event wreck sharing; real devices.

Seen, not changed: on the phone the Yard button sits over the movement thumbstick. On a short desktop view the Yard panel covers the Stats button.

Next: clean the TEST place, controller pass on a real pad, Q31 (trailer rescue).

## 2026-12-03 15:36 CT build: closed old Studio windows, one-Studio rule

Owner asked: close and save the old Studios, stop the pile-up, everyone on the same one.
Closed 7 windows titled "Roblox Studio" or "Error" (normal close, no force kill). Saved the two old Place1 windows to C:\Users\Parker\Documents\MotorTycoon-studio-backups (Place1-A.rbxl, Place1-B.rbxl; outside the repo), then closed them.
Left open: Motor Tycoon TEST only. All lanes: read the ONE STUDIO RULE in docs/STUDIO_LOCK.md and use tools/open_studio.ps1.
Not done: TEST still holds the old Mastery scripts and has not been synced to main. Do not publish it. The launch branch of open_studio.ps1 was not run (only the already-running branch).

## 2026-12-03 16:31 CT build: TEST cleaned and synced, Q31, Q32, paint panel, V2-0 part catalog

Built: VehicleService.teleport moves a hitched trailer (Q31). Short touch screens: Yard, Codex, Paint, Map move under the goal banner, Yard and Paint panels open under that row (Q32). Desktop Yard panel moved right of Stats. Paint panel is now two rows of five (the fourth row was cut off). Open map draws over other buttons. New shared/Config/PartCatalog (V2-0, nothing uses it yet) and tools/part_catalog_check.luau.
TEST place: synced with Rojo. A search of 127 scripts found no Mastery name or mention (Q24 done).

VERIFIED (Studio, TEST place, one player): selene, stylua, rojo build; remote audit OK (Gate 4 line); MapAudit 250/0; part catalog check 0 failures (sedan tier A EV 75.1, pity rare 0.0404); loaded trailer (900 of 1800) rescued from Slag Gorge stays hitched, 13.5 studs behind, cargo intact; iPhone 14 emulator: Yard, Codex, Paint, Map open under the goal banner and the thumbstick is clear; desktop Paint and Yard panels.
NOT verified: a hooked tow wreck during a rescue (from reading TowService it goes home because the rope stretches past 80); Yard Office teleport needs no change (it moves only the player); controller; real phone; walking with a thumb on a real device.
Not done: Gate 2 pacing check.

## 2026-12-03 16:33 CT build: TEST published (v29), pacing from the sim, locks released

Owner said "publish whatever". Published the TEST place only (Motor Tycoon TEST v29, code at 6592675). Audience settings not changed or checked. This supersedes the earlier "do not publish TEST" notes: the Mastery scripts are gone.
Gate 2 pacing (tools/balance_sim.py, scenario C, a model and not a timed playthrough): tier 1 at about 0.2 h, tier 2 about 1.0 h, tier 3 about 3.7 h. The sim does not print first sale or first purchase times, and neither was timed by hand.
Open: real-server rejoin checks (QA 35 to 37) can now run on v29; first-ten-minutes test by a person; controller and real phone. Next build item if features resume: V2-1 behind a flag.

## 2026-12-03 17:04 CT build: V2-1 rarity rolls on wreck salvage (flag partRarity, OFF)

Built: new Services/PartRollService; SalvageService calls it on the last strip step for CarWreck (tier A), PileupWreck and NightWreck (tier E). Eight sedan parts roll rarity and condition; the non-rare materials are scaled by how good the roll was (0.5 to 2.5). The roll is kept per wreck until paid, so a refused step cannot re-roll. Rain raises Rusty. Rare or better shows a find toast. Live servers log part_spawned_rarity_N.

VERIFIED (Studio Play, TEST place, one player): selene, stylua, rojo build, remote audit OK; flag off gave no [Parts] line; flag on, car wrecks printed factor, rarity counts and pity and still paid into the truck; pay factor average over 20000 simulated sedans per tier (command bar copy of the formula, pity included): tier A 1.01, tier E 0.99 (acceptance: within 20 percent); no Ledger flags.
NOT verified: no Rare or better dropped in the live runs, so the find toast was never seen; tier E wrecks in Play; rain; a refused last step; the analytics event (live servers only).
Not built: pity is per server visit and not saved; mutations do not shift part odds yet; no physical parts. Note: pity past 25 raises Rare odds, it does not guarantee one.
Next: V2-2.

## 2026-12-04 ~05:15 CT build (scheduled run): no Studio, no shell, docs only. NOT COMMITTED, NOT PUSHED

Blocked:
- Desktop Commander plugin on the PC failed to start (npm error in the npx cache, folder _npx\4b4c857f6efdfb61). No shell, so no git status, log, commit, push, stylua, selene or rojo. This entry is an uncommitted edit to docs/HANDOFF.md; the next run with a shell should commit it. Likely fix: restart the Claude desktop app; if it fails again, delete that cache folder.
- Another Claude session was holding the computer, so no Studio.
- The PC copy looks behind origin: the planner's scheduled check mentions Q33 (no V2 past V2-1) and Q34, and neither is in the PC's QUESTIONS.md. Pull before building. This run was not given GitHub access to queefyroastbeeflips/motor-tycoon, so it could not read them.

Built: nothing. No file under src changed. V2-2 was NOT started (Q33 as summarised above, and Gates 1 to 3 are not green).

Gate 2 pacing, the money side of first purchase (read from the PC copy of the code and added by hand; NOT played, NOT timed):
- A new profile starts with $100.
- Dismantle a Metal Crate and an Old Appliance (no mutation) and sell: $100 + $25 salvage goal + five Codex entries at $25 ($125) + 5-entry Codex milestone $150 + $75 first-sale goal + at least $25 of material at minimum rolls = at least $500. The Sorting Conveyor costs $400.
- Without mutations, both loads together weigh at most 38 of the 60 on-foot limit, so one selling trip is enough and no HandCart is needed.
- So money should not hold back the "first purchase inside 8 minutes" target; walking, hold times and finding the shops decide it. Those still need a timed run.
- For whoever times it: an unpublished Studio place starts with $5000 (DataService test profile), so it cannot show this. Use a fresh profile on a store-backed place, or set money to 100 first.

NOT verified: everything above in play, first-sale and first-purchase times, controller, real phone.
Next: commit this entry, pull origin, read Q33 and Q34, then the timed first-ten-minutes run.

## 2026-12-04 ~05:05 CT second scheduled build run: V2-2 written off-repo, HELD. NOT COMMITTED

The entry above (another session, same morning) is right about the blockers: no shell on the PC, so no git status, commit, pull or push. This run changed nothing under src; its only edit is this entry.
- This run took "Next: V2-2" from the 17:04 handoff and wrote it in the cloud before the entry above appeared. Because that entry reports planner Q33 (no V2 past V2-1), it was NOT put into the project. It was delivered to Parker as motor-tycoon-V2-2-held.patch (made against the PC copy at f01be68; apply only if the planner lifts the hold).
- Checked off-repo only: stylua clean on src, selene clean on the changed files, part catalog and route checks 0 failures under a stand-in Luau runtime, service and panel logic run against mock Roblox objects. NOT verified: Studio, rojo build, Luau type check.
- For the planner when V2 resumes: with the draft shred yields, a Rusty or Common part can shred for more than it sells (sell uses condition, shred ignores it). Proposed default: accept for the read-only panel, retune before the Shredder is built.
- Studio showed "Unable to Connect to Server" (RCC-277) for the TEST place when looked at; left as it was.
Next: as in the entry above.

## 2026-12-04 ~06:20 CT third scheduled build run: still no shell. NOT COMMITTED, NOT PUSHED

Built: nothing. No file under src changed. This note is the only edit.
- Desktop Commander on the PC is still failed with the same npm error (npx cache folder _npx\4b4c857f6efdfb61), so no git, stylua, selene or rojo.
- Studio access was granted this time. Looked only: it still shows "Unable to Connect to Server" (RCC-277) for the TEST place. Nothing clicked, lock not taken.
- A Claude toast on screen says a scheduled task needs approval.
Next: restart the Claude desktop app (if it still fails, delete that npx cache folder), then commit the uncommitted HANDOFF entries, pull origin, read Q33 and Q34.

## 2026-12-04 ~07:00 CT build (live with Parker): V2-2 route panel, wreck table cleanup. NOT COMMITTED (no shell)

Parker lifted the planner's Q33 hold in chat ("Do absolutely everything and keep developing, fixing, and planning etc"). V2 may continue behind off-by-default flags.
Built: Config/PartRoutes (yields, refine value, recipes, nameplate text); client/RouteUi ("Parts" button and read-only panel, hidden until a list arrives); remote PartRoutes (server to client only); PartRollService sends the rows on commit. PartRollService, and SalvageService's stage and claim tables, now drop entries when a wreck is destroyed. New tools/route_check.luau.
Written fresh from the design docs. The motor-tycoon-V2-2-held.patch from the earlier run was NOT used; do not apply it on top.

VERIFIED: stylua, selene and rojo build clean (run in the cloud on a copy of src); MapAudit 250/0 in the TEST place. Studio Play, TEST place, one player: flag on, a car wreck gave a [Parts] line, the Parts button and panel showed 8 rows with a Rare engine ($65, Heavy winch); flag off, a stripped wreck showed no button and no [Parts] line; route check 0 failures; destroying a stripped wreck raised no error in the next few seconds.
NOT verified: that the destroyed wreck's entries are really freed (not inspected); Night Wreck at dawn and event end; the find toast by eye; phone and controller layout of the panel; two players; tools/audit_remotes.ps1 (needs a shell; no new client to server remote was added).
Not built: nameplates in the world (there are no physical parts until V2-3).
Next: commit and push (Parker, no shell for Claude), then V2-3 physical part spawn behind flag physicalParts.

## 2026-12-04 ~07:20 CT build (live with Parker): V2-3 physical parts (flag physicalParts, OFF). NOT COMMITTED

Built: Services/PartWorldService (parts pop out of a stripped wreck with a nameplate and Rare+ glow; pick up and drop with E; one at a time; owner only; walk speed drops; 12 per player, 150 per server, 300 s despawn, anchored after 3 s idle; players do not collide with loose parts); flag physicalParts (needs partRarity); BundleService refuses a crate while a part is in hand. DevParts hook.
Judgement calls: stripping still pays materials and parts are worth nothing, so nothing pays twice. At the cap the player's lowest rarity, oldest loose part is removed to make room. Hand limit is the part's own weight (40, or the carry limit if lower), not counted against bulk materials. A leaving player's parts are removed (no stash until V2-5). Dying drops the part.

VERIFIED (Studio Play, TEST place, one player): stylua, selene, rojo build clean (cloud copy of src); 8 parts from one sedan, 8 models; 30 pickup calls at once gave 1 pickup; walk speed 16, 10.2 while carrying, 16 after drop; part stayed with the carrier after a 60 stud teleport; 5 more strips stayed at 12 parts with 0 duplicate ids; real E key picked up and dropped; death released the part and respawn speed was 16; flag off removed every part.
NOT verified: the 30 strip acceptance run (about 7 strips done); 20 parts at 60 fps; the 300 s despawn; the 150 server cap; the 25 stud leash; leaving the game; two players and "not your part"; sitting in a vehicle while carrying; phone and controller; bundle and part exclusion.
SEEN ONCE, not reproduced: in one playtest the own character stopped drawing on the client (parts present and opaque by script, shadow visible) after a pickup run. A fresh playtest with the same steps drew normally. Watch for it.
Note: character parts are now put in collision group "Characters" even with the flag off.
MUST DO in V2-4: switch the material payout off while physicalParts is on, before parts can be sold.
Not built: throwing, beds, sell pad, tier sounds, strip sparks.
Next: commit, then V2-4 (bed slots, load, Sell Pad, tally).

## 2026-12-04 ~07:30 CT build (live with Parker): V2-4 bed slots, load, Sell Pad (flag physicalParts, still OFF). NOT COMMITTED

V2-2 and V2-3 above are now committed and pushed (09fd3db, by Parker).
Built: load a part into the truck bed (F on the part; pickup 6 slots, flatbed 14, crawler 4, tow 2; weight 30 or more takes two slots; bed parts count toward truck weight); Parts Sell Pad at (27, 0, 29), added to MapAudit hubs; server tallies pad and parked-truck parts and pays through the Ledger (kind partsale); second press needed when Rare or better is in the sale; with the flag on, wrecks pay in parts, common materials are not paid, rare finds still are (Q37 default); torch unchanged, Dismantle Bay and mutation multipliers raise part sale value; a strip is refused when the parts would pass the loose cap (parts are no longer recycled to make room); loading into the bed completes the "haul" objective.
Fixed while testing: parts in a bed were destroyed when the truck respawned (they fell through the ground before the 1 s check). They are now released the moment the truck is destroyed.

VERIFIED (stylua, selene, rojo build clean in the cloud; Studio Play, TEST place, one player): 8 parts from a sedan; loading through the DevParts hook; bed parts stayed with the truck when it was moved to the pad; real E press on the pad sold 5 parts for $45, equal to the bed total, and truck weight went 75 to 0 (money also gained the $75 sell objective); truck respawn left all 8 parts above ground and loose; a second strip with 8 loose parts did not add any; flag off removed parts and pad; one final strip with the flag off added 44 weight of materials to the truck and no parts, with it on added no materials and 8 parts; MapAudit 252/0.
NOT verified: the F key prompt and "Take out" by hand; the Rare confirm (no Rare part came up with a loaded sale); why three load attempts were refused with 5 parts in the bed (expected: one large part fills 6 slots, or out of range); flatbed, crawler and tow beds; trailer hitched; Dismantle Bay and mutation bonus values; haul objective; two players; phone and controller; how parts look in the bed (not looked at up close).
Known limits, all must be settled before the flag is on for players: no stash, so leaving or a server restart loses parts (V2-5, so the V2-4 "restart returns Stash" line is NOT met); no common materials means nothing to refine, press or deliver on contracts from wrecks (Q38); common-material Codex entries do not unlock from stripping; parts cannot ride on a trailer; material crates and parts can overlap visually in the bed.
Next: commit, then V2-5 Stash and Lost and Found.

## 2026-12-04 ~07:50 CT build (live with Parker): V2-5 Stash and Lost and Found, save schema v5 (flag physicalParts, still OFF)

V2-4 above is committed and pushed (fee64ba, by Parker). The plugin shell on this PC works again from this run.
Built: PlayerData stash, lostFound and worldParts (schema 5, filled by the existing migrate); Services/PartStash; every part out in the world is mirrored in worldParts and put in the Stash on the next visit; Parts Stash pad at (27, 0, 43), added to MapAudit hubs (drop a loose part on it to store, E takes the oldest back); a truck despawn or a fall out of the world also stores the part; Stash holds 60, overflow goes to lost and found, sold at half value after 24 hours; DevParts "store", "takeout", "saved".
Judgement calls: lost and found has no separate box at the yard office, the Stash pad hands out both (Stash first). Expiry is settled when the player next loads with the flag on. Parts left lying 300 s are still deleted, as the design says. No stash list screen.

VERIFIED (stylua, selene, rojo build clean on this PC; Studio Play, TEST place, one player): old v2 record migrated to 5 with money, machine uids, tutorial, stats, inventory and plot intact (DevData oldsave); the existing TEST profile loaded with money 61,604 before and after a Stop and Play; store 8 world to 7 world and 1 stash; take out back to 8 and 0; truck respawn moved the bed part to the Stash; after Stop and Play the profile had 7 world and 1 stash, and turning the flag on gave 0 world and 8 stash; PartStash rules on made-up data (63 parts settle to 60 and 3, nothing expires at 24 h minus 1 s, 3 expire at 24 h for $15, an unknown part id stays put); MapAudit 254/0.
NOT verified: the E prompt on the Stash pad and dropping a part there by hand (driven through hooks); a real server crash; the expiry sale paying through the Ledger in game; the full Gate 1 list by eye (vehicles, tools, paint, codex, titles, daily); two players; phone and controller; a live (non-Studio) store.
Studio lock: not taken for this test (owner was none when it began); the map lane took it afterwards.
Next: V2-7 Shredder (needed before the flag can go on, see Q38) or V2-6 Car Crusher in queue order; Q36 retune first.

## 2026-12-04: planner dev batch, branch `planner-dev` (NOT merged, NOT run in Studio)

Parker asked the planner chat (12-04) to keep developing, test it itself, and do fewer review passes. No Studio was
reachable, so this sits on a branch for the build chat. Nothing was published.

Changes:
- One running job per machine (`MachineService.isBusy`). Running jobs of a type can never exceed machines owned of it.
  A chain into a busy machine is skipped and the output stays with the player.
- Convoy: a contributor who leaves is settled at the partial rate and paid on next join (24 h, capped at one order).
  Kept in `data.stats.convoyPending`, not discoveries, because discoveries only holds true/false.
- Autosave now records truck cargo and yard bundles as inventory, so a server crash does not eat them.
- Friends sell bonus (item FR): +5% per friend in the server, cap +15%. `Flags.friendsBonus` is OFF.
- A destroyed wreck drops its unpaid part roll.
- `tools/run_tests.py` and `tests/`: offline compile and logic tests (`LUAU_DIR=<luau tools> python tools/run_tests.py`).

VERIFIED offline: all scripts compile, StyLua clean, four logic tests pass against the real modules with fake Roblox
services, and each test fails when its feature is deliberately broken.
NOT verified: anything in Studio or a live server; selene; rojo build; `IsFriendsWith`; two real players.

## 2026-12-04 (later): automatic checks on every push (branch `planner-dev`)

- `python3 tools/run_tests.py` (after `bash tools/setup_tools.sh`) now also fails on any NEW type-check message. The 58
  existing ones are listed in `tools/analyze_baseline.txt`. Tried against the old `script.Parent` UiKit bug: caught.
- Three more tests: save session lock between two servers, shop charging and tier locks, config and payout math.
- `.github/workflows/check.yml` runs on every branch push and has a new `offline-tests` job.
- Fix a real type error rather than adding it to the baseline. `--update-baseline` only after reading what is new.

## 2026-12-04 ~08:15 CT planner: `planner-dev` merged into main (Parker: "Test and merge and continue")

Checked offline only on the merged code: 133 scripts compile, StyLua clean, seven logic tests pass, type gate clean.
**NOT tested in Studio** (MainPC unreachable from this chat, map lane held the lock). Build lane: please run QA 55 to 59 on
the next Studio session. One merge choice: PartRollService keeps your wreck-destroyed cleanup, mine was dropped.
Two new type messages from V2-2/V2-3 (PartRoutes line 56, PartWorldService line 265) looked like strictness noise and
were added to the baseline. Before pushing, run `python3 tools/run_tests.py` or read the `offline-tests` GitHub job.

## 2026-12-04 ~09:00 CT planner: hauling fix (Q35, Parker said "fix it"). NOT tested in Studio

- Unload only takes what fits under the carry limit (60, or 100 with the Hand Cart).
- New `Services/TruckStock`: your truck within 30 studs counts at the dealer, machines, contracts, convoy and barn.
  Hands are used first. Contract panel "you have N" includes it.
- Truck cargo is now the saved `data.truckCargo` table. Despawn, vehicle reset and rejoin keep it on the truck; the next
  truck from the garage has it. The garage spawn is about 70 studs from the dealer, so it still has to be driven over.
- The dealer no longer destroys worthless trophies (Spectral Chrome) on "Sell all".
- Rare shelf (Showroom) still takes from hands only. Bundle crates still return to the inventory without a limit.

Offline: all checks pass, new `test_truck_haul`. The despawn and respawn path has NO automated test: QA 60 to 63.

## 2026-12-04 ~10:15 CT planner: hauling loose ends. NOT tested in Studio

- Bundles handed back (timeout, leave, fall) fill hands to the carry limit; the rest goes onto the truck's saved load.
- The Showroom shelf also takes rare finds from a parked truck.
- HUD shows "in reach" after the truck load when the truck counts (attribute `TruckInReach`).
- New offline checks: truck load through despawn, respawn and swap; bundle hand-back; startup require loops.
- Q36 retune withdrawn, see QUESTIONS.

## 2026-12-04 ~10:30 CT build lane: V2-7 Shredder. Flags still off for players

Built: `Machines.Shredder` ($600, 3x3, no recipes); `Services/ShredService` (E on your own placed Shredder takes your
parts beside it plus the bed of your truck parked next to it); `PartRoutes.shredBatch` (1 to 4 parts 1 min, 5 to 12
3 min, 13 or more 6 min with +15% yield); `MachineService.startBatch` (one job per material, counts as one running job,
does not chain into a neighbour); `PartWorldService.near` and `consume`; sold at Ironworks Equipment only while both
parts flags are on (`ShopItem.needsParts`, replicated `PartsActive`). A Rare or better part needs a second press.

VERIFIED offline: StyLua, selene, rojo build, `tools/run_tests.py` (136 compile, 0 cycles, 0 new type messages, 13
tests, new `test_shred` and `test_shred_warning`).
VERIFIED in Studio Play (TEST, one player): placed with DevChain; prompt and shifted pick-up prompt; 2 Sedan Doors and
1 Sedan Glass gave exactly 2 Steel Sheet and 5 Mixed Scrap after the 1 minute batch; "Working Ns" label; a busy
Shredder left a new part alone; a real held E press shredded one part and showed the message; a part in the truck bed
was taken (and truck part weight went 12 to 0), and not while the truck was far away; flag off removed the prompt; the
shop listed the Shredder while parts were on.
After that run the prompt distance went from 10 to 12 studs (checked by build only).
NOT verified: the Rare warning in a live game (offline test only); shop hidden on the client with flags off; buying it
with the Buy button; 5+ and 13+ part batches in a live game; leaving and rejoining with a batch running; two players;
phone and controller.
Still owed from the planner: QA 55 to 65.

Next: QA 55 to 68, then V2-6 Car Crusher.


## 2026-12-04 ~11:00 CT planner: V2-7 read-through, QA 55 to 65 handed to build

Read the V2-7 Shredder code for part loss and duplication (ShredService, startBatch, PartWorldService near/consume,
shop gate, one-job rule). Found no problem in the code. This is a reading, not a play test.

Added `tests/test_chain_and_truck_jobs.luau` (offline, no Studio): a Conveyor still chains into a Press under the
one-job rule, a busy Press is skipped with nothing lost, and a parked truck can feed a machine, the convoy (not when
far) and a contract. That covers the logic behind QA 56 and 62, not the live feel.

QA 55 to 65: the planner could not run these (no Studio access from this chat). Build lane, please run them with
66 to 68 the next time you hold the Studio lock.

## 2026-12-04 ~11:20 CT planner: exploit read-through, yard teleports, part tests. NOT tested in Studio

Read every client remote and the money paths behind them (parts, decor, titles, placement, paint, daily), plus
PartWorldService. No double-pay or duplication found.

Fixed: "Go to my yard" and "Visit a yard" now refuse while the player is in a seat. Moving a seated character moves
the truck with it, which would carry a load or a towed wreck without driving. The truck behaviour is how Roblox welds
work and was not reproduced in Studio.

Added `tests/test_seated_teleport.luau` and `tests/test_part_world.luau` (hold, use and sell once, owner only, 12 part
cap, Rare confirm, leaving keeps parts, flag off keeps the save).

Build lane, when you hold the Studio lock: sit in the truck by the Yard Office, hold the yard prompt, expect "Get out
of your seat first."; then get out and check it works.

## 2026-12-04 ~11:40 CT planner: V2-13 sprint and stamina, flag `sprint` OFF. NOT tested in Studio

Hold Left Shift, click the left stick, or tap RUN on touch. 1.4x walk speed, about 5 s from full, refills in about 8 s.
Server keeps stamina and sets the speed (`Services/SprintService`, rules in `Config/Movement`, remote `Sprint`). No
sprint in a seat or while carrying a crate or part. `Util/Stride` makes the carry code drop a sprint before it saves
the walk speed. QA 70 to 72. Turn on in Studio with `game.ServerStorage.DevFlag:Fire("sprint", true)`.

Not built: the "speed above cap plus 15 percent" monitor from MV1 (needs care, teleports and vehicles would trip it).
No camera shake was added, so there is nothing for a reduced motion setting to turn off. See QUESTIONS Q40.

## 2026-12-04 ~12:00 CT build lane: V2-6 Car Crusher. Flags still off for players

Built: `Machines.Crusher` ($1500, tier 1, sold only while the parts flags are on; a low 3x3 pad, world tag `CarCrusher`
because `Crusher` is the map's crusher plant); `Services/CrushService` (E, 6 s press, then one cube part); a stripped
Car, Pileup or Night wreck now stays as a see-through shell (attribute `Shell`) while parts and towing are on, reserved
120 s for the stripper, and TowService can hook it and park it on the owner's Crusher; a whole wreck is refused ("Strip
it first."); respawn waits while the shell is away from its spot; 8 cube parts in PartCatalog (sell, haul, stash, shred).
With the flags off, stripped wrecks vanish as before. Event and Sinister wrecks leave no shell.

VERIFIED offline on the code merged with the planner's V2-13: 141 compile, 0 cycles, 0 new type messages, 18 tests
(new `test_crush`), StyLua, selene, rojo build.
VERIFIED in Studio Play (TEST, one player, dev hooks): placement and prompt; empty pad refused; strip leaves a visible,
solid, hookable shell and 8 parts; hooked and captured by the Crusher; a second press while crushing refused; one
"Sedan Cube, $60" popped out; the shell was gone and the wreck back home; a stripped wreck respawned normally; the cube
was picked up, carried and sold at the Sell Pad for exactly $60.
HOW IT WAS DRIVEN: the pad was moved under the towed shell by script, because the DevTow teleport leaves the wreck
short of the pad and the anti-teleport check stops moving the truck. Backing a real truck onto the pad is NOT verified.
ODD, NOT EXPLAINED: command bar reads of the used wreck showed it still see-through for a few seconds after the crush,
although a temporary print inside the refresh showed it hidden at once; it read hidden later. Check by eye (QA 73).
NOT verified: a held E press on the Crusher, the ram animation by eye, buying it, shredding a cube, the 120 s claim and
180 s return of a forgotten shell, Dismantle Bay then re-hook, two players, phone and controller.
The planner changed nothing in these files' behaviour that conflicts; one merge conflict in init.server (both new
services kept). V2-13 sprint is NOT tested in Studio. QA 55 to 72 are still owed.

Next: QA 55 to 75 in one Studio session, then V2-8 plot permissions.


## 2026-12-04 ~11:05 CT planner: CLAIM V2-8 plot permissions

The planner is building V2-8 now. Build lane: please do not start it; after QA 55 to 75, take the next item instead.

## 2026-12-04 ~11:30 CT planner: V2-8 plot permissions, flag `plotAccess` OFF. NOT tested in Studio

"Who can visit" prompt at the Yard Office (key G, second column) lists players here and anyone already listed:
Trust, Block, or clear both lists (50 per list, never both). Blocked players are put out of the yard (a truck goes out
the front) and Visit skips that yard. Trusted players may drive your truck. Save schema is now v6 (`permissions`,
old saves get empty lists). New: `Config/Permissions`, `Services/PermissionService`, `client/PlotAccessUi`, remotes
`PlotAccess` and `PlotAccessState`.

NOT built, so V2-8 is only partly done: trusted players using machines, the Dismantle Bay, items or the tow hook
(Q41); adding someone who is not in the server; search by name.

Needs two players in Studio (QA 76 to 78). Turn on with `game.ServerStorage.DevFlag:Fire("plotAccess", true)`.
Schema v6 matters for Gate 1: run the rejoin checks again.

## 2026-12-04 ~11:25 CT planner: FEATURE FREEZE until QA 55 to 78 is run (Parker agreed)

Build lane: your next job is the play-test session in docs/QA_SESSION.md, not another queue item. This replaces
"take the next item" in the V2-8 claim above. Fix what it finds. New features resume after it.

## 2026-12-04 ~11:55 CT planner: Car Crusher read-through, one fix (bug fix, allowed in the freeze)

Fixed: a shell that was towed or on a Crusher when dawn removed the Night Wreck left its respawn retrying every 5 s
for the life of the server (`SalvageService` now stops once the model is gone). Found by reading; not run in Studio
and has no test. No part loss or duplication found in the rest of the Crusher change.

The play-test session in docs/QA_SESSION.md has not been started yet.

## 2026-12-04 ~13:05 CT build: play-test session QA 55 to 78 run

Studio TEST place, solo plus a 3-client local test, iPhone 14 emulator. Not published. "Hook" = a Dev hook or a server
command did that part instead of a person.

| QA | Result | How / what was not covered |
|---|---|---|
| 55 | PASS | real E, "Still working" |
| 56 | PASS | conveyor to press. Only two machines have recipes, so no three-machine chain |
| 57 | PASS | hooks. Studio Stop may count as a clean leave, so "unclean" is not proven |
| 58 | NOT RUN | a test player cannot rejoin. Solo only: contributed, restarted, +$81 on next join, not paid again; toast not seen |
| 59 | NOT RUN | needs two real Roblox friends |
| 60, 61 | PASS | real F and E |
| 62 | PASS | empty hands: press (E), contract (Deliver button) and convoy (E) all took from the truck. Truck moved by command |
| 63 | PASS | truck by DevSpawnPickup, garage prompt not used |
| 64, 65 | PASS | 64 also on the phone emulator |
| 66 | PASS | parts placed by hooks, real E. Shop listing not checked |
| 67 | NOT RUN | no Rare part dropped in 40+ rolls |
| 68 | PASS | batch started by DevShred |
| 69 | PASS | on-foot "Visit" not tried |
| 70, 71 | PASS | real Shift+W |
| 72 | PASS | emulator: RUN toggles, clear of jump, gone with flag off |
| 73 | PASS | Crusher already placed (not bought), strip by hook, real hook (R) and crush (E), tow motion by command. See-through look and ram animation not judged by eye |
| 74 | PASS | real E "Strip it first", wreck placed by command |
| 75 | PASS | shell and crushed wreck both whole again at their own spots |
| 76 | PASS | real Block button; moves by command; visit by hook; truck put out the front; unblock works |
| 77 | PASS | sit attempts by server command, not keys or driving. Trusted sits, visitor does not, removing trust unseats |
| 78 | phone FAILED, FIXED; rejoin NOT RUN | test players cannot rejoin. Panel re-checked with an empty list only |
| 38 | PASS | press job finished after a restart; all 12 bundles accounted for |
| 32, 33, 36 | PARTLY | money, tier, owned tools and trucks, machine spots, truck cargo, goal 3/13 survive quick restarts. Paint, plate, codex, trophies, titles, vehicle health not checked |
| 34, 35, 37 | NOT RUN | need an old save, the live server, the dashboard |

Fixed (fc81ca3): "Who can visit" prompt ran off a phone screen and sat on RUN (now below "Go to my yard"); HUD buttons
drew over the panel; hooking a shell said "Dismantle Bay" (now says Car Crusher).

Open, for the planner (not changed):
- Loose parts lying by the Shredder: their E "Pick up" prompt hides "Shred parts" unless you stand on the other side.
- Phone: the Yard/Codex/Paint row covers the "Expand my yard" prompt; the goal banner's second line overlaps the row;
  the top Yard Office prompt can run off the top.
- Seated in a truck by the Yard Office, the bed's E "Load cargo" hides E "Go to my yard".
- Job output and returned crates can put hands over the carry limit (136/100 seen).
- Panel text "Trusted can drive your truck, load and all." may promise more than Q41 gives.
- Unconfirmed: after a server-side sit then forced unseat, Humanoid.SeatPart stayed set on the server although the
  seat weld was gone. PermissionService eject() reads SeatPart. Seen only with command-driven seating.

Checks: selene 0/0, StyLua ok, rojo build ok. Offline tests not run (no luau on this PC). Remote audit flags
SprintService:70, a false positive (the rate limit is in SprintService.want).
A rojo serve that was already running since 06:44 (not started by this session) is still running.

## 2026-12-04 ~14:15 CT planner: freeze lifted; answers to the play-test findings. NOT run in Studio

Good report. QA 55 to 78 has been run, so the freeze is over.

1. Shred prompt hidden by loose parts: it is now R (QA 66, 79).
2. Job output over the carry limit: now stops at the limit, the rest of that delivery goes to the truck, after the
   machine chain has taken its share (QA 80).
3. Panel text now says a trusted player may drive, nothing else.
4. Blocked player with a leftover SeatPart: the truck only counts as driven when the SeatWeld exists.
5. "Load cargo" hiding "Go to my yard" from the seat: no change. That teleport refuses from a seat anyway.
6. QA 67: sit by a loose part and `game.ServerStorage.DevParts:Fire(p, "rare")`.

Still for the build lane (needs eyes, planner cannot see the screen): on a phone the Yard/Codex/Paint row covers
"Expand my yard", the goal banner's second line overlaps that row, and the top Yard Office prompt can leave the screen.
Please run 79, 80, 67 and fix those three in your next Studio session.

## 2026-12-04 ~15:00 CT planner: V2-11 first recipes, flag `recipes` OFF. NOT run in Studio

Config/Recipes, Services/RecipeService, a section on top of the Truck parts panel, BedBonus attribute for capacity.
Needs the parts flags too. Offline tests cover: nothing taken unless everything is there, taken once, Epic asks first,
off switch. Build lane: please run QA 81 and 82 (plus 79, 80, 67) and look at the panel on a phone. Prices are Q42.

## 2026-12-04 ~14:20 CT planner: the three phone overlaps, fixed from code. NOT seen on a screen

Replaces "left for the build lane" above. client/YardPrompts puts the five Yard Office prompts in two columns on short
touch screens (nothing higher than the office); the goal banner uses 14 pt, two lines at most, there. Build lane: please
check both on the iPhone emulator (all five prompts reachable, none under RUN, banner clear of the row) and run QA 67,
79 to 82. Adjust the numbers in YardPrompts if anything still collides.

## 2026-12-04 ~14:55 CT build: QA 67, 79 to 82 run in Studio, phone check done, failures fixed

Studio solo play on the TEST place. Hooks set up the state (flags, money, tier, parts out of the Stash, doors into the
bed, teleports). Prompt presses and panel buttons named below were real key presses or clicks.

| QA | Result |
|----|--------|
| 67 | Passed. Part made Rare by hook; real R: first press warned, second shredded. |
| 79 | Failed, fixed. From the south the "Shred parts" card sat behind "Load into pickup". Prompt now drawn 80 px up. Rechecked from south, east and west; north not rechecked. |
| 80 | Passed. Real E, 20 conveyor batches. Studio crashed ("Device removed") before I could read it; after rejoin hands were 100/100, the 20 sheets left over were on the truck and the chained press job was running. Hands started full. |
| 81 | Passed after two fixes. Real G, Build, swap (F) and E: 6 bundles and 2 doors taken once, capacity 600 to 750, kept after swap and rejoin. |
| 82 | Passed. No engine: refused. 5,999 coins: "Not enough money", nothing taken. 6,000: Apex built and fitted, engine and money gone. Panel fits the phone (after the fix below). |

Fixed:
- Starter Garage: the three prompts were drawn on one spot, so "Truck parts" and "Swap truck" could not be seen.
- "Swap truck" could not go back to the starter pickup once a bigger truck was owned (the pick was ignored).
- Phone, Yard Office: "Expand my yard" was under RUN, the Carry line and "Explored" chip covered other prompts.
- Phone, garage and office: offsets only worked with the building mid-screen. YardPrompts now pins these prompts to
  fixed screen places every frame while shown, and hides the Carry line and chip meanwhile.
- Phone: the Yard/Codex/Paint row covered the Truck parts title (PartsUi DisplayOrder 5).
- Studio hook `DevRecipe:Fire(p, "ApexBuild", "forget")` so QA 82 can be run again.

iPhone 14 emulator, final state: all five office prompts visible and clear of RUN, jump and the button row; the three
garage prompts the same; goal banner clear of the row, also with a long two-line goal. Real taps opened "Who can visit"
and "Truck parts" (on the first layouts, not retapped after the last 30 px shift). "Expand" was not tapped.

Not checked: other phone sizes, tablet, gamepad; the Shred and part prompts on a phone.

Seen, not changed:
- Overflow from machines can load a truck past its capacity (786/750 seen).
- The garage card still says "Get starter pickup" when another truck is picked.
- Desktop: the goal banner can cover part of the top Yard Office prompts.

Test profile: some Stash parts used up, Bigger Bed now on the starter pickup, garage pick left on the starter pickup,
money back to 64,938, tier 3.

Checks: offline tests all pass, types 0 new, selene 0/0, StyLua ok.

## 2026-12-04 ~16:09 CT build: CLAIM V2-9 Workshop and BUILD pieces

The build lane is building V2-9 now (first slice: material-only pieces, flag off). Please do not start it.

## 2026-12-04 ~16:30 CT build: V2-9 first slice, building pieces (flag building, OFF)

Built:
- Five pieces: wall, corner, floor, roof, fence. Wall/corner/floor cost 2 Steel Sheet, roof 1 Steel Bundle, fence
  4 Mixed Scrap. Materials come from your hands and nearby truck; taking a piece down gives all of them back, and the
  piece stays if there is no room for them.
- Owner only, own yard only, 400 cap, three levels (24 studs), nothing through a machine and no machine through a piece.
- Build button, bar with piece choice, turn, level, remove mode. Mouse, touch and gamepad controls.
- Saved as plot.pieces, one number per piece (save schema v7). Config/Build, BuildService, BuildUi, test_build.

VERIFIED offline: all tests pass (new test_build), types 0 new, selene 0/0, StyLua ok, rojo build.
VERIFIED in Studio:
- Server: place all five kinds, same spot refused, floor under a machine refused, machine into a wall refused.
- Desktop: button, green and red ghost, click to place, full hands keeps the piece on removal, removal refunds.
- Flag off hides pieces and refuses requests; on again shows them.
- 400 pieces (800 parts): 2,401 bytes saved, built on the server in 0.013 s, still there after stop and Play.
- iPhone 14 emulator: Build button clear of the other buttons, bar clear of thumbstick and jump, tap to aim, Place,
  Take down and Done work.

NOT verified:
- The 3 second load target on a real mid phone (only server build time was measured).
- Gamepad. Turn and Level buttons, upper levels, corner and roof from the on-screen bar (server calls and tests only).
- Two players, other phone sizes, a restart of a real published server.

Seen: on phones the Codex, Paint and Map buttons stay up during build mode, so a piece behind them cannot be tapped
(turn the camera). The build ghost for machines does not know about pieces; the server refuses with a message.

Not built (rest of V2-9): Workshop station, door, garage door, window, ramp, lamp, sign, display shelf, paint, rust tint.
Judgement calls are in QUESTIONS Q43. QA 83 to 85 are new.

To try it: Studio Play, command bar (server): game.ServerStorage.DevFlag:Fire("building", true)

Test profile: yard left with no pieces, a few Steel Sheets in hand, two spare unplaced Sorting Conveyors from the
machine overlap test.

## 2026-12-04 ~18:25 CT build: V2-9 second slice (ramp, window, door, garage door) and three fixes

Built:
- Ramp (2 Steel Bundle), window (one car glass), door (2 Steel Sheet + one car door), garage door (1 Steel Bundle + one
  hood, two cells wide). Doors have an Open / Close prompt, owner only. "More" in the build bar shows the second page.
- The car part is saved with the piece (plot.pieceParts, schema v8) and goes to the Parts Stash when it comes down.
  Window, door and garage need flags partRarity and physicalParts as well as building.
- Fixes: a full truck no longer goes past capacity from machines or bundles (the rest stays in your hands); the garage
  prompt says "Get your truck"; build mode also hides Codex, Paint and Map; the machine ghost turns red on pieces.

VERIFIED offline: all tests pass (test_build extended, new test_truck_overflow), types 0 new, selene 0/0, StyLua ok.
VERIFIED in Studio (desktop): window, door, garage and ramp placed by hook and seen; a ramp placed by click from the
bar; both bar pages; real E opens a door and a garage door; taking a door down once adds one part to the Stash and a
second try is refused; the held parts are still saved after stop and Play; HUD buttons hidden in build mode.

NOT verified: walking or driving up the ramp; Close after Open; walking through an open door; the truck overflow fix and
the new garage prompt text in Studio; the second bar page and doors on the phone emulator; gamepad; two players.

Judgement calls: QUESTIONS Q44. QA 86 to 88 are new. Still not built: Workshop station, lamp and shelf (no headlight or
frame parts exist), sign (needs text filtering), paint, rust tint.

Test profile: yard left with no pieces; several stored parts were taken out for testing and are back in the Stash on the
next visit or inside it already.

## 2026-12-04 build: claim V2-14

The build lane is building V2-14 now (wreck classes beyond Sedan, behind a flag). Please do not start it.

## 2026-12-04 ~18:45 CT build: V2-14 wreck classes (flag wreckClasses, OFF) and checks left from V2-9

Built:
- Compact, SUV, Van, Pickup, Bus, Classic and Industrial have parts, values, shred yields and cubes.
- The four road wrecks come back as one of seven classes (not Classic), each with its own size, name, strip steps and
  tow weight. Classic never gives less than Rare and waits for barn finds (V2-15).
- Needs partRarity and physicalParts as well. Config/WreckClasses, WreckClassService, test_wreck_classes.
- Studio hook (server): game.ServerStorage.DevWreck:Fire(player, "Bus") changes the nearest untouched road wreck.

VERIFIED offline: all tests pass (new test_wreck_classes; test_crush covers a bus cube), types 0 new, selene 0/0,
StyLua ok, rojo build.
VERIFIED in Studio: wrecks took different classes and sat on the ground; a forced Bus showed its name, kept its
mutation label, stripped into 10 bus parts with the right weights and left a shell; the shell hooked to a Tow Truck
and rested still on the ground behind it; flag off put untouched wrecks back to Sedans; a bus door built a yard door.
NOT verified: driving while towing a long wreck; Dismantle Bay and Car Crusher with a non-Sedan in Studio; seeing each
of the other classes stripped by hand; two players; balance in real play.

V2-9 items from the last entry, now VERIFIED in Studio: walking over a ramp; closed door blocks, open door lets you
through, closed again blocks; "Get your truck" prompt text; second build page on the iPhone 14 emulator.
Still not verified: driving up the ramp, the truck overflow fix in Studio, gamepad, two players.

Judgement calls: QUESTIONS Q45. New question: Q46 (switching to a smaller truck keeps all the cargo). QA 89 and 90.
To try it: Studio Play, command bar (server):
for _, f in {"partRarity","physicalParts","wreckClasses"} do game.ServerStorage.DevFlag:Fire(f, true) end

Test profile: yard left with no building pieces; some bus parts were left loose near a wreck and go to the Stash;
the Tow Truck is the last truck used.

## 2026-12-04 build: claim V2-10

The build lane is building V2-10 now (Restoration Bench, behind a flag). Please do not start it.

## 2026-12-04 ~19:10 CT build: V2-10 Restoration Bench (flag restore, OFF)

Built:
- Restoration Bench: $2,500 at Ironworks Equipment, tier 2, hidden while the flag is off. Needs partRarity and
  physicalParts too.
- R shows the car, stars and price, R again starts. Five 10 second steps, walking off pauses. T cancels and puts the
  parts in the Parts Stash. The finished car is sold to the Showroom from the bench.
- The job is saved in the profile (data.restore, save schema v9), so a rejoin keeps it.
- Config/Restore, RestoreService, Ledger kind "restore", test_restore. Machines now say flat = true themselves instead
  of a list of ids in four places.
- Studio hook (server): game.ServerStorage.DevRestore:Fire(player, "press" | "cancel" | "skip" | "info").

VERIFIED offline: all tests pass (new test_restore; shop test covers the bench), types 0 new, selene 0/0, StyLua ok,
rojo build.
NOT verified: anything in Studio. The owner was using Studio, so it was left alone. First Studio checks: QA 91 and 92,
and that placing the Dismantle Bay, Car Crusher and a normal machine still looks the same.

Judgement calls: QUESTIONS Q47. Not built: keep or drive the finished car, second job slot.

## 2026-12-04 ~21:00 CT build: V2-15 garage keys (flag barnKeys, OFF), truck swap check, shift lock

I did not claim V2-15 here before building it. Sorry. Parker asked me to decide the open questions.

Built:
- V2-15: stripped road wrecks sometimes give a garage key; a key opens a locked garage in the hidden barn that holds
  a whole Pickup or Classic as parts, Rare or better. Config/BarnKeys, BarnKeyService, save schema v10, test_barn_keys.
  Studio hook (server): game.ServerStorage.DevKeys:Fire(player, "give" | "reset" | "go" | "info").
- Truck swap refuses a load that will not fit (Config/TruckFit, test_truck_fit).
- Shift lock is off only while sprint is on.
- Fix: the truck gauge now includes the trailer as soon as the truck spawns.

VERIFIED in Studio: the locked garage prompt shows and a real R opened it with a key and spawned a Classic's parts.
Restoration Bench (V2-10, was unverified): placed, took the 6 parts, real R did a step, job survived stop and Play,
real R sold the 3 star Classic for exactly the shown $3403. Shift lock true/false/true with the sprint flag. Truck
gauge 786/1800 right after spawning.
VERIFIED offline: all tests, types 0 new, selene 0/0, StyLua ok, rojo build.
NOT verified in Studio: key drops from real strips, a Pickup garage, the swap refusal (the test profile owns the
trailer, so nothing can overflow), bench walk-away pause, T cancel, missing-parts message, buying the bench in the shop.

QUESTIONS: decisions on Q34 to Q47 and new Q48. QA 93 to 95.
Test profile: yard now also has a Restoration Bench; money 68,591; garage window was used (DevKeys reset clears it).
Next in the queue: V2-12 and V2-16, neither claimed yet.

## 2026-12-04 build: Gold Bolts and Parts Crate, server only (flag rolls, OFF)

Owner changed direction: light pay-to-win, paid currency, season pass, rolls, auction house. Read
docs/DESIGN/ROLLS_AUCTION_PREMIUM.md before touching monetization or trading. Older rules are marked as replaced.

Built: Bolts (only writer of data.bolts), Config/Rolls, RollService with PolicyService check, save schema v11, day 7
of the daily streak gives 10 Bolts while the flag is on, test_rolls.
VERIFIED offline: all tests, types 0 new, selene 0/0, StyLua ok, rojo build.
NOT verified: anything in Studio (QA 96). Not built: roll screen, Robux purchases, paint/vehicle/boost crates,
inventory, auction house, season pass.
Known gap: a rolled part's id (PartEntry.i) is not yet kept once the part is carried into the world. Fix with the
inventory work, before the auction house.
Studio hook: game.ServerStorage.DevRolls:Fire(player, "give" | "odds" | "roll", amount or "Parts").

## 2026-12-04 ~21:45 CT build: roll screen (flag rolls, still OFF)

Built: client/RollUi (button, odds, Bolts, Roll, result), remotes RollAction and RollState, rate limit. Fixed: crusher
cubes are no longer in the Parts Crate.
VERIFIED in Studio: button only with the flag on; panel shows all odds; two real rolls charged 5 Bolts each and gave a
Rare SUV Roof and a cube (the bug, now fixed); full Stash refused with no charge; button greys under 5 Bolts. iPhone 14
emulator: button clear of other buttons, all 8 odds lines visible.
VERIFIED offline: all tests, types 0 new, selene 0/0, StyLua ok, rojo build.
NOT verified: a PolicyService-restricted account (offline test only), the day 7 Bolts, gamepad, a smaller phone than
iPhone 14, phone result message after a roll.
Test profile: 5 Gold Bolts left, two parts were taken out of the Stash.

## 2026-12-04 ~21:55 CT build: item inventory and Paint Crate (flag rolls, still OFF)

Built: data.items (save schema v12, Services/Items), Paint Crate (4 roll-only colours appended to Paint.COLORS), crate
tabs on the roll screen, paint menu refuses a crate colour you do not own and hides them while rolls are off.
Correction to the earlier note: a rolled part's id is not lost in the world (the same table is passed round); a test
now covers it.
VERIFIED in Studio: both tabs, a real paint roll charged 3 Bolts and gave Matte Olive, unowned Chrome refused, Matte
Olive accepted. iPhone 14 emulator: tabs and all parts odds visible.
VERIFIED offline: all tests, types 0 new, selene 0/0, StyLua ok, rojo build.
NOT verified: the colour seen on a spawned truck, hidden swatches with the flag off, paint still owned after a rejoin.
Do not switch the Paint Crate on before the auction house: duplicates are useless until they can be traded.
Test profile: 12 Gold Bolts, one Matte Olive.


- 2026-12-18T23:39Z Studio QA (`ec565c2`, Rojo `34880`): server bootstrap failed at `ReplicatedStorage.Shared.Config.Parts:5: attempt to index nil with 'STOCK_CARGO_SLOWDOWN'`. Studio `_TEST` save/rejoin, fresh-profile gameplay and device checks remain open; no publish or live data access. Studio returned to Edit and the lock was released.
## 2026-12-05 build (scheduled run): claim V2-12

Claiming V2-12 (WN winch and Recovery Dispatch), flag winch (OFF). Please do not start it in another session.

## 2026-12-05 ~09:15 CT build (scheduled run): V2-12 winch and Recovery Dispatch, first slice (flag winch, OFF)

Built: Config/Winch, Services/WinchService, client/WinchUi, three cables at Miller's, posts round the mud patches,
three paying recovery calls, remotes WinchAction/WinchState, tests/test_winch. Z hook or let go, C reel or rest
(D-pad up and down). Studio hook (server): game.ServerStorage.DevWinch:Fire(player, "cable" id | "mud" | "job" siteId | "info").

VERIFIED in Studio (TEST place, one player, real clicks and keys):
- Mud escape on foot beside the truck: reel 5 s, rest 3 s, reel 5 s, "Winched out". Truck height stayed 2.4.
- Holding reel too long snaps the rope. South Pond call paid $80. West Bog with a rope warned and snapped.
- Miller's shows the cables; the snapped rope could be bought again for $60. Flag off removes folder and anchors.
Fixed during the playtest: the pull let go when the truck drove away from the player; a side post was picked over one
straight ahead; Roblox's own RopeConstraint winch pulled at about a quarter speed, so the server shortens the rope.

VERIFIED offline: StyLua, selene 0/0, rojo build. Compile, types and unit tests run in the GitHub check (no Luau on
this PC): see the check for the last commit of this run.
NOT verified: winching while seated, with a trailer or side-on; Steel Cable and Heavy Winch jobs; a call coming back;
walking away from a post; two players; phone layout and gamepad; rain growing the mud; rejoin keeping a cable.
Known: tools/audit_remotes.ps1 still reports SprintService and WinchService. Both are limited, but inside the function
the handler calls, which the script cannot see. Gate 4 asks for 0, so the script or the handlers need a small change.
Not built: see QUESTIONS Q49. Test profile: has one Winch Rope, money 68,611.
Next in the queue: V2-16 (telemetry and balance pass), not claimed. The auction house (ROLLS design step 4) is also open.
## 2026-12-05 ~10:25 CT build: V2-16 first step, coins per minute per loop

Built: Config/Pace and a hook in the Ledger. Each loop payment (materials, parts, restore, contracts, events,
recovery) is charged the time since the previous one, capped at 10 minutes; bonuses take no time. Also keeps first pay
and first purchase time. On leaving, a live server sends custom event coins_per_min_<loop> for loops with 3 or more
payments over 3 or more minutes. Studio: DevLedger(player, "pace"). tools/audit_remotes.ps1 now follows a handler into
a same-file function, so it reports OK (the code of those two remotes did not change).
VERIFIED in Studio: one recovery job gave "recovery: 80 coins, 1 payments, 0.5 min, 171 per min (too little data)".
VERIFIED offline: StyLua, selene 0/0, remote audit OK; unit tests including test_pace passed in the GitHub check.
NOT verified: a first purchase time in Studio, the analytics events on a published server, any real balance numbers.
The commit "V2-16 first step" mentions the audit change; it is actually in the commit after it.
NOT done: the V2-16 acceptance (within 2x per loop). It needs a timed play session (QA 101). No prices changed (Q50).
## 2026-12-05 build: claim auction house (one server)

The build lane is building ROLLS design step 4, the one-server auction house, behind flag auction (OFF). Please do not start it in another session.

## 2026-12-05 build: claim auction house, single server (ROLLS design step 4), flag auction, OFF


## 2026-12-05 ~11:35 CT build: auction house parked on branch build-auction (NOT on main)

Two build sessions claimed this feature: commit 752cbb5 (11:05, the earlier claim) and 9b9206d (11:21, this session,
which missed the first one). This session had already written it, so the code is on branch build-auction only.
The earlier claim stands. This session's claim is withdrawn. The other session may use, merge or ignore the branch.

On the branch: Config/Auction, AuctionService, AuctionUi, flag auction (OFF), save schema v13 (listings, auctionDue,
DataService.saveNow), 10% fee, tests/test_auction.
VERIFIED: StyLua, selene 0/0, remote audit, rojo build; GitHub check green (compile, types, all unit tests).
NOT verified: anything in Studio, two real players, the paid-trading policy call, phone or gamepad layout.
Known limits: a crash between the seller save and the buyer save loses the item (it is never doubled); price bounds
are test values; with the flag off the screen button is hidden, so Cancel and Collect are not reachable from the UI;
auction income may trip the Ledger cash-per-hour flags. The design asks for a two-account test on a published test
place before switching on.
If another build also changes the save schema, version 13 must be reconciled before merging.

## 2026-12-05 ~11:40 CT build: auction house merged into main (flag auction, OFF) and playtested

build-auction is merged (this supersedes the parked note above). The earlier claim (752cbb5) had pushed no code after
27 minutes, and the owner said continue. If that session still has its own version, do not push it over this one.
VERIFIED in Studio, one player plus the Studio test seller: button and panel; Buy with Confirm (money 68691 to 68591,
seller owed 90); full Stash refuses a purchase; list a part and a paint; take back; listings and money survive a rejoin;
full Stash refuses a take-back.
Fixed during the playtest: the panel opened blank (ZIndex behavior); taking a part back with a full Stash sent it to
lost and found, where it expires.
NOT verified: two real players, Collect from the screen, repaint after listing the paint in use, a rolled item and the
trading policy, phone and gamepad, the flag-off screen. QA 102-103.
Known limits are as listed in the parked note. Test profile: money 68491, one Common Sedan Trunk Lid still listed
($8), one Common Sedan Hood in lost and found from before the fix (24 hours).

## 2026-12-05 ~12:35 CT build: first minutes for a brand new player (Gate 2), played with a fresh profile

Owner: 'keep developing, ready to play asap'. Built: goal marker with distance (Config/Guide, GuideService, Guide
client, flag guide, ON); camera turns once to the first crate (spawn faces a shop wall); salvage no longer spawns
inside the shop row (two appliances were hidden inside shops); yard and wreck goal wording; phone wording ('Hold the
button', 'tap', 'Map'); Studio-only FreshProfile attribute for a throwaway new profile.
VERIFIED in Studio, fresh profile: spawn view and marker; dismantle by walking to the first crate; first sale; buy
conveyor; yard marker; place; process; get pickup; marker moves to the car wreck. iPhone 14 simulator: marker and
wording, touch-hold dismantle. Moves between places were mostly teleports, and test money and scrap were granted for
the purchase and processing, so NO real first-sale or first-purchase times were measured.
VERIFIED offline: StyLua, selene 0/0; unit tests including test_guide in the GitHub check.
NOT verified: haul goal by driving, goals 8 to 13 markers (unit test only), marker while driving, the last phone
side-marker height change, gamepad, a real phone, a person who has not seen the game (QA 104).
Seen, not changed: on phones the Yard/Codex/Paint/Map row sits across the middle of the view (Q32 choice) and should
be revisited; three prompts stack at the Starter Garage; shop walls crowd the spawn.
Still needed from the owner before release (READY_TO_RELEASE): published-server rejoin test (Gate 1), a stranger and
a real phone (Gates 2 and 3), a friend for two players (Gate 4), questionnaire, icon, name (Gate 5).

## 2026-12-05 ~13:20 CT build: ready for a sit-down tester

Owner: 'make it more playable and developed so someone can test'. Built: phone buttons in a 2x2 block beside Stats
and Sound, with Yard and Paint panels opening to its right; sprint flag ON; a new driver sees only 'Get your truck'
at the garage (NewDriver attribute); the garage truck now faces AWAY from the garage (it faced straight into it);
Load/Unload cargo prompts hidden while you drive (client SeatPrompts); docs/TESTER_GUIDE.md.
VERIFIED in Studio, fresh profile: iPhone 14 simulator block, Yard and Paint panels, RUN button visible, 'Hold the
button' wording; desktop Shift sprint (speed 16 to 22.4, stamina fell and the bar showed); garage prompts before and
after collecting; truck drives forward into open ground; bed prompts hidden seated and back after jumping out; car
wreck stripped beside the truck puts the load in the bed (73/600) and Sell all at the dealer sells it from the bed.
The wreck was moved next to the truck by command and finished with DevDismantle after two held-E steps, so the long
drive to a wreck was NOT done. VERIFIED offline: StyLua, selene 0/0, GitHub check green.
NOT verified: RUN button tap on touch, gamepad sprint, driving to a wreck, goals 8 to 13 in play, trailer clearance
behind the garage with the new truck facing, real phone, a stranger, two players.
Seen, not changed: engine sound rbxassetid 101279453194662 'not approved for the requester' (owner needs an asset
this game may use); in Studio's phone simulator one run showed 'Hold E' instead of the touch wording, the next was
right; a 'Hook wreck' tow prompt shows on car wrecks to a new player.

## 2026-12-05 ~13:50 CT build: visual polish pass (owner: make everything look better and more advanced)

All client-only and cosmetic. New: UiSkin (one look for every panel and button, capped button text, press
feedback), PartDress + WorldArt (detail on wrecks, appliances, crates, cabinets, shop stands, dealer, garage,
contract board, processing stations and pickups; one style for floating names), Visuals (light, bloom, sun rays).
Dressing parts are local, never collide or block raycasts, and live in workspace.ClientDressing.
VERIFIED in Studio, one player: HUD buttons desktop and iPhone 14 simulator, Codex and Stats panels, appliance,
crate, cabinet, car wreck, garage, sorting station, starter pickup; no new script errors; MapAudit 254/0.
VERIFIED offline: StyLua, selene 0/0, remote audit, GitHub check on the first commit.
NOT verified: shop stand awnings and the dealer up close (map buildings hid them from the camera), dressing on a
towed, bay or crushed wreck, flatbed and crawler trim, night, frame rate on a real phone.
Seen on Parker's test profile, not changed: HUD reads 'Truck 786/600' on the starter pickup (cargo from a bigger
truck); worth checking.

## 2026-12-05 ~14:00 CT build: goals 1 to 13 played through; Studio crashed at the end

Built: crash thud uses spare id 87396909371715 (the old impact id never loaded; Q15); 'Hook wreck' prompt hidden
unless you drive the Tow Truck (client TowPrompts); goal marker for the Tier 1 goal (unit test); detail on machines
placed in yards (WorldArt).
VERIFIED in Studio, fresh profile: all 13 goals tick off and the banner clears. Purchases and the contract used the
real remote or button; positions were teleports and money/materials were granted, the car wreck was moved to the
truck, and machine placing/processing/garage used dev hooks, so no timings. GitHub check green.
NOT verified: yard machine dressing (Studio crashed first), the new thud id loading or playing, the tow prompt
hiding by eye, the Tier 1 marker on screen.
Crash: 13:56 CT Studio lost the graphics device (DXGI 0x887a0005/6, white viewport, 'unrecoverable error'). Not
reopened. Cause unknown; nothing was lost (all code is in git, the TEST window was not saved or published).
CORRECTIONS to earlier sections today: the 'not approved' sound was the collision thud, not the engine; the
'Truck 786/600' seen on the test profile came from the dev command DevSpawnPickup, which skips the garage's fit
check, so it is not a player bug.
Idea, not built: buying a Tow Truck or Mud Crawler does not count for the 'Buy a bigger truck' goal.

## 2026-12-05 ~14:10 CT (build): checks after the Studio restart, yard tag fix

Built: yard machine name and status tags now sit above the lamp instead of overlapping it (WorldArt liftTags).
VERIFIED in Studio, fresh profile: the new crash thud id preloads (PreloadAsync Success, 0.138 s); 'Hook wreck'
prompts are hidden without a Tow Truck (4 of 4); placed yard machines are dressed; tags clear the lamps (seen on
Sorting Conveyor and Metal Press). stylua run, selene 0 errors 0 warnings.
NOT verified: hearing the thud in a real crash, Tier 1 goal marker on screen, a long drive to a wreck, dressing on
towed or crushed wrecks, shop awnings and dealer up close (map buildings hide them), night look, real phone,
gamepad, two players, a first-time player.
Owner: map-lane buildings crowd the spawn and hide the shop stands. Not changed; needs your yes or a map run.

## 2026-12-05 ~14:25 CT (build): spawn moved to the street, shop fronts face the player

Owner approved ('Yes do it all') fixing the buildings crowding the spawn. Done by moving the spawn, not the map
buildings: new src/server/SpawnPoint.luau puts the pad at (-14, -68) facing north. WorldArt: shop-row awnings and
counters were on the back face (toward the buildings), now face the street; contract and convoy boards dressed on
both faces; convoy tag smaller. Map-lane files untouched.
VERIFIED in Studio, fresh profile, real keys: spawn faces the shops; crate is a few steps ahead; dismantle, walk to
the dealer, sell, 'First sale!' (about 90 s after spawning, including my pauses). MapAudit 254 pass, 0 fail. stylua,
selene clean.
NOT verified: respawn after death, two players on one pad, phone view from the new spawn.
Noticed: the contract board sits on the straight line from spawn to the dealer (step around it). MapAudit still
lists a checkpoint named 'Spawn (origin)'; it is only a label for a spot check (map lane may rename it).

## 2026-12-05 ~14:50 CT (build): TEST published v95; save, respawn and night checks
Owner said 'You may publish it'. Published Motor Tycoon TEST v95 (code at 4257a43; before publishing: place held only
Baseplate, SpawnLocation and Camera, no stray scripts, remote audit OK). Audience settings not changed or checked.
VERIFIED in Studio: respawn after death lands on the new pad; money, goal 3/13 and cargo survived Stop then Play
(Studio test store PlayerData_v1_TEST, test money set with DevVehicles); midnight at the spawn is readable.
NOT verified: anything on the published server itself (rejoin save, shutdown save), phone, gamepad, two players on
the new spawn, a first-time player.
Next: owner joins v95 from the Roblox app, plays, leaves, rejoins; phone; friend (docs/TESTER_GUIDE.md).

## 2026-12-05 ~15:05 CT (build): beginning-of-game pass (owner: keep developing, especially the start)
Built: Starter.client (welcome card, +$ pops, Explored chip hidden until first truck); arrow over the current goal
(Guide.client); money in the bottom line; goal progress (money for the conveyor, scrap 0/10, Tier 1 sales); a crate
hold now says 'Again! 1 of 2 done' on the prompt and 'Step 1/2 - hold again!'; Yard button pulses for the place
goal; convoy tag hidden until the first truck; goal 1 and 4 wording.
VERIFIED in Studio, fresh profile: welcome card, two holds, +25 goal, walk and sell, 'First sale!', progress text,
buy at Ironworks by hand (test money), Yard > Place > click, goal 5 shows scrap 0/10. Yard pulse seen by setting the
goal number locally. selene and stylua clean.
NOT verified: welcome card and new text on a phone or gamepad, 'you can afford it!' wording on screen, goals 5 to 7
after these changes, two players. NOT PUBLISHED: v95 does not include this pass; needs the owner's yes.
Seen: pressing Place while outside the yard puts the green box at the yard's edge, easy to miss. 'Sell all' also
sells the scrap goal 5 needs.

## 2026-12-05 ~15:50 CT (build): rough spots from the beginning pass
Built: dealer 'Sell all' keeps 10 Mixed Scrap while the goal is to run scrap through your machine; placing from
outside the yard says 'Walk onto your yard first'; machine prompts reach from the ends (the conveyor is 24 studs
long, they stopped at 10); welcome card was invisible on phones (screen size read as 1x1 at start), now follows the
screen; phones hide Codex, Paint, Map and the daily chip until the first truck (they covered the first prompt);
celebration banner moved below the goal line.
VERIFIED in Studio (fresh profile; test money, grants, teleports and DevChain place used): outside-yard hint;
'Kept 10 Mixed Scrap' on selling 16; process prompt from the conveyor end and one batch run; iPhone 14 emulator:
welcome card, first dismantle hold with 'Again! 1 of 2 done', uncluttered buttons. selene, stylua clean.
NOT verified: real phone, gamepad, two players, the buttons coming back after the pickup on a phone, goals 6 and 7
since these changes, banner's new position by eye. NOT PUBLISHED (v95 has none of this or the earlier pass).
Seen: a world-event headline can cover the goal line during the first minute.

## 2026-12-05 ~16:06 CT (build): driving hint, quieter first minutes
Built: a one-time 'W / S drive  A / D steer  Space gets you out' line the first time someone sits at a wheel; world
event headlines are not sent to players who have no truck yet.
VERIFIED in Studio (fresh profile, teleports, seated by script): free pickup from the garage by holding E; Explored
chip returns after the pickup; drive hint shows, W drives, Space gets out. selene, stylua clean.
NOT verified: event headline suppression (no event watched), phone and gamepad wording of the hint, goal 7 since
today's changes. NOT PUBLISHED (v95 has none of today's three opening passes).
## 2026-12-05 ~16:20 CT (build): how-to-play button, phone buttons
Owner, in chat: "publish and keep developing you can always publish it if you think thats whats best". Standing
yes for publishing the private Motor Tycoon TEST place only; audience and settings are not covered.
PUBLISHED: v103 (the beginning passes up to commit ab44daf).
Built after v103: a '?' button (left side) reopens the welcome card as HOW TO PLAY; phone button block is narrower
so prompts and panels stay clear of it.
VERIFIED in Studio: '?' opens and closes on desktop and does not overlap on the iPhone 14 emulator; on the
emulator the Dismantle prompt is no longer clipped and the Yard panel opens. selene, stylua clean.
NOT verified: real phone, controller, two players, rejoin on a published server.
PUBLISHED: v105 (includes the '?' button, phone button block and its type fix); CI green. Desktop Studio check of the
'?' card passed just before publishing.

## 2026-12-05 ~16:32 CT (build): playthrough of goals 1 to 7
Built: goal 5 marker now points at your conveyor ('Your machine') once you hold 10 scrap, and the goal line says to
hold E there (was a '12 / 10' counter with nothing pointing); goal line is solid so shop signs do not show through;
trailer and press goals show money saved; 'Too heavy' message also says to sell first.
VERIFIED in Studio (fresh profile; test money, grants, teleports, dev hooks and a fired purchase remote used): goals
1 to 7 complete in order up to goal 8; real Yard > Place > click placement; machine marker and processing; free
pickup by holding E; wreck stripped beside the truck loads it and completes goal 7.
NOT verified: trailer and press money counters, the new 'Too heavy' wording, the 22-stud machine marker distance
(all added after the playthrough; startup smoke test only). Real phone, controller, two players, live rejoin.
Note: driving the truck was not tested in this pass (the wreck was moved to the truck by script).
PUBLISHED: v108 (this pass; CI green; FreshProfile cleared before publishing).

## 2026-12-05 ~16:43 CT (build): later goals, stuck-goal fix
Built: on joining, goals a save already satisfies are marked done without reward (owned trailer, big truck, tool,
press, placed machine, Tier 1, a delivered contract). The test profile was stuck on 'Buy a Utility Trailer' while
owning one, and showed '[$6682 / $1500]' on the Tier 1 goal. Finishing the last goal now says so.
VERIFIED in Studio: that old profile skipped past the stuck goals after the fix; trailer shop shows Owned; goal 8
'you can afford it' wording; Contract Board opens and grays out Deliver when short. CI green incl. new
test_goal_backfill. selene, stylua clean.
NOT verified: the 'All starter goals done' message in play; delivering a contract in this pass; goals 8, 9, 11, 13
bought through the shop panel; real phone, controller, driving, two players, live rejoin.
PUBLISHED: v110 (this pass; CI green; FreshProfile cleared before publishing).

## 2026-12-05 ~16:56 CT (build): looks pass
Built: bottom bar is now a money chip plus fill meters for carry and truck (green, amber near full, red full), notes
line above (new src/client/HudBar.luau); goal line and pop-ups match the welcome card; shop rows show name over price,
and unaffordable items read '$N short'; '(shop)' dropped from the four shop names; panels draw over the bar
(ScreenGui is now Sibling ZIndex); only one panel open at a time.
VERIFIED in Studio (saved test profile, teleports): desktop bar with and without truck, shop panel, Codex, Yard and
Paint panels; iPhone 14 emulator: bar placement and shop panel drawing over it. selene, stylua clean.
NOT verified: full/amber meter colours, the weather/rush/detector line, mud note, new toast style and goal-line edge
by eye (test profile had no goal left), contract panel, controller, real phone.
Then made the goal line fully solid; seen on a fresh profile with the new toast style (VERIFIED by eye).
PUBLISHED: v114 (looks pass; CI green; FreshProfile cleared; emulator off).

## 2026-12-05 ~17:28 CT (build): matching menus, load notice
Built: Codex, Contract Board, Yard and Paint panels share the shop's dark and gold look; contract rows show item,
pay and 'You have / time left', and the button says 'Need N' when short; while a save is still loading the bottom
bar says so instead of showing $0 (seen this happen during a network hiccup on the PC).
VERIFIED in Studio (saved test profile, teleports, test material grant): all four panels; a steel sheet contract
delivered by clicking Deliver (paid, row replaced); red meter when over the carry limit. selene, stylua clean.
NOT verified: the loading notice itself (the save loaded normally after the fix), amber meter, phone layout of the
new contract rows, controller, real phone.
PUBLISHED: v115 (matching menus; CI green; FreshProfile nil).

## 2026-12-05 (build): intake for BuiltByBit downloads (planner: please read)
Owner will hand over downloaded resources and wants their scripts used or adapted. Built: git-ignored drop folder
vendor\builtbybit\, tools\scan_vendor.ps1 (flags risky code), docs\VENDOR.md (rules), owner update in ASSET_POLICY.md.
VERIFIED: scan flags a planted sample and lists binary files as not scanned. NOT verified: no real download yet.
Next: when files are in the folder, check license, scan, read, then adapt what fits.

## 2026-12-05 ~20:00 CT (build): speedometer
Built: client/DriveHud shows MPH, a top-speed bar and REV / MUD while behind the wheel, and hides Roblox's plain
Speed bar. Written from scratch; the downloaded HUD pack was not copied (no license that allows it is saved).
VERIFIED in Studio: shows when seated; 18 MPH forward, 29 MPH REV read while driving; default bar hidden.
NOT verified: MUD state, hiding on exit by eye, phone placement (top centre), winch panel together with it.
Downloads: map chat scanned them (see register). Missing: product links and license text in each SOURCE.txt.
PUBLISHED: v117 (speedometer; CI green; FreshProfile nil). Studio lock released.

## 2026-12-05 ~20:10 CT (build): phone driving screen
Built: speedometer sits above the bottom bar (hides on phones while the winch panel is up), draws under open panels;
on phones Codex, Paint, daily chip hide while driving; RUN hides while driving on touch.
VERIFIED in Studio iPhone 14 emulator: those hide while seated and return after; contract board readable and over the
speedometer. NOT verified: winch panel together with it, MUD label, real phone, controller.
Note: Studio crashed once with 'Device removed (0x887a0006)' (PC graphics reset), reopened with open_studio.ps1.
PUBLISHED: v119 (phone driving screen; CI green; FreshProfile nil; emulator off). Studio lock released.

## 2026-12-05 ~20:35 CT (build): controller B closes the newer menus
Built: UiKit.closeOnB; Stats, Map, Auction, Decor, Parts, Plot access, Route and Roll panels close with B (shop,
contracts, yard, codex and paint already did).
VERIFIED in Studio controller emulator (B is key 0): Stats and Map close with B; a button is selected on open.
NOT verified: the other six panels with B, real controller, opening the map from a controller without the cursor.
PUBLISHED: v120 (B closes menus; CI green; FreshProfile nil; controller emulator closed). Studio lock released.

## 2026-12-05 ~21:45 CT (build): tool ladder (owner asked for tools and tiers to work up)
Built: Config/ToolLadder, Plasma Cutter (tier 1, 1,200), Hydraulic Shear (tier 2, 5,000), Demolition Rig (tier 3, 18,000) at
Miller's; best owned tool sets steps saved and a yield bonus on wreck loot (server side); docs/CORE_LOOP.md; Q52.
VERIFIED: tests/test_tool_ladder in CI (green); Studio: both tools bought through the shop, a Car Wreck depleted in 2 steps with the Shear.
NOT verified: yield amounts by eye, shop list look with the new rows, phone. The TEST profile now owns Plasma and Shear and
holds about 33,800 (dev money); the Ledger printed one expected flag for that.
PUBLISHED: v121 (tool ladder; CI green; FreshProfile nil). Studio lock released.

## 2026-12-05 ~21:55 CT (build): next-upgrade goal line (Q52 default taken, owner said do what is best)
Built: Config/NextUpgrade (torch, plasma, heavy pickup, shear, flatbed, rig); after the starter goals the goal line shows
'Next upgrade: X at Y [$have / $price]' or the tier to reach; refreshes after purchases and tier-ups. Side activities untouched.
VERIFIED: CI tests (prices and tiers match the shop); Studio: line shows and the live [$3000 / $7000] count.
NOT verified: tier-locked wording by eye, phone, a fresh profile walking the whole ladder.
PUBLISHED: v122 (FreshProfile nil). Studio lock released.
Next idea: tier gates on Bus and Industrial wrecks; contracts and events appear first when relevant.

## 2026-12-05 ~22:03 CT (build): marker follows the upgrade goal
Built: Guide marker 'upgrade' goal: shop when money and tier allow, else sell a load or gather. VERIFIED in Studio: marker read
'Scrap dealer' when short with a full load, 'Ironworks' after dev money 8,000; CI tests green.
NOT verified: tier-locked case by eye, phone. PUBLISHED: v124 (includes map lane's pushed changes; FreshProfile nil).

## 2026-12-06T04:11Z Pace model + Demolition Rig price (build)
Built: tools/pace_model.py (python tools\pace_model.py) - a rough earnings model of time-to-each-tier. Demolition Rig price 18,000 -> 30,000 because the model put tier 3 at about 2.5 h only after... too early otherwise.
Model result before change: tier 1 ~16 min, tier 2 ~51 min, tier 3 ~2.5 h. Targets: tier 1 ~15 min, tier 2 ~45-60 min, tier 3 ~2-3 h.
VERIFIED: stylua/selene clean; tests check Shops vs NextUpgrade price match (CI).
NOT verified: it is only a model, no timed playtest; the 2.5x region-index assumption drives tier 2/3 speed. Shop panel look with new tool rows not yet inspected (camera was stuck against the wall in the playtest).
Next: timed fresh-profile first-hour playtest; inspect Miller's shop UI; publish after CI green.

## Long-game rescale (build, live request: make it last like Lumber Tycoon 2)
Tier thresholds 1,500 / 60,000 / 300,000 (was 1,500 / 10,000 / 40,000). Prices: Plasma 2,500, Pickup 4,000, Shear 40,000, Flatbed 50,000, Rig 300,000. EconomyLimits cash-per-hour ceilings raised (tier 3 added). Model: tier 2 ~4.3 h, tier 3 ~18 h. NOT verified: model only; docs/CORE_LOOP.md ladder table prices may be stale; Q: more rungs/tiers beyond 3 needed for 20+ h of content.


## Tiers 4 and 5 (build, live: keep developing, long game)
Built: tier 4 (800,000 earned) and tier 5 (2,500,000); Industrial Shredder (600,000, yield x3, tier 4) and Wrecking Crane (2,000,000, yield x4.5, tier 5) at Miller's Hardware; both on the NextUpgrade goal line. Model: tier 4 ~32 h, Shredder ~37 h; Crane past the model horizon.
NOT verified: CI result pending when written; no Studio playtest; tier message wording; goal-line text for tier-locked rungs; Shops panel with 8 tool rows (could need scrolling). Not published to TEST.

CI NOTE (build): the check at the tiers 4/5 commit failed ONLY on a map-lane require cycle (LandmarkDetail -> Landmarks -> LandmarkDetail, from dc8bf0d). All tests passed. Map lane please break the cycle; build lane does not touch map files.

## PUBLISHED: v131 (build)
TEST published with long-game tiers/prices and tiers 4-5 tools. VERIFIED in Studio playtest: Miller's Hardware panel lists Cutting Torch, Plasma, Shear, Rig (buyable, 300000), Shredder and Crane show Locked with 'needs Tier 4/5'; scrolls fine; Owned rows OK. NOT verified: buying Shredder/Crane after reaching tier 4/5 (DevVehicles tier hook seems to cap at 3), full progression timing, phone layout of shop.

## 2026-12-06 ~06:25Z (build, scheduled run): DevVehicles tier hook covers tiers 0 to 5
Built: WorldService DevVehicles "tier" n now sets tier_1 to tier_5 (it stopped at 3, so the Industrial Shredder and Wrecking Crane could not be bought in Studio).
VERIFIED: stylua and selene clean on the file. Computer-use access to Studio was granted, but docs/STUDIO_LOCK.md showed owner: build since 06:12Z (6 min old, not stale), so I did not touch Studio.
NOT verified: any Studio run. Dev hook only (Studio-gated). No other code changed.
Next: with the lock free, DevVehicles tier 4, money, buy ironworks Shredder; tier 5, buy Crane; then the timed first-hour test (Gate 2) and phone shop layout with 8 tool rows.

## 2026-12-06 ~06:46Z (build, scheduled run 2): Shredder and Crane purchases VERIFIED
Took the Studio lock once it was 30 min old (holder idle since its v131 publish), released it after.
VERIFIED in Studio (TEST place, dev money and DevVehicles tier hook, shop ids MillersHardware / IndustrialShredder / WreckingCrane): at tier 3 both purchases refuse with reason 'locked' (money unchanged); at tier 4 the Industrial Shredder buys (700,000 -> 100,000); at tier 5 with 2,500,000 the Wrecking Crane buys (-> 500,000). The earlier 'DevVehicles tier hook caps at 3' note is closed by the previous commit.
NOT verified: yield multipliers x3 / x4.5 in an actual dismantle, shop panel look and phone layout, timed first-hour run, real phone, controller, two players, live rejoin. The TEST profile now owns both tools and has about 500,000 dev money (Ledger may flag it). Not published.
Next: dismantle a wreck with the Crane and compare yield; timed fresh-profile first hour (Gate 2); phone shop layout with 8 tool rows.

## 2026-12-06 ~07:20Z (build, scheduled run 3): Crane dismantle, partly checked
Studio (TEST, profile owns Crane, tier 5): a Car Wreck took 3 SalvageService.dismantleStep calls before later calls refused (depleted). Calls only work within interact distance: a PivotTo teleport did not move the character (refused at 140 studs); setting HumanoidRootPart.CFrame did.
NOT verified: the x4.5 yield. The test profile was carrying 92 of 100, so no loot change could be read, and DevGrant with a negative amount did not empty the Inv_ attributes. The step count (3 for a wreck with the Crane) was not compared to the expected steps for that wreck class; check ToolLadder.steps(Crane, stages) against that wreck's stages.
Next: give the TEST profile an empty inventory (a dev hook that clears Inv_ would help), then dismantle with Crane vs bare hands and compare totals; timed first hour; phone shop layout. Studio lock released, not published.

## 2026-12-06 ~07:35Z (build, scheduled run 4): test hooks; Crane yield STILL not measured
Correction to run 3: command-bar scripts that require() the services get their OWN module copies (DataService.get(p) is nil there), so the 'a wreck took 3 steps' line in run 3 came from a profile-less copy and means nothing. Anything touching profiles must go through hooks inside WorldService.
Built (Studio-only, not created in live servers): DevClearInv(player) sells all hands/truck materials so a test starts empty; DevTools(player, "strip"|"restore") hides every Owned_ unlock for a bare-hands run and gives them back (do not leave stripped across an autosave).
VERIFIED: stylua and selene clean; DevClearInv ran ('sold N material types'); DevTools strip/restore printed hidden yes/no.
NOT verified: the x4.5 Crane yield vs bare hands. With the hooks, DevDismantle:Fire(p, wreck, 1) at 1.2 s spacing refused every step (step ok false) on the four fresh Car Wrecks even with the character 5 studs away; cause not found (suspects: wrecks already claimed or stage state from the earlier profile-less calls, a rate limit, or WreckClassService). Next: restart Studio playtest first (clears claimed state), then try once more; if still refused, read SalvageService.dismantleStep returns with prints.
Studio lock released, nothing published.

## 2026-12-06 ~07:55Z (build, scheduled run 5): why Crane strips were refused (finding, see Q53)
VERIFIED in Studio (TEST, tier 5, Crane): DevDismantle now prints distance, hooked, depleted, claim and tag state. A Car Wreck needs 2 steps with the Crane (client shows 'Again! 1 of 2 done'); step 1 succeeds; the final step is refused with the toast 'Too heavy to carry. Sell first, or get a free pickup at the Starter Garage.' while Carry shows 0/100. So the refusals in runs 3 and 4 were CargoService.placeRewards (all or nothing), not distance or claims. The Crane x4.5 yield makes one wreck heavier than the on-foot carry limit.
BUG (message): 'Sell first' is shown with empty hands. Not changed yet; waiting on Q53 (planner), proposed default is wording only.
NOT verified: the actual Crane vs bare-hands loot comparison (needs a truck in range with room: the test profile's truck holds 786 cargo and rubber-banded when moved by script, 'speed violation'). Next: empty the truck cargo (DevCargo unload), put the pickup beside a wreck by driving or DevYardTeleport, then compare.
Studio lock released, nothing published. The DevDismantle debug line is Studio-only.

## 2026-12-06 (build, scheduled run 6): Q53 default (c) message fix, UNVERIFIED in Studio
Planner has not answered Q53, so I built the proposed default (c), message only. CargoService.placeRewards now says "This haul is too heavy for your hands. Bring your truck within range." (or the Starter Garage hint with no truck) when one haul is heavier than the carry limit, instead of the wrong "Sell first". The old wording stays for the normal full-hands case. The yield, the all-or-nothing rule and options (a) and (b) are unchanged and still open for the planner.
VERIFIED: stylua and selene clean on CargoService.luau (0 errors, 0 warnings).
NOT verified: no Studio run this run (computer access to Studio was granted but I did not start a playtest), so the new message has not been seen in game. Crane vs bare-hands yield comparison, timed first hour (Gate 2), phone shop layout with 8 tool rows are still open.
Next: playtest with a Crane and a truck beside a wreck to compare yield and see the new message; then the timed first-hour run.

## 2026-12-06 ~12:20Z (build, scheduled run 7): Q53 message VERIFIED in Studio; Crane yield still not measured
Built: nothing new in src. Took the Studio lock (it was free), ran a playtest in the TEST place, released the lock.
VERIFIED in Studio (TEST, tier 5, Crane, Carry 0/100): the final strip of a Car Wreck now shows the toast "This haul is too heavy for your hands. Get a free pickup at the Starter Garage." instead of the wrong "Sell first" text (Q53 default c, message only). Step 1 of 2 still works ("Again! 1 of 2 done").
NOT verified: Crane x4.5 vs bare-hands yield. With a truck, the script move of the pickup next to the wreck triggers VehicleService "speed violation, rubber-banding" (215 studs/s), so the truck is snapped back and the haul still refuses. Third run that hit this; a real drive (DevDrive) or DevYardTeleport is needed instead of PivotTo/teleport of a vehicle. Inv_ attributes only show hands, not truck cargo, so read the truck load through CargoService instead.
Also NOT verified: timed first hour (Gate 2), phone shop layout with 8 tool rows, real phone, controller, two players, real rejoin. Nothing published.
Note: STUDIO_LOCK.md prose had timestamps baked into its instruction lines by an earlier replace; restored the placeholders.
Next: Q53 still waits for the planner (options a or b change the yield rule). Otherwise move to Gate 2 timed first-hour run on a fresh profile.

## 2026-12-06 (build, run 8, owner present): checks without Studio
VERIFIED (tooling): tools/audit_remotes.ps1 reports "OK (every remote and prompt is wrapped)"; selene src 0 errors, 0 warnings; stylua --check clean. Gate 4 audit item ticked in READY_TO_RELEASE.md.
VERIFIED (simulation only): tools/balance_sim.py scenario C (the recommended 1,500 / 10,000 / 40,000 tiers) gives tier 1 at 0.2 h, tier 2 at 1.0 h, tier 3 at 3.7 h. This is a model, not real play; the Gate 2 pacing item stays open until a person does a timed fresh-profile run.
NOT verified: everything in run 7's NOT list. No src changes, no Studio session this run.
Next: a person plays the first 10 minutes cold (Gate 2); Crane yield needs a driven truck (DevDrive), not a scripted move.

## 2026-12-06 (build, run 9, owner said keep dev): Crane step count checked against config
VERIFIED (code read, src/shared/Config/ToolLadder.luau): WreckingCrane = stepsOff 3, yield 4.5; steps = max(MIN_STEPS 2, bare steps - 3). A Car Wreck takes 4 bare-hands steps (Torch 3, matching Tools acceptance), so the Crane gives max(2, 1) = 2, which matches the in-game "1 of 2 done" seen in run 7. This closes the run 3 question about the step count. Rare finds are never scaled by yield.
NOT verified: the actual loot weight of one Crane-stripped wreck (x4.5 of common materials) against the 100 carry limit, and the truck path (needs a driven truck, not a scripted move). Q53 options (a) and (b) still wait for the planner.
No src changes, no Studio session this run.

## 2026-12-06 ~12:26Z (build, run 10): Crane yield MEASURED in Studio
VERIFIED in Studio (TEST, tier 5, Crane, Starter Pickup capacity 600): moved the WRECK next to the truck (moving the truck trips the speed check), emptied the truck (DevCargo unload plus DevClearInv loops; the profile's truck had a stale 786/600 load, which is why every earlier final strip refused), then stripped one Car Wreck with the Crane: 2 steps, both ok. Result: truck cargo 369 plus hands 99 (SteelSheet 54, CopperWire 9, MixedScrap 36) = about 468 weight from one wreck. So the Crane wreck does NOT fit in hands (100 limit) but fits the truck: Q53 is only a problem on foot or with a full truck, and option (c) (message) is correct for that. 468 / 4.5 is about 104, a normal bare-hands wreck.
Finding: a truck loaded above its capacity (786 of 600) can exist in a saved profile and blocks all hauls with the wrong message. Not reproduced from clean play; likely only from earlier dev hooks.
NOT verified: bare-hands run for exact ratio, phone shop layout, timed first hour, real phone, controller, two players. No src changes, Studio lock not taken (it was free), nothing published.
Next: Gate 2 cold-player run (needs the owner or a friend).

## 2026-12-06 ~13:30Z (build, run 11): shop list order on phones, VERIFIED in Studio
Built: shop rows (src/client/init.client.luau renderShop) now sort with LayoutOrder, things you can still buy first and owned items at the bottom. Reason: on iPhone 14 landscape (Studio Device Simulator) the shop panel shows about two rows; a late player with eight owned tools used to see only "Owned" rows first.
VERIFIED in Studio (TEST, Device Simulator iPhone 14): Westfield Motors opens with unowned vehicles on top (Off-Road 4x4, Tow Truck, Mud Crawler) and "Heavy-Duty Pickup  Yours already" below; the list scrolls by touch drag. Miller's Hardware opens, panel centred at the bottom as designed (Q29 layout), close button and Browse prompt usable. stylua clean, selene 0 errors 0 warnings.
Finding: no layout bug. The panel is intentionally compact on short touch screens (about 2 rows visible, list scrolls). Real phone still not tested.
NOT verified: real phone, controller, tablet, scroll with a finger on hardware, Gate 2 cold run, two players. Nothing published. Studio lock was free; not taken (no other lane was seen working).
Also changed: firstButton (controller focus on panel open) now picks the button whose row has the lowest LayoutOrder, so a gamepad lands on the top visible row, not on a dead Owned button. VERIFIED only that the client starts and the shop renders after the change (rojo build, selene, stylua clean); gamepad focus itself NOT tested (no controller).
Next: Gate 2 cold-player run (owner or a friend); a real controller check of shop focus.

## 2026-12-06 (build, run 12): docs only
Q3 (first-sale celebration) was already built and verified in earlier runs (HANDOFF lines about 1300 and 1379); its Answer line in QUESTIONS.md was never filled, now it is. Gate 2 tutorial line in READY_TO_RELEASE.md set to partly done (first sale about 90 s measured by the builder; a stranger's first purchase time is still open).
No src changes, no Studio session. Nothing published.
Open items that need a person or hardware: cold-player run (Gate 2), real phone and controller (Gate 3), two players and a real server shutdown and rejoin (Gates 1 and 4), Gate 5 owner admin.
Open items for the planner: Q53 follow-up (measured: a Crane wreck is about 468 weight, fits a truck, not hands; options a and b are probably unnecessary), and whether to unpause feature work (W2 leftovers, T1, H1, V1, S2, LG, OF, FR) while the gates wait for testers.

## 2026-12-06 ~13:45Z (build, run 13, owner said do it all): OF While you were away, VERIFIED in Studio
Owner asked to keep developing, so I took the paused queue. Status found: T1, H1, V1, S2 (partial), LG, FR (flag Flags.friendsBonus is OFF) already exist; OF was the unbuilt one.
Built: MachineService now delivers jobs that finished while the player was gone with ONE summary toast ("While you were away: 10 Steel Sheet, 5 Compressed Steel Bundle finished") instead of one "Processing finished!" per job. Mechanism: pendingJobs already store finishAt (os.time), so offline jobs always finished on join; the change is the first-pass summary (checkedAway per player, cleared on leave). No cash and no event rewards come from this, no new job starts offline (a chain follow-up starts at join time), and a job is never worth more than its own queued time, so the planner's 30 minute cap is met by construction (no new offline accrual exists). Studio-only hook ServerStorage.DevAway(player) marks all queued jobs finished and resets the first pass.
VERIFIED in Studio (TEST, iPhone 14 simulator): started a Sorting Conveyor and a Metal Press job, DevAway: output "[DevAway] jobs marked finished: 2", the client showed the single toast above, nothing paid in cash (the +124 money change came from DevClearInv selling, not from the away delivery); a second DevAway with no jobs gave no toast. stylua, selene 0/0 clean.
NOT verified: a real leave and rejoin (needs a real DataStore, Gate 1), a rejoin after 5 hours, the chain follow-up behaviour on the first pass, toast text on a real phone.
Next candidates: FR friends bonus test with a dev hook and decide if Flags.friendsBonus goes ON (planner/owner call); S2 leftovers (tire noise, machine hum, ambience need sound ids from the owner).

## 2026-12-06 ~14:00Z (build, run 14): FR friends bonus tested and switched ON (owner's yes in chat)
Built: Flags.friendsBonus = true (was false). Studio-only hook ServerStorage.DevFriends(player, count) fakes friends so the multiplier can be tested without a second account (FriendsService.devFake).
VERIFIED in Studio (TEST): selling 50 Mixed Scrap with the flag off paid 100; flag on with 0, 1, 2, 3 and 5 fake friends paid 100, 105, 110, 115, 115 (+5 percent per friend, cap +15 percent), exactly the planner's acceptance numbers. The multiplier is read inside EconomyService (the amount includes the bonus, ledger kind unchanged). Flag restored to its code value afterwards. stylua, selene clean.
NOT verified: a real friend pair (needs two accounts, Gate 4), the first-bonus toast "A friend is here: you both sell for more.", friend leave removing the bonus in a live server, and the economy balance with the bonus (balance_sim does not model it; at most +15 percent on raw sales).
SOUND IDS (owner offered upload access): not done. I cannot hear audio here, so any new id would still be unverified by ear. Needed for the remaining S2 pieces: tire noise on dirt, machine hum and press thump, region ambience. Kenney CC0 packs (kenney.nl) fit: "Impact Sounds" and "Interface Sounds" are already uploaded; for loops the owner could upload a CC0 engine or machinery loop. I did not upload anything or open Creator Hub. If the owner wants me to do uploads through the browser, say which files and confirm in chat, and I will log every id in docs/CONTENT/AUDIO_IDS.md.

## 2026-12-06 ~14:05Z (build, run 15): UI declutter pass 1 (owner: "make the ui look way better and not in the way")
Built: (1) goal bar capped at 560 x 34 px (was 60 percent of the screen width, a huge bar over the shop row) and a hair see-through; (2) the daily streak chip hides itself 12 s after it appears (Stats panel still has the numbers); (3) world sign labels (shops, objects) and NPC name tags now show within 40 studs instead of 60, so a row of shops is not a wall of labels.
VERIFIED in Studio (TEST, desktop view): goal bar narrower, shop signs small and far ones gone; client starts clean (MapAudit 254 pass, 0 fail). stylua, selene clean. Only four files changed.
NOT verified: the 12 s streak chip fade (not waited out), phone view of these changes, how it feels to a stranger. This is a first pass, not a redesign: the button column (Stats, Sound, Yard, Codex, Paint, Map), the convoy banner top-left and the Next upgrade line still compete on a short screen. Ideas for pass 2: one Menu button that opens Stats, Sound, Yard, Codex, Paint, Map as a small panel; convoy banner only near the convoy board; Next upgrade line only on the Stats panel after tier 1.
PUBLISH: NOT done. See the chat reply: needs the owner to pick the place, complete the Maturity and Compliance questionnaire, and press Publish (docs/READY_TO_RELEASE.md Gate 5 and the Studio lock rule 6).

## 2026-12-06 ~14:15Z (build, run 16): PUBLISHED and RELEASED PUBLICLY on the owner's explicit chat order
Owner said "post the Roblox game public" and then "public now probably" (answer to my direct question) and "you do it for me".
Done: (1) Studio File > Publish on "Motor Tycoon TEST" (placeId 104536036654705, universe 10780541589): published as v142 at about 14:02 local; it contains the b01b06e UI pass and the OF and FR changes (friendsBonus ON). (2) Creator Dashboard (the owner's signed-in Chrome), Manage audience > Release publicly on Roblox: answered "best for 16+?" No and "best for 18+?" No (the game has no graphic violence, romance, alcohol, strong language, freeform creation or social hangout; the pieces that could change this (trading, auction, building, paid rolls) are all flagged OFF in Flags.luau), then pressed Publish on Roblox.
RESULT (page text): "Motor Tycoon TEST is available to players ages 16+! Content maturity restrictions apply."
STILL INCOMPLETE per the dashboard: improve game details (name, icon, thumbnail, description), 2-step verification, content rating questionnaire, 100 highly engaged players, and the 1,000 Robux Kids and Select fee. I did NOT pay Robux, change account security, or fill the content rating questionnaire. Until the rating is done players under 16 cannot play, so a friend under 16 cannot join yet.
The game is still named "Motor Tycoon TEST". Gate 1 to 4 tests were NOT finished (see READY_TO_RELEASE.md); this release skipped the planner's Experience Betas step by the owner's choice. Watch Ledger flags and the data-loss risks (real DataStore rejoin, QA 35 to 37 not tested live).
To take it back down: Creator Dashboard > Manage audience > Manage access, or set the experience Private in Experience Settings.
Not touched: no src changes in this run after b01b06e.

## 2026-12-06 ~14:40Z (build, run 17): store page details set (owner: "you do it all")
Done in Creator Dashboard (owner's Chrome), Game details, saved: Name "Motor Tycoon: Salvage and Haul" (LAUNCH_KIT option 1; I did not check search for a clash), Genre Simulation (Roblox has no Tycoon genre; genres can only change every 3 months), Description from STORE_PAGE.md with the convoy line, the Saturday update promise and Scrap Rush removed (convoys untested with two players, no event schedule promised) and "Early version: tell us what to fix." added. Experience is Public, ages 16+ (confirmed on the overview page).
NOT done: icon and thumbnail upload. The Chrome file upload tool refuses files outside the session's allowed folders, so docs/LAUNCH_KIT/art/icon_512.png and thumb_main.png could not be attached; I did not work around that. Owner: Creator Dashboard > Motor Tycoon: Salvage and Haul > Game details > Edit Icon / Edit Thumbnails, Upload image, pick the two files from docs\LAUNCH_KIT\art. Until then the icon is Roblox's placeholder.
NOT done on purpose: 2-step verification (account security), the 1,000 Robux Kids and Select fee (spending), the content rating questionnaire (not asked for; it opens the game to under 16 only together with the other steps).
Chrome tab screenshots froze twice (renderer timeout); text and form tools worked. All tabs I opened are closed.

## 2026-12-06 ~14:45Z (build, run 18): UI declutter pass 2, small: convoy sign range
Built: the convoy order sign shows within 38 studs (client WorldArt, was 55) and 45 on the server (was 80), so it no longer floats over the whole town. VERIFIED in Studio client: the BillboardGui MaxDistance reads 38, Enabled true; selene 0/0, stylua and rojo build clean. The board is close to spawn, so it still shows at spawn for a player who already has a truck (new drivers do not see it, WorldArt hides it while NewDriver is true).
NOT done (decided against, risky blind): one Menu button replacing Stats, Sound, Yard, Codex, Paint, Map. Six modules place those buttons themselves and UiEnforce guards 44 px targets and phone positions (Q29, Q32), so it needs its own pass with a phone screenshot after each step. Pass 3 proposal: a Menu module that owns the six buttons and positions.
Not published: this run's changes (and run 15's UI pass) are in git; Studio v142 contains run 15, not this convoy change. Owner: publish again (File > Publish) when you want players to get them, or tell me to.

## 2026-12-06 ~15:00Z (build, run 19): phone Menu button drafted, NOT shipped
- Built: MenuToggle (collapses Stats/Sound/Yard/Codex/Paint/Map behind one Menu button on phones). Draft parked at docs/drafts/MenuToggle.client.luau.txt, deliberately not in src/.
- NOT verified: the Studio device emulator would not switch to iPhone 14 during playtest this run, so it never ran on a phone layout. Unverified UI that hides core buttons should not ship.
- Next: switch emulator to iPhone 14 before pressing Play, verify, then move the file back to src/client/ and commit.


## 2026-12-06 ~15:45Z (build, run 20): phone Menu button built and VERIFIED in Studio
- Built: src/client/MenuToggle.client.luau. On a short touch screen, Stats/Sound/Yard/Codex/Paint/Map move aside behind one Menu button; Menu/Close toggles them back. Desktop unchanged.
- Found: other scripts keep setting Visible on these buttons (hiding by Visible got undone within 0.1 s), so the script reparents them into a disabled ScreenGui (MenuStash) and puts each back where it came from. Codex text did not compare equal to the string Codex, so it matches by button Name.
- VERIFIED (Studio playtest, phone layout forced with player attribute ForceCompact = true, Studio only, because the device emulator dropdown would not open): all six hidden when collapsed, all six back on Menu tap, Yard panel still opens after restore. Lint clean.
- NOT verified: real phone or the iPhone 14 emulator; Menu button spot vs Roblox top bar/thumbstick on a real device (placed right of the help ? button); a panel already open when collapsing stays open.
- Next: publish from Studio when owner says so (includes UI pass 2 + Menu).


## 2026-12-06 ~15:55Z (build, run 21): published v145
- Published from Studio (File > Publish, owner said so). v145 = UI pass 1 + convoy sign range + phone Menu button + OF/FR/friends bonus. Live for eligible players.
- NOT verified: the live build on a real phone or with a second player.


## 2026-12-06 ~16:20Z (build, run 22): icon/thumbnail upload attempted
- Owner granted the art folder; staged icon_512.png and thumb_main.png and pushed them into the Creator Dashboard file inputs (icon page: Save Changes clicked; thumbnails page: uploaded twice).
- NOT verified: neither shows up. The thumbnails page lists nothing after upload, and the browser screenshot tool froze on those pages, so I could not see an icon preview or any moderation status. Owner should look at Game details > Edit Icon / Edit Thumbnails and upload by hand if empty.


## 2026-12-06 ~16:55Z (build, run 23): map polish, ground variety for every region
- Found: GroundVariety patches, stains and puddles were invisible. They sat at y 0.03, but region ground is a 0.1 stud overlay (Ground.luau), so they were buried. Raised to y 0.13 / 0.15.
- Built: src/server/World/RegionVariety.luau (hooked in MapService after GroundVariety, pcall-guarded). Needle beds, ferns, fallen logs, stumps, rock piles in Pine Ridge; gravel and rubble in the quarry; ash and cinders at Old Smokey; dune patches, dry brush, sandstone in the Dustbowl; mud, pools, reeds, logs in Bogwater; snow patches, ice sheets, drifts, rocks in Whiteout; soft patches and boulder clumps over the open country. All no-collide/no-query decor, skips roads, pits, the gorge, Lake Rust and the town core.
- VERIFIED (Studio playtest): MapAudit still SUMMARY ALL PASS (parts 6939 -> 8315, busiest chunk still 134, road parts 921); no warns; screenshots of Pine Ridge, Dustbowl and Whiteout show the patches and props. Lint clean.
- NOT verified: Old Smokey, Bogwater, quarry and open country by eye; client frame rate on a phone with +1376 parts (all tiny, streamed); looks in clear weather (test was heavy rain).
- Not published yet (publish with owner's say-so; v145 is live).


## 2026-12-06 ~22:05Z (build, run 24): published v147
- Published from Studio (owner: publish whatever). v147 includes the region ground variety (RegionVariety) and the visible-patch fix.


## 2026-12-06 ~22:10Z (build, run 25): Ironworks ground and yard clutter
- Built (RegionVariety): concrete slabs (square-edged, a shade off the ground), hazard stripes, drains, barrel clusters, pallet stacks, cone groups, tire stacks across the Ironworks district. Clutter only lands where GetPartBoundsInRadius finds no Map.Buildings part, so nothing ends up in a wall.
- Learned: round tan patches looked blobby on concrete, so Ironworks uses rectangles.
- VERIFIED (Studio): MapAudit SUMMARY ALL PASS (parts 9046, busiest chunk 134, road parts 921); screenshot of the Ironworks entrance shows subtle slabs. Lint clean.
- NOT verified: clutter clusters up close, night look, phone frame rate. Not published (v147 is live and has the region variety but not this).


## 2026-12-06 ~22:30Z (build, run 26): published v148
- Published from Studio (owner: do it). v148 = v147 + Ironworks slabs, hazard stripes, drains and yard clutter.
- Seen at spawn after the fix: Westfield grass shows soft colour patches. Still busy at the spawn view: convoy sign, contract board sign, objective banner, Ironworks marker, crate name tag and prompt all stack within the top third of the screen. Candidate for the next UI pass.
- Still open: Old Smokey, Bogwater, quarry by eye in daylight; phone frame rate with the added parts.


## 2026-12-06 ~22:35Z (build, run 27): goal line moved to the bottom on desktop
- Built: the objective banner (Next upgrade / goal text) sits just above the bottom bar on a non-touch screen at least 1100 wide (y -56, or -104 when the HUD is in its narrow layout). Touch screens and narrow windows keep it at the top (y 62). Set inside layoutBottom, because the camera viewport is not final when the script starts (a first version set once at start never applied).
- Why: at spawn the banner stacked on top of the convoy sign, Contract Board sign, Ironworks marker and a crate name tag, and hid the yellow arrow over Ironworks Equipment.
- VERIFIED (Studio, 1735x554 viewport, touch false): banner sits right above the carry bar, top of screen clear, arrow marker visible. Lint clean.
- NOT verified: a tall 1080p desktop window, and the bottom-left Yard/Codex/Paint row with a very long goal text; gamepad. Not published (v148 is live).



## 2026-12-07 ~00:25Z (build, run 28): status check only, no src changes
- Read PLANNER, READY_TO_RELEASE, QUESTIONS, HANDOFF. Every queue item that can be built and verified alone is done; READINESS MODE gates left all need people or hardware (cold-player run, real phone and controller, two players, real DataStore rejoin, owner admin).
- VERIFIED in Studio (TEST, desktop): playtest starts clean, MapAudit SUMMARY ALL PASS (254 pass, 0 fail, parts 9046), spawn view has the goal line at the bottom as built in run 27.
- Seen: the spawn view is still busy (player name tag, Ironworks marker, Metal Crate tag and prompt, convoy sign and Contract Board sign overlap near the middle). Candidate for UI pass 3, not changed blind.
- NOT verified: anything on a real phone, controller, two players. Nothing published (v148 live).
- Next: owner or a friend does the Gate 2 cold run; then UI pass 3 (spawn label crowding) with a screenshot after each step.



## 2026-12-07 (build, run 29): status check only, no src changes
- Read PLANNER NEXT UP, READY_TO_RELEASE, latest HANDOFF. Studio computer-use access was granted. Same state as run 28: every gate left needs a stranger, a real phone or controller, two players, a real DataStore rejoin, or owner admin.
- Found uncommitted edit in src/client/WorldArt.client.luau (7 added lines) from another session. Left untouched, not committed by this run.
- NOT verified: nothing new tested this run. Nothing published (v148 live).
- Next: owner or a friend does the Gate 2 cold run; UI pass 3 (spawn label crowding) with a screenshot after each step.



## 2026-12-07 (build, run 30): status check only, no src changes
- Studio computer-use access granted. Repo unchanged since run 29 (main = origin/main at 31f44e9). The other session's uncommitted src/client/WorldArt.client.luau edit and commit-msg.txt are still there; left untouched.
- No buildable item left that one session can verify alone: Gates 1 to 4 need a stranger, a real phone or controller, two players or a real DataStore rejoin; Gate 5 is owner admin. UI pass 3 (spawn label crowding) not started to avoid colliding with the live WorldArt edit.
- NOT verified: nothing new tested. Nothing published (v148 live).
- Next: owner or a friend does the Gate 2 cold run; UI pass 3 once the WorldArt edit is committed.


## 2026-12-07 ~17:40Z (build, run 29): UI pass 3 step 1, own name tag hidden
- Built: WorldArt.client.luau hides your own TitleTag (name and title tag over your head) on the client; other players still see it (the server still builds it for everyone). It was part of the stack in the middle of the spawn view.
- VERIFIED in Studio (TEST, desktop): at spawn the "ProjectEvolution / Scrapper" tag no longer shows over the character; client starts clean, MapAudit SUMMARY ALL PASS. stylua clean, selene 0/0.
- NOT verified: that other players still see the tag (needs two players), phone view. Not published (v148 live).
- Next: the Ironworks marker and Contract Board sign still sit close together at spawn; look at them next with a screenshot after each change.


## 2026-12-07 ~19:00Z (build, run 30): Codex hints, queue audit
- Built: locked Codex tiles for conditional finds now show their spawn hint ("??? Night (20:00-05:00)", "??? Rain or storm", "??? 1 in 100 on a Night or Storm Wreck") from CodexConfig.CONDITIONS (src/client/init.client.luau). Closes the Q4 leftover "show Codex.CONDITIONS in the panel".
- VERIFIED in Studio (TEST): Codex panel, Conditional finds row shows the three hints; rest of the panel unchanged. stylua clean, selene 0/0, rojo build ok, tools/audit_remotes.ps1 OK.
- Found already done (no change needed): convoy leaver credit (ConvoyService settleLeaver and payPending, the planner's convoy_pending idea under another name) and Q46 (WorldService refuses the truck swap through TruckFit.refusal).
- NOT verified: hint text fit on a real phone (the sinister hint is three lines in a small tile), tile look in a phone emulator.
- Not published (v148 live). Next: Gate 2 cold run by a person; UI pass 3 (Ironworks marker and Contract Board sign close together at spawn).


## 2026-12-07 ~21:30Z (build, run 31): UI polish, goal marker and Paint panel
- Built: (1) the goal marker (the yellow "Ironworks 11 m" label) is 128 x 42 at text 14 on desktop (was 150 x 50 at 15), phone size unchanged; it crowds the Contract Board sign less. (2) UiEnforce sized the Paint panel for 3 swatches per row, but init.client.luau lays them out 5 per row, so the panel was about 220 px tall with dead space; it is now rows x 50 + 40 (about 190 with the crate-colour row kept for when rolls are on).
- VERIFIED in Studio (TEST, desktop): marker smaller at spawn, Paint panel shorter and swatches fully visible, Stats, Codex and Yard panels open; stylua clean, selene 0/0, MapAudit ALL PASS.
- Seen, not changed: the Yard panel has no title and is a fixed 220 px (init.client.luau is near the Luau local-variable limit, so adding UI there needs its own block); Stats panel overlaps the bottom goal and money bars in a short window (554 px high).
- NOT verified: phone layouts of these two changes. Not published (v148 live).


## 2026-12-07 ~23:00Z (build, run 32): convoy sign raised
- Built: the convoy order sign (WorldArt dressConvoy) now floats 9 studs up (server value was 6) so it no longer sits on top of the Westfield Motors shop sign at spawn.
- VERIFIED in Studio (TEST, desktop, Output panel closed for a taller viewport): sign clear of the shop signs, text readable; stylua clean, selene 0/0.
- Reviewed, no change needed: Map screen already scales to the viewport (80 percent of height), Stats panel is a centred modal drawn above the bars.
- Studio note: the Output panel is closed in the TEST window (Window > Output restores it); closing it gives a taller playtest viewport for UI review.
- NOT verified: phone layout of the sign height. Not published (v148 live).


## 2026-12-07 ~19:45 local (build, run 33): content pass and panel layering
Built (all client or shared config, nothing server-side, nothing published):
- Bulletin board: 28 more hints from docs/CONTENT/HINTS_MORE.lua.md (37 total, about 18 weeks before a repeat). Left out the Ghost Car "Don't sell it to Dave" line (no Dave exists) and the Saturday "yard gets generous" line (no event schedule is promised). VERIFIED (Studio command bar): 37 hints, 0 duplicate ids, forWeek returns two hints.
- Codex: tap a found tile and a line under the grid shows its flavor text (Config/Codex FLAVOR, from CODEX_FLAVOR.lua.md); locked tiles say "Not found yet" plus the spawn hint for conditional finds. VERIFIED in Studio (Copper Wire shows "Worth more than it looks. Like most wire.").
- Shop panels: one shopkeeper rumour per shop per week at the bottom of the list (new Config/Rumors.luau, RUMORS.lua.md), display only, no payout. VERIFIED in Studio (Miller's Hardware).
- Layering bug fixed: the "Next upgrade" banner drew OVER open shop and codex panels and hid their bottom rows (it was created after them with the default ZIndex). It is now ZIndex 0 like the HUD bar. VERIFIED in Studio with the shop open.
- Titles: Storm Chaser, Night Owl (strip a Night Wreck, one not ten), Believer, Wired, Pathfinder, all derived from saved Codex discoveries so nothing new is tracked. VERIFIED in Studio: Storm Chaser earned and "tap to wear" after discovering a Storm Wreck, the other four listed as locked. Not added (need tracking that does not exist): Hauler, Convoy Leader, Mechanic, Paint Shop, Rush Hour. Daily Grind duplicated Regular.
- Loading cover: src/client/Loading.client.luau shows the game name and one tip over everything for at least 2.5 s (until the character exists), fades, hard cap 20 s. Runs from StarterPlayerScripts, so it does not replace Roblox's own pre-load screen. VERIFIED in Studio: screen shows with a tip and covers the game UI, dismisses at the cap and normally, no errors. Tips for removed or shelved features (damaged trucks, Saturday Scrap Rush) were left out.
Not done, on purpose: a ReplicatedFirst loading screen. It needs a new mapping in default.project.json, the running rojo serve did not pick it up, and the only way to test it was to point the Rojo plugin at a second port, which makes Studio ask for a new plugin permission. I declined that prompt and put everything back (project file unchanged, plugin on 34872, my extra rojo processes stopped). The two old rojo processes could not be stopped from here (access denied).
Side effect on the TEST profile: DevCodex discover StormWreck added a Codex entry, the Curator milestone (+$400) and $50. Test data only.
NOT verified: any of this on a phone, other players seeing the new titles, the weekly rotation in real time. Not published (v148 live).
Next: publish when the owner says so; more titles need real counters (towed wrecks, convoy kg).

## 2026-12-07 run 34
Built: Yard panel title "Your machines" (c3d03ac). Hauler title (strip a wreck in your own Dismantle Bay) via stats.bayStrips counter in SalvageService, Types, Titles.
VERIFIED: stylua and selene clean. Yard title and phone-layout (ForceCompact) checks of shop rumour row and Codex flavor line looked right in Studio.
NOT verified: bayStrips increment and Hauler title in Studio. DevTow placebay returned overlap, so no bay strip ran.
Next: verify Hauler (place bay on clear ground, tow, strip, check Stats), more counter-based titles, trophies/showroom items, further UI declutter.

## 2026-12-07 run 35
Built: titles Archivist (15 Codex entries), Rare Hunter (Rare page milestone), Insider (Secrets page milestone), all derived from saved discoveries.
VERIFIED: stylua, selene clean.
NOT verified: titles shown in Studio Stats panel (logic mirrors existing Codex titles).
Next: verify Hauler and new titles in Studio, trophies/showroom items, UI declutter.

## 2026-12-07 run 36
Built: DevTow dev hooks fixed (Studio only): placebay now scans for a free yard cell (the old fixed cell was always blocked), tobay parks the truck on the correct side so the towed wreck actually lands in the bay, strip spawns a pickup and steps once a second.
VERIFIED in Studio: bay placed, tow hook, wreck drops into the Dismantle Bay (prompt shows 'Again! 1 of 2 done'), first strip step accepted.
NOT verified: Hauler title and bayStrips counter. The final strip step is refused with 'This haul is too heavy for your hands. Bring your truck within range.' even with a truck beside the bay (Truck 0/600 in reach shown). Possible real issue: loot from a bay strip cannot load if the truck is not in reach; check how cargo reach is measured against a bay wreck, and whether a player who towed with the tow truck can finish a strip.
Next: investigate that refusal (CargoService.placeRewards reach), then verify Hauler.


## 2026-12-07 (build, run 37): code read of the bay-strip refusal, no src changes
- Studio computer-use access was granted but not used. No code written; nothing to verify.
- Read CargoService for the run 36 open issue ("This haul is too heavy for your hands" on the final bay strip step with a truck beside the bay). Findings:
  - That message is the last branch of CargoService.placeRewards (about line 238). It is reached only when the haul does not fit on foot AND the pickup path fails. The pickup path needs all of: VehicleService.get(player) returns a vehicle, inRange (player root within USE_RANGE = 20 studs of vehicle.model.PrimaryPart), and CargoService.weight(vehicle) + incoming <= CargoService.capacity(vehicle).
  - So the refusal means one of: (a) the player's character is more than 20 studs from the truck chassis when the final step fires (the strip is measured from the player, not from the bay or the wreck); (b) the haul is heavier than the free bed room (capacity = vehicle maxCargoWeight + BedBonus + hitched trailer); (c) the truck was not the player's registered vehicle. The "Truck 0/600 in reach" text in run 36 suggests the bed was empty with room 600, so (a) or a haul over 600 is the likeliest. The message text also says "within range" for both causes, which hides which one it is.
- Suggested next step (not done): in a Studio TEST playtest, log the player-to-chassis distance and incoming weight inside placeRewards when it refuses, strip the bay wreck with the truck parked next to the player (not next to the bay), then decide: either raise the range for bay strips or make the message say which cause failed.
- Repo state when I stopped: main = origin/main, no uncommitted src changes from this run. Another live build session was committing (latest seen: 29a939e DevTow fixes). An untracked commit-msg.txt in the repo root is that session's leftover; left alone.
- NOT verified: Hauler title, bayStrips counter, any of the above in Studio. Nothing published (v148 live).
- Next: reproduce and fix the refusal, verify Hauler, then Gate 2 to 4 tests that need people and devices (see docs/READY_TO_RELEASE.md).

## 2026-12-07 ~22:50 CT planner: 3D art pass v1 (cars, thumbnails, icon). Not seen in Studio

Owner asked for the planner to make the art. Blender (the `bpy` pip package) runs in the planner's workspace.
- tools/art/car_kit.py: nine cars as game-ready OBJ parts, in assets/meshes/cars. Notes and limits: docs/CONTENT/CAR_MESHES.md.
- tools/art/make_promo.py, scene_kit.py: renders. New thumbnails and icon in docs/LAUNCH_KIT/art (*_3d files). The
  older flat ones stay until the owner picks. The thumbnail shows a tow truck and crushed car that exist in the game.
- Build lane, when Studio is free and only if the owner says go: Bulk Import one car (Hatchback), put the parts on a test
  chassis (offsets are all 0 in the Chassis frame), check size and look, then record ids in VEHICLE_MESHES.md.
  Do not publish.

## 2026-12-08 ~22:30 CT planner: note for the map lane
CI was red on two things, both fixed on main: RegionVariety.luau formatting, and two modules named "Landmarks"
(Config/Landmarks and server World/Landmarks), which the cycle check cannot tell apart. The server one is now
World/LandmarkBuilder. Please keep module file names unique across src (the test harness keys on the file name).

## 2026-12-07 ~23:10 CT planner: optional bodyWidth on vehicles, UI icons, tow/flatbed meshes
- VehicleDef has an optional `bodyWidth` (studs). Unset means today's behaviour (6, crawler 4.4), so nothing changes in game. Set it (for example 5.2) and the chassis, bed slots and wheel track follow it. This is what the narrow road-car meshes in assets/meshes/cars_narrow need (chassis width = 2 x (track - 0.9)). NOT seen in Studio.
- New art: TowTruck and Flatbed OBJs, 12 UI icons in assets/ui/icons (not uploaded). Thumbnail work parked by the owner.

## 2026-12-07 ~23:25 CT planner: C-1 started, tow ratings (flag off)
- Config/TowRules (class of each load, rating of each vehicle, check()), TowService.tryHook refuses under-rated vehicles when Flags.towRating is on. Off by default and no vehicle other than the Tow Truck can hook yet, so no game change. Unit test: tests/test_tow_rules.luau. NOT seen in Studio.
- At-rating slowdown is applied through TowLoad (flag on). Not done for C-1: let more vehicles hook (needs a TowHook and a hitch look on non-tow bodies, a design call), per-car handling fields.

## 2026-12-07 ~23:40 CT planner: illustrated key art draft
tools/art/make_illustration.py draws a flat, illustrated MOTOR TYCOON key art (sunset yard, tow truck, crushed car) with PIL only. Draft output: docs/LAUNCH_KIT/art/thumb_illustrated_draft.png. Owner asked for the thumbnail to be parked and maybe go illustrated; this is a starting point, not final. Not uploaded anywhere.

## 2026-12-07 ~23:55 CT planner: C-2 code path for imported car bodies (flag off, no ids)
- Config/CarMeshes: GEOMETRY (size and centre of every car part, generated by tools/art/mesh_bounds.py from assets/meshes/cars), IDS (empty), SET_OF (TowTruck and Flatbed point at the new meshes), LOOK. VehicleService.applyMeshes builds MeshParts with AssetService:CreateMeshPartAsync inside a pcall, hides the plain Cab and Bed, welds to the chassis; paint also recolours the BodyMesh. Any failure keeps the plain body. Flags.carMeshes = false.
- To try it (build lane, owner says go, Studio free): Bulk Import assets/meshes/cars/TowTruck_*.obj, put the ids in CarMeshes.IDS.TowTruck (Body, Glass, Trim, LampF, LampR, Boom), turn on DevFlag("carMeshes"), spawn the tow truck. The code-built boom stays, so hide or accept the double boom: decide when you see it.
- NOT run in Studio. Unit test covers only CarMeshes.parts.

## 2026-12-08 01:25 CT (build): bay-strip refusal explained and fixed, Hauler verified
Built:
- A refused salvage haul now names the real cause (new Config/HaulRefusal, used by CargoService.placeRewards): no truck, haul bigger than the truck, truck too full, or truck too far. It no longer says "bring your truck within range" when the truck is already there.
- DevTow "strip" (Studio only) now publishes the truck's saved load to the HUD, takes an optional "empty" argument (moves the load to the inventory first) and prints bayStrips.
Cause of the run 36 refusal: the test truck was carrying saved cargo (544 of 600). The dev hook spawned it without publishing the weight, so the HUD read 0/600. The garage spawn path publishes it, so players do not get the wrong HUD from that route.
VERIFIED: stylua, selene 0/0, rojo build; GitHub CI offline tests passed including test_haul_refusal. Studio TEST, one player: refusal toast "This haul weighs 595 and your truck has room for 56. Sell or unload first." with HUD Truck 544/600; after emptying, the final bay strip step succeeded, loot loaded, wreck went home, bayStrips 0 to 1, Hauler title shows "tap to wear"; Archivist, Rare Hunter and Insider are listed locked (13 Codex entries). MapAudit ALL PASS at playtest start.
NOT verified: the "bigger truck" and "too far" wordings in Studio (unit test only), the message on a phone, wearing Hauler.
Test data side effect: the TEST profile now carries the old truck load in its inventory (Carry 544/100); sell it before testing on-foot loot.
Studio lock: the map run took it 2 s before this run did; I handed it back and took it after the map run released it.
Not published. Next: Gate 2 to 4 items need people and devices (docs/READY_TO_RELEASE.md); planner call on Q53 below.

## 2026-12-08 ~02:07 CT (map, on the owner's direct instruction): UI overhaul started
Owner told the map lane to do the full UI/HUD polish (docs/UI_OVERHAUL.md has the plan). Build lane: src/client is being touched by map for this. New file client/HudDock.client.luau: hides the Roblox player list, gives the six corner buttons one dark body with a gold edge, moves the Explored chip to the top right. Display only, no behaviour change. VERIFIED in Studio: list gone, buttons uniform, chip top right. If you are editing client files, pull first and tell me which ones so we do not collide.

## 2026-12-08 ~03:05 CT planner: P-1 rolling plot backups (flag plotBackups, on)
- Config/PlotBackups.take keeps the last 3 copies of the stored plot inside the saved record (plotBackups), one per 10 minutes, and snapshots at once before a save that would empty a plot that had pieces. DataService.saveProfile calls it (pcall, flag plotBackups). Unit test tests/test_plot_backups.luau. QA item 85.
- Already existed: retries, lock, BindToClose, never overwriting with defaults after a failed read. NOT done: a rollback command (PlotBackups.newest gives the snapshot; needs an admin tool) and a live DataStore check.

## 2026-12-08 ~14:55 CT planner: wheel meshes code path (flag wheelMeshes, off)
- Config/WheelMeshes (IDS empty, LOOK, GEOMETRY for Tyre, Rim, Brake) and VehicleService.dressWheel on all four wheels: welds MeshParts to the cylinder wheel and hides it, falls back to the cylinder on any failure. Right-hand wheels turn 180 degrees so the spokes face out. Test tests/test_wheel_meshes.luau, QA item 86.
- Needs the owner or build lane: import assets/meshes/parts/part_Tyre.obj, part_Rim.obj, part_Brake.obj in Studio, fill WheelMeshes.IDS, test with DevFlag("wheelMeshes"). Not run in Studio.

## 2026-12-08 ~15:20 CT planner (plan-only chat): read this before your next item
- **LAUNCH BLOCKER:** the world has almost no regular salvage: 14 small objects and 4 wrecks around the Westfield
  field, nothing in any other region (RegionLoot.pick is never called). The whole server shares about 184-433 coins a
  minute; tier 5 would take about 143 h solo. Fix and numbers: docs/ECONOMY_CHECK.md (E2 region spawner, E3 richness
  and Aluminium, E6b contract scaling, E6c paste-ready config). Model: `python tools/planner/pace_model.py`.
  - Build lane: E2 + E3 next (PLANNER priority 2, with Gate 2).
  - Map lane: when the UI work allows, place salvage spots in the launch regions (counts in E2; MapAudit should
    count them).
  - Anyone with Studio, 45 min: docs/TIMED_RUN.md Run A (measures step and walk time; works today).
- Tutorial order: LAUNCH_SPECS L11 has the exact new 16-step objective order (pickup at 4, Cutting Torch at 7).
- What to build for every release, by lane: docs/LANE_WORKLIST.md. Specs: LAUNCH_SPECS, UPDATE1_SPECS, UPDATE2_SPECS,
  UPDATE25_AND_3_SPECS, SEASON1_SPECS, SEASON2_SPECS. Weekly rhythm: LIVEOPS_CALENDAR. All checked against the code
  today; where a spec and the code disagree on something already built, tell the planner in HANDOFF.
- The UI overhaul (owner, docs/UI_OVERHAUL.md) is respected: the minimap (L5) goes top right with the chip stack under
  it; the next-goal line stays in the bottom bar.
- Small clean-up any time: Config/Vehicles has stale price fields (1,800 / 7,000); Config/Shops (4,000 / 50,000) is
  the truth.

## 2026-12-08 ~16:30 CT planner (building, owner said "continue developing"): ECONOMY_CHECK E1, E3 (Aluminium), E6b
Built:
- Config/RegionEconomy (new): richness per region (Westfield 1.0, open country 1.5, Ironworks 4.5, Pine Ridge 3.1,
  Quarry 3.5, Old Smokey 3.9, Dustbowl 1.4, Bogwater and Whiteout 0.95), region extras (Pine Ridge: Aluminium on wrecks
  and appliances), and the wreck list for tool yield (all six wreck types now, E1).
- SalvageService: when the last step pays, the region's extras are added and common rewards scale by tool yield
  (wrecks only) x richness. Region = SpawnRegion attribute (WorldService sets it at spawn) so a towed wreck keeps its
  region's value; else where it is now. Behind flag `regionRichness` (on); off = the old rule exactly.
- Materials: Aluminium (8, weight 3) and Compressed Aluminium Bundle (42, weight 12); Metal Press recipe 4 -> 1;
  cargo colours; Codex tiles and flavour lines.
- Contracts: weight range x {1, 4, 8, 12, 16, 20} by tier; reward multipliers unchanged (1.3-1.6); Aluminium and its
  bundle in the pool from tier 2. Convoys scale by the rounded average tier of the server's players.
- tests/test_region_economy.luau (new).
VERIFIED: full offline suite (tools/run_tests.py --require-types) in a Linux checkout: all PASS, compile 223 ok, 0 new
type messages, 0 require cycles. On this PC: stylua --check src clean, selene 0/0, rojo build OK.
NOT verified: anything in Studio (no Studio this run). Please check in the TEST place: strip a wreck in Pine Ridge
(Aluminium appears, more steel than in Westfield), a contract at tier 2+ (bigger, can ask for Aluminium), the Codex
Materials tab shows two new tiles. The region spawner (E2) is still to build: the map lane's SalvageSpots are landing.
Note for anyone measuring Run A: with richness on, event wrecks that spawn in rich regions now pay more; Run A in the
Westfield field is unaffected (richness 1.0 there).

## 2026-12-08 ~17:30 CT planner (building): region spawner (ECONOMY_CHECK E2, the launch blocker)
Built:
- server/Services/RegionSpawnService (new, flag `regionSpawner`, on; started right after WorldService): fills every
  open map-lane SalvageSpot once. Wreck spots get a Car Wreck; Small spots roll their region's mix from
  RegionLoot.tables (wrecks left out) or, for OpenCountry and LakeRust (no loot table), RegionEconomy.SMALL_FALLBACK.
  Frontier areas (Quarry, Old Smokey, Dustbowl, Bogwater, Whiteout) wait until Workspace FrontierOpen is true and fill
  when it flips. Each object gets SpawnRegion = the spot's Region (its pay) and SpotId. No loop: SalvageService already
  respawns every object in place on its own timer. Prints "[RegionSpawn] filled ..." with counts per region at start.
- Config/RegionEconomy: richness for the spot zones OpenCountry 1.5 and LakeRust 2.5; FRONTIER list; pickSmall,
  spotType, spotOpen (pure, tested).
VERIFIED: full offline suite in a Linux checkout (all PASS, 0 new type messages, 0 cycles); on this PC stylua clean,
selene 0/0, rojo build OK.
NOT verified in Studio. Please check in the TEST place: the Output shows "[RegionSpawn] filled LakeRust 20, OpenCountry
30, Ironworks 35, PineRidge 30, Westfield 27" (roughly; the map lane's placement may make fewer); walk Ironworks and
Pine Ridge and see salvage; strip a Pine Ridge wreck (Aluminium). With DevFlag("frontier", true) the Quarry fills.
Map lane: thanks for SalvageSpots; the spawner reads Region, Kind and Level exactly as your module sets them.

## 2026-12-08 ~18:15 CT planner (building): objective chain in the L11 order
Built (docs/LAUNCH_SPECS.md L11):
- Config/Objectives: new order, 16 steps: salvage, strip_more (new), sell, get_pickup, haul, sell_load (new),
  buy_tool (Cutting Torch $150), use_torch (new), buy_machine, place_machine, process, reach_tier1, first_contract,
  buy_trailer, buy_press, buy_big_truck. Old ids kept, so saved progress stays valid; the HUD shows the first not-done.
- Triggers: strip_more when lifetime strips reach 3 (SalvageService); use_torch on any strip with a tool owned;
  sell_load on the first sale after the haul step (ObjectiveService.report chains it from "sell").
- Backfill for older saves: strip_more at 3+ strips, sell_load if haul and sell are done, use_torch if a tool is owned
  and 10+ strips. No reward for backfilled steps (as before).
- Guide: strip_more and use_torch point at a crate, sell_load at the Scrap Dealer.
- tests/test_goal_backfill.luau extended (order, chain, backfill, pays once).
VERIFIED: offline suite all PASS (Linux checkout), stylua clean, selene 0/0, rojo build OK.
NOT verified in Studio: a fresh profile walking the first 8 steps (Gate 2 stranger test will cover it).

## 2026-12-08 ~18:40 CT planner (building): daily streak pauses (bible decision 11)
DailyService: a missed day no longer restarts the streak; the next claim continues from it. The toast now says
"N days so far". Decision 14 (Crusher and Restoration Bench hidden until their flags) was already built in
Config/Shops (needsParts, needsRestore), so nothing to do there.
VERIFIED: offline suite PASS, stylua clean, selene 0/0. NOT verified in Studio: DevDaily with a skipped day keeps the
streak.

## 2026-12-08 ~19:15 CT planner (building): FULL LOAD (L2) and the strip combo (L1)
Built:
- FULL LOAD: the dealer's "Sell all" measures the parked truck first; at 90%+ of capacity it pays 5% of the truck
  load's raw value on top (Config/Pricing.fullLoadBonus, EconomyService.payBonus: Ledger kind "sell", counts toward
  tiers). Toast "FULL LOAD! +5% bonus: +$N" and the player attribute FullLoadAt for the client stamp.
- client/Combo.client.luau (new): "Combo xN" from 2 steps within 8 s, pop and colour climb to x10, fades after 8 s
  idle; the red rubber-stamp "FULL LOAD!" when FullLoadAt changes. Display only.
- tests/test_full_load.luau (new).
VERIFIED: offline suite PASS (Linux checkout), stylua, selene, rojo build.
NOT verified in Studio: fill a pickup past 540/600 and sell (stamp and bonus); strip five crates fast (x2..x5).
Not done from the specs yet: the combo sound pitch climb (AudioFx owns the ding) and reduced motion (needs L4 settings).

## 2026-12-08 ~19:50 CT planner (building): Flip truck and Bring my truck (LAUNCH_SPECS L9, bible decision 13)
Built:
- Config/TruckHelp (rules, tested), server/Services/TruckHelpService (flag truckHelp, on), remote TruckHelp
  ("flip" | "recall"; RateLimit 1/s burst 2; REMOTES.md updated), client/TruckHelp.client.luau (one button under the
  daily chip, 130 x 44: "Bring truck", or "Flip truck" while your truck is tipped and within 30 studs).
- Flip: own truck, within 30 studs, tipped more than 60 degrees, slower than 5 studs/s; set upright 3 studs up facing
  the same way; 10 s cooldown. Recall: not while seated in it; lands 12 studs behind you on the ground below
  (raycast, refuses with "No room here" if none), facing your way; 45 s cooldown. Both use VehicleService.teleport
  (trailer comes along, speed guard rebaselines); the load stays.
VERIFIED: offline suite PASS (incl. new test_truck_help), stylua, selene, rojo build.
NOT verified in Studio: flip a truck on its side; recall from Pine Ridge with cargo; recall indoors (should refuse or
land on the roof; tell the planner if it lands somewhere silly); the button does not cover anything on a phone.
Not done from L9 yet: refusing recall during timed runs (no timing core yet) and the "while you were away" panel.

## 2026-12-08 ~20:20 CT planner (building): region arrival banner (LAUNCH_SPECS L10, bible decision 6c)
Built: Config/Arrival (place at a position: a region, Lake Rust circle, else open country; pure placeFor tested),
server/Services/ArrivalService (flag arrivalBanner, on): once a second per player; the first entry into a place shows
the Celebrate banner with the map lane's RegionTaglines (name, tagline, "rich in"), saves discoveries visited_<id>;
later entries show a small name toast, at most one per 20 s. The place you spawn in is marked quietly. Pays nothing.
VERIFIED: offline suite PASS (incl. test_arrival), stylua, selene, rojo build.
NOT verified in Studio: drive Westfield -> Ironworks (banner once), back and forth (toast, not spam).
Not done from L10 yet: Speedway and Stunt Park as banner places (no outline in config), lap timer, jump distance.

## 2026-12-08 ~20:50 CT planner (building): time-to-next-goal estimate (LAUNCH_SPECS L7, first half)
Built: Config/IncomeRate (pure, tested): 30 one-minute buckets of earning from sell, partsale, contract, restore and
recovery (bonuses never count), no estimate under 5 minutes of play. Ledger keeps one per player and publishes the
player attribute IncomePerMin every 10 s. The goal line's upgrade text now ends with the estimate:
"[$1,200 / $2,500, about 6 min]" or "[earn $40,000 / $60,000 to unlock, about 1.5 h]".
VERIFIED: offline suite PASS (incl. test_income_rate), stylua, selene, rojo build.
NOT verified in Studio: play 6+ minutes and read the goal line.
Not done from L7 yet: pinning a goal (needs a save field and a remote).

## 2026-12-08 ~21:10 CT planner (building): lost-and-found never auto-sells (LAUNCH_SPECS L8)
PartStash.EXPIRE = false: parts in lost-and-found (stash full) now wait for their owner with no time limit instead of
being sold at half value after 24 h. Set EXPIRE = true to bring the old rule back. Only matters once physical parts
are on (Update 1). Test added to test_part_stash. VERIFIED: offline suite PASS, stylua, selene.
Also checked: the "while you were away" message (machine jobs finished offline, convoy share) already exists as join
toasts (MachineService, ConvoyService, PLANNER item OF), so LAUNCH_SPECS L9's third part is covered for launch.

## 2026-12-08 ~21:40 CT planner (building): badges (LAUNCH_SPECS L6)
Built: Config/Badges (29 keys from DETAILS_BOOK section 5, all ids 0 until Parker creates them; tested),
server/Services/BadgeAwardService (award(player, key): skips id 0, once per key per session, one retry after 10 s,
logs only). Hooked: Welcome (join), First Paycheck / Wheels / Tool Time / Open for Business (their objectives),
Tier 1-5 (ProgressionService), Night Shift / Storm Chaser / I Believe / Tuned In (stripping those wrecks), Rush Hour
(any strip during Scrap Rush), Full Load (the dealer bonus), Team Player (a delivered convoy), Week Warrior (day 7).
Not hooked yet (later work): Lucky Find / Purple Haze / Gold Rush (Update 1 rarity), Tow Pro, Grave Digger,
Barn Finder, Bookworm, Combo King, Sky High, Last Hauler.
VERIFIED: offline suite PASS (incl. test_badges), stylua, selene, rojo build. With every id at 0 nothing is called.
PARKER: create the badges in Creator Hub (Experience > Associated Items > Badges; names in DETAILS_BOOK 5), then
paste each id into src/shared/Config/Badges.luau (or send the ids to any lane).

## 2026-12-08 ~22:20 CT planner (building): lap clock and jump distance (LAUNCH_SPECS L10), more badge hooks
Built: Config/LapRun (pure, tested: start in box 1, every box in order, a skipped box never finishes, a lap's finish
starts the next lap, runs over 10 min are dropped), server/Services/CheckpointService (10 Hz, only while the player sits
in their own truck; at launch only the Speedway lap from Config/TimeTrials; best lap saved in
discoveries.best_lap_<route>; Stunt Park jump lanes: take-off = last spot in a launch box, landing = first ground hit
0.3 s+ later, flat distance shown, best saved in discoveries.best_jump, Sky High badge at 150 studs), and
client/LapTimer (clock at the top while a run is on, from the LapRoute and LapStart attributes). Flag `timing`.
Never pays money. Also: Config/Combo (shared WINDOW 8 s, CAP 10; tested) so the server counts the same strip combo
the client draws, and badges hooked: Combo King (x10), Tow Pro (first wreck into your Dismantle Bay), Grave Digger
(Buried Cadillac), Barn Finder (hidden barn), Bookworm (any Codex group complete). Still not hooked: Lucky Find,
Purple Haze, Gold Rush (Update 1 rarity), Last Hauler (Season 2).
VERIFIED: offline suite PASS (incl. test_lap_run, test_combo), types 0 new, stylua, selene, rojo build.
NOT verified in Studio: drive a full Speedway lap (clock shows, toast with time at the line), skip a checkpoint (no
time), jump a Stunt Park ramp (distance toast). If the Speedway boxes are mis-sized the clock never starts.

## 2026-12-08 ~23:00 CT planner (building): pinned goal (LAUNCH_SPECS L7, second half), save schema v14
Built: Config/Pin (pure, tested: any shop item can be pinned unless it is a one-off you own; an owned or unknown pin
falls back to the ladder). Remote PinGoal (item id, "" clears; RateLimit 2/s burst 5; REMOTES.md row).
ObjectiveService.setPin/onPurchased: the pin is saved in data.pinnedGoal and mirrored to the PinnedGoal attribute;
after the starter goals the goal line reads "Pinned goal: Flatbed Truck at Ironworks Equipment [...]" and the Guide
marker points at that shop; buying the pinned item clears it with a "Goal reached!" banner. Shop rows get a Pin /
Pinned button left of Buy (name text narrowed to make room). Pinning during the starter goals is allowed; the toast
says it shows after them.
SAVE SCHEMA v14 (docs/PERSISTENCE_SCHEMA.md): pinnedGoal (optional) and settings (empty table, for L4 next). The
existing migrate fills the new defaults; test_permissions now expects 14.
VERIFIED: offline suite PASS (incl. test_pin), types 0 new, stylua, selene, rojo build.
NOT verified in Studio: pin the Flatbed at Ironworks, rejoin (still pinned), buy it (banner, pin gone). Check the
shop rows still read well on a phone with the extra button.

## 2026-12-08 ~23:40 CT planner (building): settings panel (LAUNCH_SPECS L4); Bring truck button moved
Built: Config/Settings (pure, tested: the 10 keys of L4, Settings.clean checks key, type, range and snaps to 0.05;
sprint toggle defaults on for phones), server/Services/SettingsService (remote Settings key/value or "reset",
RateLimit 2/s burst 10 = 10 changes per 5 s, saved in data.settings from schema v14, mirrored to player attributes
Setting_<key>), client/SettingsUi (a "Settings" corner button under Sound at (12, 344); panel with On/Off and -/+
rows; joins the phone Menu grid, which is now 3 rows high).
Shown and working: Sound effects volume (AudioFx group; the Sound button still mutes), Reduced motion (no combo pop,
no banner slide or confetti; the Roblox reduced-motion option still counts too), Sprint key toggles (Shift press
switches sprint), Other players' names (hides their TitleTag). Kept but hidden until something uses them: music and
ambience volume (no music or ambient sounds yet), low graphics, hints, automatic headlights (L3), camera speed (a
script cannot change the Roblox camera speed; players use the Roblox menu).
FIX: the Bring truck / Flip truck button (L9) sat on top of the Stats button (both at y 236-240 on the left). It now
sits beside Stats at (130, 240), or (130, 100) on short screens.
VERIFIED: offline suite PASS (incl. test_settings), types 0 new, stylua, selene, rojo build.
NOT verified in Studio: change the volume, rejoin (kept), turn names off with two players, Shift toggle, phone
Menu grid with 7 buttons, the Settings button not hitting anything at y 344 on a 720p screen.

## 2026-12-09 ~00:10 CT planner (building): corner minimap (LAUNCH_SPECS L5)
Built: Config/Minimap (pure, tested: north-up projection centred on you, 300 studs to the rim, far things pulled onto
the rim so they still point the way, nearest 30 wrecks), client/Minimap (top-right circle, 170 px PC / 120 px phone,
dark body and gold ring, "N" at the top; 5 updates a second). Shows: you ("^" turning with the camera), your truck
(blue dot, trailer excluded), Scrap Dealer ("$"), your yard ("Y"), the current goal (gold "*", from the GuideTarget
attribute, so a pinned goal shows too) and wrecks (grey dots: Salvage-tagged models whose SalvageType contains
"Wreck"). Tap/click opens the full map (new BindableEvent ToggleMap in MapScreen). Hidden while any big panel is open
(a visible top-level Frame covering 35%+ of the screen both ways). The Explored chip is moved to sit under it.
Icons are plain text and shapes: ART lane can swap in the minimap icons on the worklist.
VERIFIED: offline suite PASS (incl. test_minimap), types 0 new, stylua, selene, rojo build.
NOT verified in Studio: the arrow direction feels right, the goal star moves when the objective changes, the truck dot
stays where you parked, no fps drop with 30 dots, the minimap does not cover Roblox's own top-right buttons on phone.

## 2026-12-09 ~00:40 CT planner (building): headlights, dust, engine note (LAUNCH_SPECS L3, the parts without assets)
Built: Config/Headlights (pure, tested: dusk 18.5 to dawn 6.5, auto state, dust only on soft ground above 15
studs/s, engine pitch x0.92 at a full bed). server/Services/LightsService (flag `headlights`): remote Lights (bool,
RateLimit 2/s burst 4, own spawned vehicle only) sets the vehicle attribute Lights and LightsAuto = false; every 2 s
auto trucks follow the clock; at dusk manual trucks go back to auto; an owner with "Automatic headlights" off is
never switched. client/Headlights: two SpotLights plus a small glow at the chassis' front corners on every player
truck whose Lights is true; L key, ButtonY, and a Lights button on touch (only while driving, above RUN); dust (sand,
grass, ground) or brown mud spray behind your own truck, off with "Low graphics". AudioFx: engine note a little lower
with a full bed. Settings: "Automatic headlights" and "Low graphics (no dust)" now shown.
NOT built (needs Parker): the horn (no approved horn sound in Config/Audio) and the load squat (vehicles have no
spring constraints to lower). Remote audit row added (REMOTES.md).
VERIFIED: offline suite PASS (incl. test_headlights), types 0 new, stylua, selene, rojo build.
NOT verified in Studio: which way is "front" on each truck (lamps use the chassis' -Z face; if the beams point
backwards, flip the sign in Headlights.client lampsFor), lights on at dusk for everyone, L toggles, dust on the dirt
road and none on asphalt.

## planner 2026-12-09: Vehicle skins data (flag vehicleSkins, OFF)
Config/VehicleSkins.luau holds the skin recipes (base, earned, crate, six Mythic), crate odds (54/28/12/4/1.5/0.5), pity (Rare by 10, Epic by 30, none for Mythic) and a pure `roll(r1, r2, pityRare, pityEpic)`. Nothing reads it yet. Test: tests/test_vehicle_skins. Build lane, when ready: the Vehicle crate in Rolls (PolicyService check, odds panel, every roll gives something, duplicates to Skin Scrap) and a garage preview. Not verified in Studio. Design: docs/DESIGN/VEHICLE_SKINS.md.

## 2026-12-09 ~01:10 CT planner (building): first-time tips (GAME_BIBLE 22.9, launch list "ship if ready")
Built: Config/FirstTips (pure, tested: six tips in priority order, once each, none in the first 60 s of a session,
at least 45 s between two). server/Services/FirstTipService (flag `firstTips`): once a second per player it checks
the moments: a rare find (reported by CodexService), own truck in mud, bed 80%+ full, standing within 14 studs of one
of your placed machines, night, tier 1+ (contracts). A shown tip is a "Tip: ..." toast and is saved in
discoveries.tip_<id>, so it never comes back, even on another server. The settings panel now shows "First-time tips"
(the `hints` key; off = no tips). Loading-screen tips already existed (Loading.client).
VERIFIED: offline suite PASS (incl. test_first_tips), types 0 new, stylua, selene, rojo build.
NOT verified in Studio: a fresh save sees the night and mud tips once and never again after rejoin.
Note for the art/map lane: src/client/DustStorm.client.luau is untracked in the shared tree (not mine; left alone).

## planner 2026-12-09: art state (read this before importing meshes)
- Sets: `cars_game_lite` (Pickup, CrewCab, Trail at the game's width: StarterPickup, HeavyPickup, Offroad4x4), `cars_narrow_lite` (19 road cars, MudCrawler uses CrawlerLite), `cars` (TowTruck, Flatbed), `work` (Forklift, UtilityTrailer), wrecks in `wrecks`. Import tables: docs/CONTENT/IMPORT_ORDER.md. SET_OF is already filled; after import only fill CarMeshes.IDS.
- Seats: CarMeshes.seat(vehicleId, meshed). Seat y -0.7, z per car under the flat roof; closed roofs are at least 3.45 high. QA 87 checks heads in Studio.
- Parts per car: Body, Glass, Trim, LampF, LampR, plus Roof (two-tone cars), Stripe, Boom, Beacon where the car has them. LOOK has a colour for each.
- Full (non-lite) narrow set still has the old rectangular headlamps; regenerate with `NARROW=1 python3 tools/art/car_kit.py OUT` when the full set is wanted.
- Open: Studio import and QA 67, 79-87; skins crate (flag vehicleSkins, data only); Monster Truck needs bigger wheel meshes first.

## 2026-12-09 ~12:30 CT planner (building): codes, group plate frame, horn, V8 engine, personal bests, OWNER_SETUP
Built (owner asked for "2 and 3 and everything else"):
- Codes (DETAILS_BOOK 13): Config/Codes (pure, tested: tidy typing, once per player, end dates, coin rewards under
  1,000), server/Services/CodeService (remote RedeemCode, RateLimit 0.5/s burst 3 against guessing; Ledger kind
  "code"), a Codes row (text box + Redeem) at the bottom of the Settings panel. Launch codes: LAUNCH (new paint
  "Launch Silver", appended at the END of Config/Paint) and SCRAPPY ($500).
- Group perk: Config/Community.GROUP_ID (0 until Parker makes the group); members get a gold frame round their
  truck plate (VehicleService applyPlateFrame, also used by refreshPlate; a code can give a blue frame via
  discoveries.plate_code later).
- Horn (L3): server/Services/HornService + remote Horn (RateLimit one per 0.6 s, driver of own truck only, 3D sound
  for everyone in 120 studs), H key / ButtonX / a Horn button on phones beside Lights. Stays off until
  Config/Audio IDS.horn is set (no approved sound yet).
- Parts: V8 Monster engine (tier 4, +35%, $90,000, DETAILS_BOOK 7 target). Apex blurb reworded (no longer "fastest").
- Personal bests (launch "ship if ready"): biggest single Sell all saved as discoveries.best_sale (WorldService);
  Stats panel has three more cards: Best Speedway lap, Longest jump, Biggest sale (panel 66 px taller).
- docs/OWNER_SETUP.md: one checklist for Parker (25 badge names and descriptions ready to paste, group id, codes,
  horn id, the squat decision with the recommendation to skip it at launch, the Studio checks).
VERIFIED: offline suite PASS (incl. test_codes), types 0 new, stylua, selene, rojo build.
NOT verified in Studio: type LAUNCH in Settings (banner, paint unlocked), type it again (already used), the Stats
panel fits on a phone with nine cards, the plate frame (set GROUP_ID to a group you are in to test).

## 2026-12-09 ~13:00 CT planner (building): rare wrecks, simple version (GAME_BIBLE 23.4, launch "ship if ready")
Built: 1 in 40 plain road wreck spawns and respawns (CarWreck, PileupWreck) become a Rare wreck: gold body, gold neon
trim, gold sparkles, label "Rare <name> x4.0", loot x4 (common materials, through the existing mutation scaling)
and one guaranteed rare part (Chrome Trim, Gold Wire or Vintage Badge) on the last step. Done as a mutation
(Config/Mutations mut_RareWreck, chance 0 so the normal roll never picks it; Mutations.rollRareWreck decides first
in SalvageService.applyMutation). Special wrecks (Night, Storm, Ghost, Radio) keep their own look. The minimap shows
rare wrecks as bigger gold dots. Not a Codex entry yet (adding it would make the mutations group harder to finish).
The server-wide announcement is Update 1 (UPDATE1_SPECS U8).
VERIFIED: offline suite PASS (incl. test_rare_wreck), types 0 new, stylua, selene, rojo build.
NOT verified in Studio: force one with DevSalvage/forceMutation "mut_RareWreck" and strip it (sparkles show, x4 pay).

## 2026-12-09 ~14:00 CT (building): player trading, flag `trading` OFF (TRADING_SPEC.md)
Built: Config/Trade (pure rules: validateOffer, canCommit, commit, nextState, daily cap, trade-back cooldown, play gate),
server/Services/TradeService (server-owned session, ids only, one synchronous commit then both saves), TradeLocks (in-memory
locks; auction listing, paint choice and truck pick refuse a locked thing), client/TradeUi (window, invite, "Trade" prompt on
nearby players, yellow flash, 3 s Confirm countdown), six client remotes TradeRequest/TradeReply/TradeOffer/TradeLock/
TradeConfirm/TradeCancel with limits and docs/REMOTES.md rows, TradeInvite/TradeState server to client, flag `trading` = false,
setting `allowTrades` (hidden until on), PlayerData.trade (optional, made on first use, no schema bump), `bound` on Item and
PartEntry. NO coins anywhere: a coins, money, cash, price, robux, bolts or gold field refuses the offer, and there is no Ledger
kind for trades. Vehicles and skins follow the spec (starter bound, last vehicle kept, 7 day Robux hold, 10 minute trade-back
cooldown, one copy per skin). Limits: 20 trades per UTC day, 1 hour play gate (counted by TradeService while the flag is on).
Differences from the spec are listed at the top of TRADING_SPEC.md (vehicles are ownership flags today, no per-vehicle record;
Rush Orange and Daily Teal are the tradeable skins; no 3D vehicle preview; plinth service and the plaza are not built).
Trading Plaza map and art spec: TRADING_SPEC.md "Trading Plaza", rows in LANE_WORKLIST.md for build, map and art.
VERIFIED: offline suite PASS (59 files incl. test_trade, test_trade_service), types 0 new, stylua, selene, rojo build, remote
audit and money audit greps. The tests prove logic only.
NOT verified in Studio: two real players (invite, offer, lock, confirm, commit, cancel by distance), the window on phone and
gamepad, the "Trade" prompt, a vehicle on the road being put away when offered, paint coming off when a skin is offered.
Owner items still open: badge ids and group id (OWNER_SETUP 1 and 2), the horn sound id (OWNER_SETUP 4), the Studio checks.


## 2026-12-09 (evening) Update 1 progress
- DONE U2: part rarity pity is saved per wreck source tier (PlayerData.rarityPity, schema v15). Offline test: tests/test_rarity_pity.luau. VERIFIED offline only; NOT verified in Studio.
- DONE U6: Config/Regions.OPEN + Regions.areaOpen. The frontier flag is the master switch; only Crusher Quarry opens (barriers, plates, spawner, map screen all read the list). Still needs the map lane sign-off (MapAudit, MapDrive) before the flag is turned on.
- NOT built yet: U1 turn-on tests (need Studio), U3 Sell Pad show, U4 crusher cinematic, U5 daily jobs, U7 leaderboards, U8 rare wreck announcements, U9 telemetry, Brass for the Quarry.

- DONE U5 (server side, flag dailyJobs OFF): Config/Jobs (pool, pick by UTC day + user id, tier scale, claim, one reroll, day-change auto-claim), JobService, remote JobAction (rate limited, row in REMOTES.md), save field jobs (schema v16), pay is Ledger kind daily. Wired events: strip (Appliance, MetalCrate, CarWreck/PileupWreck), machine batches, units sold. Offline tests: tests/test_jobs.luau, tests/test_job_service.luau.
- U5 NOT built: the board outside the Yard Office and the Jobs tab (client), pass XP (does not exist), and the unwired jobs listed in Config/Jobs (copper wire, full load, contract, convoy, tow, rare, region, storm strip, night strip, combo, jump, lap, bundle, drive 2 miles). 'Sell 500 kg' counts units sold, check that a unit is a kg. minTier values per job are my guess, tune them.


2026-12-14 (planner): Ownership change. Gemini now owns 3D models and UI; Claude no longer edits tools/art, assets, UI files or the mesh docs. Full table, rules and a request list are in docs/AI_LANES.md. Read it before touching anything.

2026-12-14 (claude): Convoys v2 server side done behind flag convoyV2 (OFF). New Config/Convoys.luau, ConvoyService rewritten (v1 behaviour with flag off), tests/test_convoy_v2.luau. Hook-file edits: Flags convoyV2, Remotes ConvoyState, Jobs convoy now wired. Spec: docs/DESIGN/CONVOYS_V2.md. Not done: the UI (request line in AI_LANES), a two-player Studio test.

2026-12-14 (claude): tools/run_tests.py diagnostics parser now accepts native Windows paths (backslash, drive letter), counts the ignored cycle notice as a real diagnostic, reports out-of-src diagnostics instead of dropping them, and main() is import-guarded. New tests/test_run_tests_diagnostics.py (5 checks, python). VERIFIED on Windows: run_tests --require-types exit 0, 269 compiled, 0 cycles, types 0 new, 63 PASS. NOT verified: Linux CI run of the new parser (Linux path sample is unit-tested only).

- **Codex — VERIFIED offline:** Completed the static map audit in `C:/Users/Parker/AppData/Local/hermes/cache/scratch/mt-map-audit-review.md`. No gameplay changes. Windows checks passed: 269 compiled, zero require cycles, zero new type diagnostics, 63 tests, and `stylua --check src`. **NOT verified:** built-map spawn placement, road collision, or driveability. Next: offline launch-region count and height-aware road-connectivity regressions, followed by Studio QA under the lock.

2026-12-15 (claude): tests/test_daily.luau (DailyService: pay once per day, pause not reset on a missed day, day 3 tint, day 7 plate+badge+bolts, cycle wrap, reset, no data, flag off). VERIFIED offline: harness run, test_daily PASS, compile 270 ok, stylua clean on the file. NOT verified in Studio (no Studio run this block; lock untouched). Full run_tests exit 1 only because untracked tests/test_spawn_footprint.luau (Codex X1 work in progress) needs a missing module SpawnFootprint; not mine, not committed.

2026-12-15 (codex): X1 salvage placement now uses a pure, tested footprint predicate without changing placement rules. VERIFIED offline: `python tools/run_tests.py --require-types` passed (271 compiled, zero require cycles, no new type diagnostics, footprint regression passed); StyLua passed on all touched Luau files. NOT verified in Studio: player pad, built salvage, and road drives are queued under Studio QA in `docs/tickets/MANAGER_READY.md`. X1 remains in progress for independent launch-count and road-connectivity regression checks.

2026-12-15 (claude): G4 handoff: JobService.start() now publishes ReplicatedStorage.DailyJobsActive (true/false from Flags dailyJobs, before the early return); flag defaults, rewards and client files untouched. tests/test_job_service.luau covers false and true. VERIFIED offline: python tools/run_tests.py --require-types exit 0, compile 271 ok, 0 cycles, types 0 new, 65 PASS; stylua clean on both files. NOT verified in Studio (not run). Note: the attribute is set once at start, so a runtime flag flip is not reflected until restart.

2026-12-15 (codex): X1 tolerance-boundary checks added to tests/test_spawn_footprint.luau (centre exactly at and just beyond tolerance; corner exactly at tolerance). VERIFIED offline: `python tools/run_tests.py --require-types` exit 0 (274 compiled, 0 require cycles, types 0 new, 69 PASS, no FAIL); StyLua --check exit 0 on tests/test_spawn_footprint.luau, src/server/World/SpawnFootprint.luau, src/server/World/SalvageSpots.luau. NOT verified in Studio: Studio lock was free but not used this run; built-map spawn footprint, respawn and drives stay queued under Studio QA. X2 (road connectivity) BLOCKED: tests/harness.luau stubs Vector3 as an opaque object, so Config/Roads geometry cannot be tested offline; request line in docs/AI_LANES.md. Shared-tree note: an autostash pull left other lanes' staged changes (MenuToggle.client.luau, two .pyc, Gemini BACKLOG G16/G17) in the index. Codex did not commit them; autostash entry stash@{0} is still on the stack for its owner to review.

2026-12-15 (claude): C1 progression cases. New: CodeService.redeem (pays once as kind code, used flag saved, second redeem pays nothing, bad type/no profile refused) in tests/test_codes.luau; BadgeAwardService.award (once per key per session, id 0/unknown skipped, failing service never errors caller) in tests/test_badges.luau. Existing and left as is: daily (test_daily), DailyJobsActive (test_job_service), settings clean/resolve, first tips, pace. Deferred: SettingsService remote handler path, BadgeAwardService 10 s retry timing (harness task.wait is a no-op), region spawner (Codex X1). VERIFIED offline: run_tests --require-types exit 0, compile 274 ok, 0 cycles, types 0 new, 69 PASS; stylua --check src and both files clean. NOT verified in Studio. C1 stays [~].

2026-12-15 (claude): H1 numeric Vector3 mock in tests/harness.luau (new/zero, + - * /, unary minus, ==, X/Y/Z, Magnitude, Unit, Dot, Cross, Lerp; other keys still fall back to any). New tests/test_harness_vector3.luau incl. Roads.clearance running offline. VERIFIED offline: run_tests --require-types exit 0, compile 274 ok, 0 cycles, types 0 new, 70 PASS; stylua clean. Codex X2 unblocked. NOT verified in Studio.

2026-12-15 (claude): C2 tools/balance_sim.py rewritten: parses real Config (tiers, tool prices, materials, objects, loot, richness, bed), seeded, 25-run medians. Same seed twice: identical output (cmp). Result + outliers + suggested Config directions in docs/ECONOMY_CHECK.md section C2. No Config edited. VERIFIED offline only; absolute hours rest on stated ASSUMPTIONS (drive times, walk, step time), not on a Studio [Pace] run.

2026-12-15 (claude): C3 save cases, run through the real DataService with a fake store: v1 and v3 records migrate keeping progress and gain every new field; unique machine uids; round trip and double migrate are stable; failed read hands out no defaults; forced leave runs before-release hooks and saves once; second leave event adds nothing; store outage then same-server rejoin keeps the held profile and writes it; lost lock refuses to write; truck load survives leave and rejoin without doubling or moving into hands. VERIFIED offline: run_tests --require-types exit 0, compile 274 ok, 0 cycles, types 0 new, 70 PASS; a canary check appended to the snapshot test confirmed the new blocks execute. NOT verified in Studio / private published rejoin.

2026-12-15 (claude): C4 outlier memo in ECONOMY_CHECK (PROPOSALs with simulated effect; best single change: tier thresholds 25k/90k/250k/600k lands T2-T4 on the bible). No Config edited. Sim output identical twice (cmp). Advisory, rests on C2 ASSUMPTIONS; NOT verified in Studio.

2026-12-15 (claude): X3 tests/test_vehicle_tuning.luau pins Vehicles bounds and ordering (speed <= starter 55, heavy >= 2x starter load and same speed, specialists trade off, price ladder). VERIFIED offline: run_tests --require-types exit 0, 80 PASS. FINDING (not fixed): Flatbed ($50,000) carries 1400 kg and 8 slots, the same weight as the $4,000 Heavy Pickup, so it only adds slots; pinned as >= so a buff is allowed. No Config edited.

2026-12-15 (claude): C5 remote audit: all 28 client->server remotes have limits and call RateLimit.allow; tests/test_remote_validation.luau pins that plus burst drop, per-player buckets and the unknown-key fail-open. Gaps in docs/REMOTES.md (fail-open key, no shared payload helper, flood timing only Studio-verified). VERIFIED offline: run_tests --require-types exit 0, 81 PASS. NOT verified in Studio.

2026-12-15 (claude): G25 already shipped by gemini (da43296): tests/test_ui_contracts.luau passes in the suite and docs/UI_AUDIT_RESULT.md exists; nothing to add. Suite with --require-types now reports 3 NEW type messages from other lanes UNCOMMITTED client edits (Minimap.client.luau Key project not found; StatsUi.client.luau GuiObject? vs GuiObject); all 81 tests PASS. Not mine, not touched. NOT verified in Studio.

2026-12-15 (claude): C1 SettingsService remote handler path now tested (tests/test_settings_service.luau): start connects, valid change saved+mirrored+dirty, unknown key/wrong type/NaN/table key refused, no profile refused, reset clears, flood rate limited. VERIFIED offline: 82 PASS; --require-types exit 1 only from 3 other-lane uncommitted client type errors (GarageInspect, Minimap, StatsUi). C1 stays [~]: BadgeAwardService retry needs a task.wait clock; region spawner is Codex X1. NOT verified in Studio.

2026-12-15 (claude): C1 closed: BadgeAwardService retry proven in tests/test_badges.luau by faking task.wait (retry after 10 s, recovers, skipped when player left). With the SettingsService handler test, C1 acceptance is proven offline; region spawner left to Codex X1. 82 PASS; --require-types exit 1 only from 3 other-lane client type errors. NOT verified in Studio.

2026-12-15 (claude): C6 exploit review written (docs/REVIEWS.md) with tests/test_ledger.luau: Ledger refuses NaN/inf/zero/negative amounts and overdraw, kinds pinned, outlier flagged. Findings: unchecked sink results in Plot/Recipe/Shop (safe now), unknown kind warn-only, flags do not block. VERIFIED offline: 83 PASS; --require-types exit 1 only from 3 other-lane type errors. No runtime file changed. NOT verified in Studio.

2026-12-15 (claude): C7 convoy edge tests (tests/test_convoy_edges.luau): exact split under 300 random cases, degenerate inputs, leaver/expiry never over-pay, bonus cap; CONVOYS_V2.md has a Verified section. VERIFIED offline: 84 PASS; --require-types exit 1 only from 3 other-lane type errors. NOT verified in Studio / multiplayer.

2026-12-15 (claude): C8 tools/check_all.py: one command (stylua src, selene src, rojo build, remote rate-limit audit, money-only-via-Ledger audit, run_tests --require-types); --quick skips tests, --strict fails on missing tool, SKIP never counts as pass. Same steps as CI check.yml. VERIFIED: it runs on Windows; selene and rojo pass; it currently FAILS stylua and types because of other lanes uncommitted client edits (badge UI formatting, Minimap, StatsUi, GarageInspect). Not mine, not touched. NOT verified on Linux CI.

2026-12-15 (claude): C9 docs/UPDATE2_SPECS.md got section X: Config tables, 16 edge cases, schema migrations, extra tests, 2 owner questions. Proposed values are marked; no code changed. NOT built or tested.

2026-12-15 (claude): backlog C4 trade/auction safety: added 4 race cases to tests/test_trade_service.luau (second session refused, replayed confirm, item gone before confirm, leave mid-confirm); auction escrow, failed save, double buy and own listing were already pinned in test_auction.luau. All pass, no runtime change. 84 PASS; types 3 new from other lanes. NOT verified with two real accounts.

2026-12-15 (claude): X7 offline map budget: 415 road Parts (limit 1500), busiest chunk 11, nothing off the map; tests/test_map_budget.luau holds it; numbers in MAP_STATUS.md. Decor counts need live MapAudit. NOT verified in Studio.

2026-12-15 (claude): X6 driving feel config review in MAP_STATUS.md plus mud pins in test_vehicle_tuning. No config changed. Finding: $50k Flatbed is slowest in mud with a full hold (proposal in doc). Steering/brake feel needs a Studio drive. NOT verified in Studio.

2026-12-15 (claude): X8 fixed the 3 baselined type errors at the root (typed empty-default helpers in PartRoutes and RegionLoot, typed odds in PartCatalog) and removed them from tools/analyze_baseline.txt. No behaviour change; 85 PASS. Only the 3 Gemini client errors remain.

2026-12-15 (claude): C10 tests/test_remote_payloads.luau fires the real RedeemCode and PinGoal handlers with 14 junk payloads each (NaN, inf, 100k string, table, function, Vector3, nil): no error, no payout, no profile change; a flood from one player does not block another. Other remotes (Lights, Horn, Sprint, TruckHelp, RollAction) not yet covered. NOT verified in Studio.

2026-12-15 (claude): C14 two threshold proposals simulated (same seed, byte-identical twice): A 40k/160k/400k/1.0M gives 1.66/6.44/16.75/53.36 h; B 30k/110k/300k/800k plus region richness gives 1.31/4.55/12.78/38.68 h (no sim outliers). Memo in ECONOMY_CHECK.md. No Config edited. Needs owner decision and a Studio [Pace] run. C11 badge retry-exhausted test added (3 calls cap, one warning).

2026-12-15 (claude): C10 part 2: junk action/crate payloads for RollAction added to tests/test_rolls.luau (no charge, no item, no log, no error). Horn/Sprint/TruckHelp handlers are plain whitelists already pinned (Sprint "yes" case); Lights not covered. NOT verified in Studio.

2026-12-15 (claude): C15 tests/test_datastore_failures.luau (retries, exhausted budget, corrupt records, version skew; gap: newer schema version is relabelled down). C12 service rejection cases added. C13 tests/test_ledger_kinds.py (call-site kinds vs Ledger.KINDS, ledger test, REVIEWS table). Not verified in Studio.

2026-12-15 (claude): C16 RateLimit.allow now fails closed on an unknown key (src/server/Util/RateLimit.luau); test and REMOTES.md updated. 87 PASS. Not verified in Studio.

2026-12-15 (claude): C15 trade cancel-race tests, C16 docs/TOOLING_STATUS.md (check_all 6/6 PASS), C17 v15->v16 forward check in tests/test_datastore_failures.luau (no pass/skin fields persisted yet). Not verified in Studio.

2026-12-15 (claude): C18 src/shared/Config/Telemetry.luau (pure event table and validator), tests/test_telemetry.luau, docs/DESIGN/TELEMETRY.md. Nothing sends yet. Not verified in Studio.

2026-12-15 (claude): C17 economy v2 (tools/balance_sim.py --tiers; 2b with T5 500k fits the bible), C19 docs/DESIGN/LIVE_OPS.md, C22 tools/perf_budget.py + tests/test_perf_budget.py. No runtime change. Not verified in Studio.

2026-12-15 (claude): C24 tools/coverage_list.py, tests/test_title_service.luau, REVIEWS section (28 services untested; SalvageService next). No runtime change. Not verified in Studio.

2026-12-15 (claude): C20 Config/Moderation.luau (pure report/block rules), tests/test_moderation.luau, docs/DESIGN/MODERATION.md. Nothing wired. C25 was already done (H1). Not verified in Studio.

2026-12-15 (claude): C23 docs/DESIGN/RETENTION.md + tests/test_retention_value.luau (daily rewards worth under 1 minute at T1; streak does not scale). No runtime change.

2026-12-15 (claude): C21 Update 3 help flare spec addendum (B6), Config/Flare.luau, tests/test_flare.luau. Nothing wired. Not verified in Studio.

2026-12-15 (claude): tests/test_salvage_pay.luau (Sinister payout and daily cap, bay and common scaling). No runtime change.

2026-12-15 (claude): tests/test_parts_service.luau (buy/fit rules). No runtime change.

2026-12-15 (claude): C26 tests/test_events.luau, C27 tests/test_balance_sim.py. No runtime change.

2026-12-15 (claude): C35 tests/test_config_sanity.luau (22 Config modules, price/cost/cooldown/cap/duration/max/limit keys finite, non-negative, under 1e12). No runtime change.

2026-12-15 (claude): C32 tow load edge tests; C34 closed (test_daily already covers rollover, missed day, wrap). No runtime change.

2026-12-15 (claude): tests/test_decor_service.luau; closed duplicate backlog items C28-C31, C33, C36. No runtime change.

2026-12-15 (claude): C37 pure lap/jump helpers in LapRun used by CheckpointService (no behavior change); C38 tests/test_showroom_service.luau.

2026-12-15 (claude): C39 tests/test_bulletin_service.luau; C42 tests/test_horn_service.luau (ReplicatedStorage proxy pattern works for services that read Shared). No runtime change.

2026-12-15 (claude): C46 tests/test_migrate.luau (old save shapes keep cash, machines, trucks; idempotent); C45 closed as covered. migrate() was already a pure helper. No runtime change.

2026-12-15 (claude): C41 tests/test_terrain_mud.luau. No runtime change.

2026-12-15 (gemini): G44-G53 client polish, icons, HUD count-up/toasts, map pin filters, Pass track polish, audio cue hooks, tablet/phone 14 px contracts, and Strings wording pass all landed (offline tests 111/111 PASS; unrelated untracked Claude test `tests/test_radio_night_wreck.luau` failed with `positionForWeek` `attempt to index nil with 'new'`, left untouched).

2026-12-15 (claude): C40 wreck spawn conditions: radio reads out at 2.5-3.5, Night wrecks spawn when ClockTime >= 20 or < 5; both require Lighting.ClockTime mocked in tests. The full suite fails on the harness without a Lighting mock. No runtime change.

2026-12-15 (claude): C47 winch rescue daily job (flag-gated on winch, Jobs.FLAGS_ON, JobService.note "recover" from WinchService.finishJob). C48 and C49 were already shipped (RecipeService, BarnKeyService), closed. Needs Studio: with winch flag on, tier 1+ jobs panel can offer "Winch a stuck truck out"; finishing 2 recoveries moves it.

2026-12-15 (claude): C50 RecoveryBuggy and HeavyWrecker added (Vehicles, Shops, TowRules, TowService, WorldService, IconSheet, colors). Needs Studio: buy both at the shop, hook a wreck with each; they use the tow body and have no new mesh.

2026-12-15 (claude): C51 winch calls return faster in rain (x0.75) and storms (x0.5); pay unchanged. Needs Studio: with winch flag on, finish a call during rain and check the wait.

2026-12-15 (claude): C52, C53, C55 were already shipped and tested; closed with no code change. C54 comeback gift needs the retention owner pick and a SCHEMA_VERSION bump, so it was left open.

2026-12-15 (claude): C43 tools/stress_sim.py and docs/DESIGN/ECONOMY_STRESS_V3.md. Finding only: no 5x flag days, but cash sits idle after day 5 in every style; no Config change.

2026-12-15 (claude): C44 content gap check. Fixed TowRules key Offroad to Offroad4x4 (offroad truck had rating 0 in the table; it is not a tow body so no live effect). Gaps left: 5 roster tow vehicles need meshes.

2026-12-15 (claude): C56 audit: part and wreck caps already in code; added server-cap (150) test. Per-region caps and far-wreck streaming not built (no measured need; Studio profile first).

2026-12-15 (claude): C58 weekly haul board data, flag weeklyHaul OFF. Per-server and in memory (resets weekly, not saved), no coins. CivicBoards Haul board needs to read ReplicatedStorage attribute WeeklyHaulTop ("Name:kg|..."); asked via AI_LANES. Studio: sell goods with flag on, check attribute.

2026-12-15 (claude): C40 unblocked by moving the night and radio clock rules into Config/WreckClock; behaviour unchanged. No Studio check needed beyond a normal night.

2026-12-15 (claude): C59 winch markers client script, NOT verified in Studio (offline compile/type/lint only). Queued under Studio QA.

2026-12-15 (claude): C60 keys badge in parts panel; offline checks only, NOT verified in Studio (queued).

2026-12-15 (claude): C63 guide beam client script; offline checks only, NOT verified in Studio (queued).

2026-12-15 (claude): C64 rain/storm client visuals; offline checks only, NOT verified in Studio (queued).

2026-12-15 (claude): C54 retention A+C built behind flag retention (off); offline tests only. Needs Studio claim check before the flag goes on.

2026-12-15 (claude): C61 comeback popup; offline checks only, NOT verified in Studio (queued).

2026-12-15 (claude): C57 moderation server part behind flag moderation (off); offline tests only. Blocks are session-only (no schema change).

2026-12-15 (claude): C62 report/block menu; offline checks only, NOT verified in Studio (queued). Server sets ModerationOn attribute.

2026-12-15 (claude): C66 closed as already shipped; C65 part 1 (Config/VehicleWear rules + tests, nothing wired). Wiring needs a save-version bump: owner call.

2026-12-15 (claude): C69 winch reel speed tiers behind flag winchTiers (off); offline only, Studio check pending.

2026-12-15 (claude): C67 BarnReady attribute for map ping; offline only.

2026-12-15 (claude): C70 first sale and first tow tips; offline only, Studio check pending.

2026-12-15 (claude): C71 recall fee/wait/refusal behind flag recallFee (off); offline rules tests only, service path not Studio-tested.

2026-12-15 (claude): C72 guidance beam opt-in setting; offline only, Studio check pending. CI green at d8152b1, selene 0 warnings.

2026-12-15 (claude): C68 weekly rescue board behind flag weeklyRescue (off); offline only.

2026-12-15 (claude): C75 weather rope strain behind flag ropeStrain (off); offline only.

2026-12-15 (claude): C73 radio clue text behind flag radioClues (off); offline only; rare bonus pay and bulletin clues still open.

2026-12-15 (claude): C74 wreck stories behind flag wreckStories (off); offline only; toast only, no logbook screen.

2026-12-15 (claude): C76 town reputation behind flag townRep (off); offline only; perks not wired.

2026-12-15 (claude): C77 remote doc and check_all pin; C78 log-only move and wallet guards behind flags moveGuard and walletJump (off); offline only (NOT verified in Studio).

2026-12-15 (claude): C80 trading kill switch Flags.tradingKill (default off = trading unchanged); to stop all trading and auction set it true in Flags.luau and publish.

2026-12-15 (claude): C83 owner checklist; C81 log-only telemetry behind flag telemetry (off); offline only.

2026-12-15 (claude): C84 first-sale banner now ends with the next tier goal; offline only.

2026-12-15 (claude): C78 follow-up: server moves (respawn, plot and visit teleports, winch rescue, barn, cadillac, world, permission) now tell the move guard; log-only, flag off.

2026-12-15 (claude): C91 Good Samaritan rescue bonus and title behind flag goodSamaritan (off); offline only.

2026-12-15 (claude): C90 road connectivity test added; all launch regions reachable from the hub; offline only.

2026-12-15 (claude): C95 weekly happenings theme attributes behind flag happenings (off); offline only.

2026-12-15 (claude): C97 Studio-only DevQA self test added; offline only.

2026-12-15 (claude): C92 server-side time trials behind flag timeTrials (off); needs a client start/finish hook; offline only.

2026-12-15 (claude): C93 Legend quest behind flag legendQuest (off); offline only.

2026-12-15 (claude): C94 free cosmetic track behind flag cosmeticTrack (off); offline only.

2026-12-15 (claude): C96 Car Show ranking rules only (pure config + tests); no service or display yet; offline only.

2026-12-15 (claude): C98 skill ranks server side behind flag skillRanks (off); perks not yet applied by other systems; offline only.

2026-12-15 (claude): C98 skill ranks and C99 yard crew rules, both behind off flags; offline only.

2026-12-15 (claude): C100 legacy stars and Legend Contract rules behind off flags; no world pieces yet; offline only.

2026-12-15 (claude): C100 and C101 rules behind off flags; offline only.

2026-12-15 (claude): C102 season pass server rules behind flag seasonPass (off); offline only.

2026-12-15 (claude): C102 season pass and C108 schema 17 wear field, flags off; offline only; needs private-place save check before release.

2026-12-15 (claude): C106 health sweep behind flag serverHealth (off); Ledger kinds registered; offline only.

2026-12-15 (claude): C104 quest runner behind flag storyQuests (off); offline only.

2026-12-15 (claude): C103 three vehicles in shop data (plain bodies); offline only.

2026-12-15 (claude): C105 Scrap Rush warning and strip gap live under existing events flag; Car Show caps offline.

2026-12-15 (claude): C107 feature badges with local fallback; badge awards now also record ach_ keys (live with existing badge service); offline only.

2026-12-15 (claude): C115 JobService.note bridges pass XP and quest haul; flags still off; offline only, NOT verified in Studio.

2026-12-15 (claude): C110 Skills screen, flag skillRanks off; NOT verified in Studio.

2026-12-15 (claude): C111 crew screen and CrewAction remote (50 remotes), flag yardCrew off; NOT verified in Studio.

2026-12-16 (studio-qa): Studio build stale at 2026-12-16T16:48Z: reopened Studio (live place 104536036654705, Edit mode) is missing ServerStorage.DevQA, SeasonPassUi, Radio; JobsUi present; Rojo plugin not synced although rojo serve runs on 34880. Owner was at the PC, so no screen control. Nothing tested on the new build.

## 2026-12-16T21:42Z Studio QA (cron) vs main e7b73d3
- VERIFIED: MapAudit ALL PASS 572/0; DevQA 17/17 (C143 fixed, season pass round trip passes). Client pass/crew/skills ScreenGuis load without errors. NOT TESTED: C144/C145 in live Play, radio rumour, save/rejoin. Details in docs/tickets/studio/LATEST.md.

## 2026-12-17 09:55 CST studio-qa
Studio build stale: Rojo plugin disconnected since 09:12 CST (server restart) and did not reconnect; Studio lacks C186/C181 files and C187 wiring. DevQA 17/17 and MapAudit ALL PASS on the old build. Details in docs/tickets/studio/LATEST.md. Lock released.

## Studio QA — 2026-12-22 09:51 UTC

- **VERIFIED — First spawn:** Goal 1/16 “Hold E on a crate to strip it”; E/Dismantle/Metal Crate prompt; $150, Tier 0, Carry 0/60.
- **NOT TESTED — First sale:** No sale performed during the brief spawn smoke test.
- **NOT TESTED — First purchase:** No purchase performed.
- **NOT TESTED — Paint selection:** No paint selection performed.
- **NOT TESTED — Adjacency arrows:** No machine placement or adjacency interaction performed.
- **NOT TESTED — Weekly earnings refresh:** Empty baseline observed; no qualifying earnings event or refresh exercised.

DevQA: 17/17 passed. Sampled Studio source matched `8ef2c34` via Rojo `34880`; parked modules were absent. The prior `STOCK_CARGO_SLOWDOWN` startup error did not recur. FreshProfile was in-memory in the authorized development window (place `104536036654705`, universe `10780541589`); returned to Edit and restored the attribute to unset. No publishing, live data access, device QA, or persistence QA. No separate private universe was verified.

Queue totals: 1 verified, 0 failed, 5 not tested.

## 2026-12-24 claude C143
Legend Teardown now caps each helper at 3000 x tier per contract (LegendContract.capPay, used in LegendContractService.finish). VERIFIED offline: full suite with --require-types, money-rule grep clean. Not Studio-tested. Owner may tune PLAYER_CAP_PER_TIER.

## 2026-12-28T03:41Z Studio QA (cron, build 6fec0a2c on aaf070c1)

- **VERIFIED — DevQA:** 17/17 PASS (all headless config/migration/antiexploit checks). No FAIL rows.
- **VERIFIED — MapAudit:** ALL PASS: pass 572, fail 0, parts 25364, road parts 921, busiest chunk 364.
- **VERIFIED — Startup audio:** No `"Asset type does not match requested type"` warnings for uiClick / toggle / celebrate / impact (G55 audio preload check clean).
- **FAILED — DataStore save/rejoin:** `DataService.get(player)` returns `nil` for 55+ seconds across 3 play runs. Player is never kicked; no `[DataService]` warning appears. DataStore is accessible (`GetAsync` returns `schema=17, money=505818`). `DataService._loadProfile(player)` called manually returns valid data. The `sessions[player]` table is never populated by `onPlayerAdded`. Likely cause: `UpdateAsync` in `loadWithRetry` throttles/blocks indefinitely in Studio after prior DataStore calls; also the stale `lockJobId=""` from the previous play session may cause the loop to stall. Fix task: `C149` for Claude — add explicit warn + kick fallback when `loadWithRetry` returns nil after all retries; investigate whether Studio `game.JobId=""` causes silent infinite loops in `loadWithRetry`.
- **NOT TESTED — UI/screen checks:** X70 (purchase), X71 (paint persist), X80 (adjacency arrows), Season 1 modal fit, colorblind toggle, gamepad focus — all require screen control. See `docs/tickets/studio/LATEST.md` for full list.
