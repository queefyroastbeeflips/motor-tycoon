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
