# Studio QA Report 2026-12-28T06:45Z

- **Scheduled run:** 2026-12-28 00:40 CST.
- **Main reviewed:** `2fcf8033` (G175: fix make_skin_textures Pillow deprecation, decal straight-alpha AA, and SkinSwatches sync). `src/` changes: FxPlayer, PassUi, SeasonPassUi, WorldArt, test_ui_contracts.
- **Studio build:** PlaceId `104536036654705`, Rojo synced (rojo.exe running on port 34880). FxPlayer confirmed present at 457/458 lines matching repo — G175 is live in Studio.
- **DataStore store:** `PlayerData_v1_TEST`. GameId=10780541589, JobId="" (Studio).

## Checks

| # | Check | Result | Evidence |
|---|-------|--------|----------|
| 1 | DevQA 17/17 headless | **VERIFIED** | 17 of 17 PASS. All checks identical to previous run: TruckHelp recall fee, radio clue, wreck story, rope strain, town rep, comeback bonus, kill switch, Good Samaritan, MoveGuard grace, Happenings theme (Rescue Week), schema 17 wear, server health rules, anti-exploit 10-min session, Season 1 progress round-trip, season pass XP thresholds (level 1 at 310), yard crew hire rules (tier 3, fee 25000), next goal line ($1,500). |
| 2 | MapAudit server startup | **VERIFIED** | SUMMARY ALL PASS: pass 572, fail 0, parts 25364, busiest chunk 364, road parts 921. Identical to previous run; no regression from G175. |
| 3 | Startup Output: clean (no asset-type errors) | **VERIFIED** | Zero `"Asset type does not match requested type"` warnings. Output clean on Play. G175 changes (FxPlayer, PassUi, SeasonPassUi, WorldArt) introduced no new asset errors. |
| 4 | G175 scripts present in Studio (FxPlayer, PassUi, SeasonPassUi, WorldArt) | **VERIFIED** | All four G175-modified scripts present in Edit: FxPlayer 458 lines, PassUi 424 lines, SeasonPassUi 416 lines, WorldArt 839 lines. Rojo sync confirmed current. |
| 5 | DataStore save/rejoin round trip (C149 retest) | **FAILED** | `DataService.get(player)` returns `nil` after 35s, same as previous run (03:41Z). No `[DataService]` warn in Output. GameId=10780541589 (non-zero), storeOverride=nil — DataStore code path is active. JobId="" in Studio triggers the existing empty-lock bug. C149 fix has NOT yet merged. `loadWithRetry` silently times out, player never kicked. |
| 6 | UI ScreenGuis / modal panels (G55–G107 queue) | **NOT TESTED** | Requires Play + screen control or device emulator. Studio MCP viewport is 1x1. No change since last run — deferred to Claude screen-control session. |
| 7 | X70 first purchase cash deduction | **NOT TESTED** | Requires Play + UI interaction (DataService.get() returns nil — cannot test cash flow until C149 fixed). |
| 8 | X71 paint selection persistence | **NOT TESTED** | Requires Play + UI interaction + working session. Blocked by C149. |
| 9 | X80 adjacency arrows clear on move | **NOT TESTED** | Requires Play + UI interaction + working session. Blocked by C149. |

## DataStore save/rejoin failure — full detail (unchanged from 03:41Z run)

**Root cause confirmed:** Studio `game.JobId = ""`. DataService `loadProfile` queries DataStore via `UpdateAsync` but `loadWithRetry` returns nil silently after all retries. No warn, no kick. `sessions[player]` never populated.

**C149 status:** NOT yet merged into `main`. The fix (add `[DataService] no session after X retries — kicking` warn + explicit kick) was queued for Claude lane in the previous run; it has not appeared in the last commit log.

## Failures for lanes

- **[Claude] DataStore session-load stuck silently (C149, not yet fixed)** — `DataService.get(player)` = `nil` throughout Play (now observed across 4 total runs). No kick, no warn. `src/server/Services/DataService.luau` → `loadWithRetry` / `onPlayerAdded`. Repro: start Play with published place (GameId=10780541589) in Studio, check `require(game.ServerScriptService.Server.Services.DataService).get(Players:GetPlayers()[1])` after 30s. Expected: data loaded with `money >= 0`. Seen: `nil` indefinitely. Required fix: (a) add `warn("[DataService] no session after X retries — kicking %s", player.Name)` and `player:Kick(...)` in `onPlayerAdded` when `loadWithRetry` returns nil, (b) investigate why `UpdateAsync` silently times out in Studio when GameId ≠ 0 and JobId = "".

## Checks NOT attempted (need screen control or specific assets)

- X70 (first purchase: cash deducted, vehicle appears) — blocked by C149 (session nil)
- X71 (paint selection persists on reopen) — blocked by C149
- X80 (adjacency arrows clear on move) — blocked by C149
- Season 1 modal UI checks (G55–G107 queue) — need viewport + screen control
- G56 vehicle mesh seat/arch clearance — needs Parker to import OBJ files first
- G64 / G89 store art uploads — owner action required (Creator Hub)
- Gamepad focus checks (G82, G83, G93, etc.) — need gamepad hardware + screen control

## Needs screen control

- UI panel size and touch-target checks at 360×640 / 640×360 / 1920×1080
- Colorblind Safe live palette toggle with panels open
- G62 Garage TurntableViewport spin test
- G60 ModerationOn ReportOpen clearance check
- G66–G107 Season 1 modal and HUD checks

## Suggested next checks

1. **[Priority 1 — Claude C149]** Merge the C149 DataStore silent-kick fix. After fix: re-run save/rejoin test (Play, check `DataService.get().money` after 10s, stop Play, Play again, confirm cash persisted).
2. **[Priority 2 — Claude session]** Once session loads: run X70 (first purchase), X71 (paint persist), X80 (adjacency arrows).
3. **[Priority 3 — Parker screen-control session]** UI panel checks G55–G107 (Season 1 modals, Colorblind Safe toggle, Garage turntable, mobile 360×640 targets).
