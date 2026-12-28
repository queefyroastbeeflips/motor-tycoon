# Studio QA Report 2026-12-28T03:41Z

- **Scheduled run:** 2026-12-27 21:40 CST.
- **Main reviewed:** `6fec0a2c` (docs-only commit on top of `aaf070c1`). No `src/`/`tests/`/`assets/` changes since the previous report's baseline — but the Studio QA queue had un-attempted items so the run proceeded.
- **Studio build:** `PlaceId 104536036654705`, Rojo synced (rojo.exe running on port 34880). Confirmed `AudioFx` present and matches repo `src/client/AudioFx.client.luau` header — Gemini commits G165–G179 are present in Studio.
- **DataStore store:** `PlayerData_v1_TEST` (correct). `GameId=10780541589`.

## Checks

| # | Check | Result | Evidence |
|---|-------|--------|---------|
| 1 | DevQA 17/17 headless | **VERIFIED** | 17 of 17 PASS: TruckHelp recall fee, radio clue, wreck story, rope strain, town rep, comeback bonus, kill switch, Good Samaritan, MoveGuard grace, Happenings theme, schema 17 wear, server health rules, anti-exploit 10-min session, Season 1 progress round-trip, season pass XP thresholds, yard crew hire rules, next goal line |
| 2 | MapAudit server startup | **VERIFIED** | SUMMARY ALL PASS: pass 572, fail 0, parts 25364, busiest chunk 364–365, road parts 921. Zero failures. |
| 3 | Startup Output: clean (no asset-type errors) | **VERIFIED** | No `"Asset type does not match requested type"` warnings for uiClick / toggle / celebrate / impact (G55 audio preload check). Output clean on first Play. |
| 4 | DataStore save/rejoin round trip | **FAILED** | `DataService.get(player)` returns `nil` for 55+ seconds across 3 play runs. Player is not kicked; no DataService warning appears in Output. Root cause: DataStore `UpdateAsync` appears throttled/stuck — the MCP execute_luau calls to `GetAsync` and `_loadProfile` consumed the Studio DataStore rate budget during the first run. On the third run (no probing) the same failure persisted, suggesting the stale `lockJobId=""` left by the previous play session may be causing `loadWithRetry` to loop silently beyond the 6-attempt × 5s budget. Manual `DataService._loadProfile(player)` returned `money=505818, schema=17` confirming the DataStore record is valid and accessible. The session table is never populated, so `DataService.get()` permanently returns nil for this player in Studio. |
| 5 | Startup audio preload triage (G55 / Gemini 2026-12-23) | **VERIFIED** | Zero asset-type errors in Output during Play 1. |
| 6 | UI ScreenGuis in StarterGui | **NOT TESTED** | StarterGui is empty in Edit mode (expected — client scripts create ScreenGuis at runtime). UI panel checks require Play + screen control. |

## DataStore save/rejoin failure — full detail

**Symptom:** `DataService.get(player)` returns `nil` throughout a Play session. Player is never kicked. No `[DataService]` warning appears in Output.

**Evidence from probing:** `store:GetAsync('Player_471640597')` returns a valid record (`schema=17, money=505818, lockJobId="", lockTime=<current>`). `DataService._loadProfile(player)` called manually returns `money=505818`. The `sessions[player]` table never gets populated by `onPlayerAdded`.

**Likely root cause:** Studio `game.JobId` is `""`. The stored `lockJobId` is also `""`. In `loadProfile`, the lock check is `if old.lockJobId and old.lockJobId ~= game.JobId` — `""` is falsy in Lua, so the lock check is bypassed and `locked` stays false. However, `loadWithRetry` still returns `nil` and no warning is emitted. The `UpdateAsync` calls appear to block/throttle indefinitely in the MCP Studio environment after multiple consecutive DataStore calls during the same Studio session. The player is left without a session but is not kicked.

**Impact:** In Studio play, the player's data is never loaded. Any gameplay that depends on `DataService.get()` (cash, inventory, vehicles, tier) returns nil and would error or use defaults. This is the main DataStore round-trip test: **FAILED**.

**Owning lane:** Claude (`DataService` → `src/server/Services/DataService.luau`). Fix: add an explicit `[DataService] no session after X retries — kicking` warning so the failure is visible, and investigate why `UpdateAsync` does not complete or timeout in Studio after prior DataStore calls in the same session. Consider adding a watchdog that checks if `sessions[player]` is nil after `LOAD_ATTEMPTS * LOAD_WAIT` seconds and kicks with a clear message.

## Failures for lanes

- **[Claude] DataStore session-load stuck silently** — `DataService.get(player)` returns `nil` throughout Play (observed across 3 runs). No kick, no warning. `src/server/Services/DataService.luau` → `loadWithRetry` / `onPlayerAdded`. Repro: start Play with the published place in Studio, check `DataService.get(Players:GetPlayers()[1])` after 30s. Expected: data loaded with `money >= 0`. Seen: `nil` indefinitely. Suggested fix: add a warn + kick fallback when `loadWithRetry` returns nil after all retries, so the failure is visible. Also investigate whether `UpdateAsync` deadlocks in Studio after prior calls exhaust the DataStore budget.

## Checks NOT attempted (need screen control or specific assets)

- X70 (first purchase: cash deducted, vehicle appears) — needs Play + UI interaction
- X71 (paint selection persists on reopen) — needs Play + UI interaction
- X80 (adjacency arrows clear on move) — needs Play + UI interaction
- Season 1 modal UI checks (G55–G164 queue) — need viewport + screen control
- G56 vehicle mesh seat/arch clearance — needs Parker to import OBJ files first
- G64 / G89 store art uploads — owner action required (Creator Hub)
- Gamepad focus checks (G82, G83, G93, etc.) — need gamepad hardware + screen control

## Needs screen control

- UI panel size and touch-target checks at 360×640 / 640×360 / 1920×1080 (G55 Season 1 badges, GaragePanel, all subsequent G-checks)
- Colorblind Safe live palette toggle with panels open
- PreferredTextSize=Largest overflow checks

## Suggested next checks

1. Reproduce `DataService.get() = nil` failure after Claude fixes the silent kick path; re-run save/rejoin test.
2. After fix: earn cash in Play, stop Play, start Play again, verify `DataService.get().money` increased.
3. Check for the stale lock pattern: verify `lockJobId` is properly set to `game.JobId` (non-empty on live) and cleared on release.
