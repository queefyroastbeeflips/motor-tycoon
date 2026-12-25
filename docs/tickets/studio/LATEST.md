# Studio QA Report — 2026-12-25T12:49Z

**Base commit (last report):** `67181222` (G147)
**HEAD:** `e7b4270f` (G162)
**Commits audited:** G149–G162 (13 commits in src/tests/assets)
**CI:** ✅ e7b4270f → success

---

## ✅ PASS — Studio DevQA (Play mode)
**DevQA BindableFunction: 17/17 PASS**
All service checks, remote contracts, rate limits, Ledger routing and DataStore guards passed.

## ✅ PASS — MapAudit
**572/572 parts pass, 0 fail**

## ✅ PASS — UiAudit (client)
**191 buttons, 0 small (<44px), 0 scroll traps**
Triggered via `player:SetAttribute("RunUiAudit", ...)`.

## ✅ PASS — Offline test suite
`python tools/run_tests.py --require-types` → all PASS (exit 0)

## ✅ PASS — Linting
- StyLua: 0 errors
- Selene: 0 errors, 0 warnings, 0 parse errors

---

## ✅ PASS — G149–G162 Studio Source Verification

| Commit | Description | Studio check | Result |
|--------|-------------|--------------|--------|
| G149 | MapScreen & Minimap PreferredTextSize | MapScreen `PreferredTextSize` ✅, Minimap `PreferredTextSize` ✅ | PASS |
| G150 | StatsUi PreferredTextSize | `PreferredTextSize` ✅ | PASS |
| G151 | SettingsUi PreferredTextSize | `PreferredTextSize` ✅ | PASS |
| G152 | Yard/route/parts PreferredTextSize | BuildUi `applyTextScale`+`PreferredTextSize` ✅, RouteUi ✅, PartsUi ✅, DecorUi ✅ | PASS |
| G153 | Map art colorblind contrast | MapZones `colorblind-safe` comment ✅, MapScreen `Palette` ✅ | PASS |
| G154 | JobsUi/RollUi PreferredTextSize | JobsUi ✅, RollUi ✅ | PASS |
| G156 | AudioFx/Fx/FxPlayer/Celebrate ReducedMotion debounce | AudioFx `CUE_MIN_GAP` ✅, Fx `reducedMotion`/`isReduced` ✅, FxPlayer `ReducedMotion` ✅, Celebrate `ReducedMotion` ✅ | PASS |
| G157 | MapZones colorblind pattern badges | MapScreen `patternSpec` ✅, MapZones `patternSpec`+`colorblind-safe` ✅; Minimap uses MapZones module (no direct patternSpec call — expected) | PASS |
| G158 | Season 1 modals PreferredTextSize | SeasonPassUi ✅, QuestUi ✅ | PASS |
| G159 | Crew/Convoy/Trade/Auction UIs | CrewUi ✅, AuctionUi ✅ | PASS |
| G160 | Mesh regeneration (asset-only + CarMeshes) | CarMeshes `DumpTruck` ✅ | PASS |
| G161 | Popups/toasts/right-HUD boards | ComebackPopup ✅, PassToast ✅, EventResult ✅, CarShowBoard ✅, WeeklyBoard ✅ | PASS |
| G162 | MenuToggle/Starter/Guide/YardPrompts | MenuToggle `PreferredTextSize`+`CurrentCamera` ✅, Guide `PreferredTextSize` ✅, Starter ✅, YardPrompts `PreferredTextSize`+`compact` ✅ | PASS |

---

## ⚠️ FINDINGS — 2 Source-Level Issues (not release blockers)

### 1. FAIL: `rivals` flag has no reader in src
- `src/server/Flags.luau` line 66: `rivals = false, -- C180: rival scavengers`
- `src/server/Services/RivalsService.luau` was **deleted** in `8ef2c344` ("Restore clean release build") and moved to `drafts/release-recovery/`.
- The flag is off (`false`) so it has no runtime impact.
- **Action for Claude/Codex:** Either remove the `rivals` entry from Flags.luau (cleanest), or add a stub reader comment if the feature is kept for future. Document in `docs/LAUNCH.md` under the flags section if keeping.

### 2. FAIL: `restoration`, `trophyBolt`, `rivals` missing from `docs/LAUNCH.md`
- `python tools/check_all.py` → FAIL `flags in launch plan`
- Three flags in `src/server/Flags.luau` are not documented in `docs/LAUNCH.md`:
  - `restoration` (C178, `true`) — `BarnService.luau` does restoration steps but doesn't read this flag; flag is a no-op
  - `trophyBolt` (C175, `true`) — read in `TrophyBoltService.luau`; just missing from LAUNCH.md docs
  - `rivals` (C180, `false`) — service was pulled back to drafts (see #1 above)
- **Action for manager/Claude:** Add a `## Feature Flags` section to `docs/LAUNCH.md` documenting these three entries, their commit, default state, and owning service.

---

## ⚠️ NOTE — `FAIL Ledger in Shared` in console
Console output shows `DevQA: 9 PASS, 1 FAIL / FAIL Ledger in Shared`. This message is from a **stale plugin** running in Studio (not from `src/server/Services/DevQAService.luau`, which has no such check and scored 17/17 via BindableFunction). `Ledger` is correctly in `src/server/Services/Ledger.luau` (server-only), not Shared — this is expected architecture. The plugin's structural check is outdated and can be ignored. No source change needed.

---

## Suggested next tasks for MANAGER_READY.md

**## Studio QA (next run):**
- After manager/Claude addresses the flag issues above, run `python tools/check_all.py` again to confirm 0 FAILs
- Verify `docs/LAUNCH.md` now documents all Flags.luau entries

**Handoff to manager:**
- Both FAILs from `check_all.py` are **documentation/cleanup only** — no gameplay or save impact
- Release candidate `e7b4270f` is clean: CI green, DevQA 17/17, MapAudit 572/572, UiAudit 191/0/0, all linters pass
- Rojo is running (PID 16416), Studio is synced to HEAD
