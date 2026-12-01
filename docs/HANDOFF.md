# Handoff / Dev Log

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
Found by reading SalvageService after a wreck gave 517 cargo weight in a test: dismantleStep had no Depleted check, so extra steps after the last stage each rolled and paid rewards again, and stacked respawn timers. Fix: reject steps on a Depleted object. Lint passes (0 errors). NOT yet re-run in Studio; to verify, DevDismantle a wreck with 10 steps and expect cargo weight under ~90. Next restart of the playtest picks it up.

## 2026-12-01 (scheduled run, partly blocked: no code changes)

Update (after the user pointed the run at the DayzServerCloset device, which has the repo, git, rojo, stylua, selene): stylua src exit 0 (no changes), selene 0 errors / 1 old warning, rojo build OK (mt.rbxlx in %TEMP%). The hung Studio was killed and `rojo serve` started, but computer use was then locked by another Claude session, so Studio was NOT reopened and the depleted-salvage fix is STILL NOT verified in a playtest. Rojo serve may still be running on the PC (stop it if unwanted).

Original (first attempt, before the shell was found): no code written this run.

Why:
- This run had no usable shell on the PC. Remote Desktop Commander's online devices (ServerPC, DayzServerCloset) are other machines; the PC (desktop-5t4pk2a) was not among them. Computer use only grants PowerShell/terminals in click-only mode, so stylua, rojo and git could not be run.
- Roblox Studio showed an old playtest (Server view, from before the depleted-salvage fix, so it does not contain the fix). It did not respond to the Stop click for about 10 s (screen and clock unchanged), so it looks hung; I did not kill it.
- Item check: the trailer/cargo and yard-plot items listed as next are already DONE per the sections above; nothing new to start there.

Incidental observation (stale session, weak evidence): the Studio client log showed "[TOAST] Cargo Spill has ended." so the event end toast fires at least once. Cleanup of crates/beacon was not checked.

Still pending (unchanged):
1. Verify the depleted-salvage fix: restart Play, DevDismantle a wreck with 10 steps, expect cargo weight under ~90.
2. Run stylua on src and selene; commit docs/HANDOFF.md (this note is written to the PC folder but NOT committed, no git access).
3. Two-player test, real DataStore test on a published place (user publishes), mobile/controller layout.
To unblock future scheduled runs: connect the PC's Desktop Commander device (MainPC was offline 6h) so a real shell is available.
