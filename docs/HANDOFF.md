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
2. Starter pickup + utility trailer, cargo loading.
3. Player yard plots, grid placement.
4. Real DataStore test after publishing a test place; consider ProfileStore.
5. Machine animation and physical input/output areas.
6. Two-player test.
