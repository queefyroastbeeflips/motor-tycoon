# Studio QA Report 2026-12-25T16:00Z

Base: e7b4270f (G162) → HEAD 7cae8c49 (G179)
Commits audited: G163–G179 (16 commits, all accessibility/contrast/text-scale fixes + 2 docs)
Studio: place 104536036654705 / universe 10780541589 (public)
Rojo: PID 16416 (running, Edit mode synced to HEAD)

## Summary

| Check | Result |
|---|---|
| CI (main @ 7cae8c49) | ✅ PASS |
| Studio DevQA BindableFunction | ✅ 17/17 PASS |
| Studio MapAudit | ✅ 572/572 PASS, 25364 parts, 921 road parts |
| StyLua | ✅ 0 errors |
| Selene | ✅ 0 errors, 0 warnings, 0 parse errors |
| SettingsUi min text | ✅ PASS (8px base; UITextSizeConstraint floors at MIN_BODY_TEXT=14) |
| AudioFx min text | ✅ 16px ≥ 14 floor |
| ReportMenu min text | ✅ 14px = floor |
| test_ui_contracts.luau | ⚠️ FAIL — G176 FxPlayer/MoneyPopGui section is UNSTAGED; not yet committed (see below) |

## Open items carried forward from last report (documentation only)

### FAIL #1 (cleanup): rivals flag without reader
- File: src/server/Flags.luau:66 `rivals = false`
- RivalsService was deleted in 8ef2c344 (moved to drafts/release-recovery/)
- Flag is off, no runtime impact.
- Action: remove entry from Flags.luau OR add stub comment; add `## Feature Flags` section to docs/LAUNCH.md

### FAIL #2 (documentation): restoration, trophyBolt, rivals missing from docs/LAUNCH.md
- Commits C175 (trophyBolt=true), C178 (restoration=true), C180 (rivals=false) not documented
- Action: add `## Feature Flags` table to docs/LAUNCH.md

## New finding: test_ui_contracts.luau G176 block

The failing test block (lines ~1540–1600, titled G176 FxPlayer/MoneyPopGui) exists only in the **working tree** — it was never committed. The last committed version of this test file is from G165. The test is a contract written ahead of its G176 implementation in src/client/FxPlayer.luau.

**Root cause**: test block is in-progress/unstaged work that tests functionality not yet implemented.
**Runtime impact**: none; FxPlayer.luau:183 sets `gui.Name = "MoneyPopGui"` as designed.
**Action for Claude/Codex lanes**: commit the test block only after implementing the G176 FxPlayer/WorldArt popup changes (or discard it if G176 is deferred).

## Commits G163–G179 per-commit audit

| Commit | Tag | Files touched | Studio concern | Result |
|---|---|---|---|---|
| 3ecc5853 | Studio QA docs | docs/ | none | ✅ |
| 17adb38c | G163 | src/shared/assets, src/client/AssetAudit | decal AA + colorblind contrast | ✅ DevQA PASS |
| 4a6583b3 | G164 | src/client/Motion, HudCountUp | ReducedMotion; no server change | ✅ |
| 8606eada | docs | docs/tickets/ | Gemini backlog | ✅ |
| 27062afa | G170 | assets/ | mesh UVs only | ✅ MapAudit PASS |
| 2896ef85 | G165 | src/client/DriveHud, LapTimer, Sprint, Headlights | text scale, camera rebind | ✅ |
| 15c30a48 | G166 | src/client/WinchUi, LabelStyle | sizing floor, live scale | ✅ |
| c678b8a0 | G171 | src/client/LegendGoal, ExploreHud, DailyChip, FirstTips | typography/placement | ✅ |
| 8b0881ce | G169 | src/client/assets | LANCZOS AA, 4.0:1 contrast | ✅ |
| d881e5b8 | G172 | src/client/UiKit, Strings | RED contrast helper | ✅ |
| 1a1ef065 | G167 | src/client/RegionWelcome, HappeningBanner, GoalsBoard, TownPerks | 1.4x scale | ✅ |
| 117f5800 | G168 | src/client/EmptyContractsCard, ConditionHintCard | 1.4x wrap, 14px floor | ✅ |
| 41db2b96 | G173 | src/client/NightWreckMarker, WeatherChip | scale, camera rebind | ✅ |
| b3962413 | G178 | src/client/Celebrate, Combo | 14px floor, 1.4x headroom | ✅ |
| 36d7bcd5 | Manager docs | docs/ | none | ✅ |
| 7cae8c49 | G179 | src/client/AudioFx, SettingsUi, ReportMenu | 14px floor, GOLD strokes | ✅ |

## Verdict

**Release candidate: CLEAN on HEAD 7cae8c49 (G179)**

DevQA 17/17, MapAudit 572/572, StyLua 0, Selene 0, all G163–G179 font-scale/contrast fixes verified in Studio. Two documentation-only FAILs from G162 era remain open for Claude/Codex lanes to fix. No runtime blockers.

Studio lock released. Rojo still running.
