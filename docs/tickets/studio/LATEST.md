# Studio QA — Run Report
**Run time:** 2026-12-25T06:40Z (cron, automated)
**Branch:** main @ 746b2aea (HEAD, up to date with origin)
**Studio:** place 104536036654705, universe 10780541589 (public)
**Rojo:** PID 16416 (running since 2026-12-18, live sync active)
**DevQA:** 17/17 PASS
**MapAudit:** 572 pass / 0 fail
**Output errors:** 0 (2 stale AssistantCommand errors from MCP slot — pre-existing, not game code)
**UiAudit:** 0 small buttons (<40 px), 0 scroll traps

---

## Scope of this run

Previous run: 2026-12-25T03:41Z (G105–G125 source-verified @ b392a8b9). Since then, Gemini completed **G126–G140** (commits `6df40962`..`fd3a3df5`, 15 commits) and Claude completed **C143** (LegendContractService payout cap). This run source-verified G126–G140 and C143 against live Studio.

---

## Results: G126–G140 + C143 source verification

| Ticket | Commit | Verified | Notes |
|--------|--------|----------|-------|
| G126 | 6df40962 | ✅ | AudioFx/Headlights/Sprint UiKit.enforce + wireFeedback; engine-loop pitch toggle; strict; present in Client |
| G127 | 73548cdd | ✅ | make_map_art padded PNG regen; art-only commit, no src changes |
| G128 | 0be22c47 | ✅ | Starter/MenuToggle/BuildUi; D-pad focus restore; 360x640 thumb-zone clearance; present in Client |
| G129 | e57487de | ✅ | store/*.png supersampled AA; art-only; no src changes |
| G130 | 1309e85f | ✅ | DecorUi/ModerationUiHelper Strings keys + Decor SFX; present in Client |
| G131 | 7e599f43 | ✅ | lod_budget bmesh repair — 56 degen tris & 5 zero normals fixed; asset-only |
| G132 | 999553f0 | ✅ | DailyChip/Guide/Celebrate 360x640 & 640x360 layout; test_hud_polish Sec 7; present in Client |
| G133 | 1d57b353 | ✅ | CarMeshes/WheelMeshes/IconSheet/Badges ID normalization; Shared config present |
| G134 | 832cf8c9 | ✅ | WinchMarkers/LabelStyle/WorldArt/FxPlayer >=14px text, PreferredTextSize; present in Client |
| G135 | 67e4b14f | ✅ | render_previews emission/TyrePile/TyreStack fixes; art/tool-only |
| G136 | 04b54e4c | ✅ | Motion.emit/tween/burst & HudCountUp non-finite/overflow/ReducedMotionEnabled guards; present in Client; MAX_DURATION=0.4 confirmed |
| G137 | 10c923e7 | ✅ | Starter/MenuToggle/BuildUi gamepad D-pad + 360x640; present in Client |
| G138 | 64e3205c | ✅ | car_kit/wreck_kit bmesh cleanup 10588 dup verts + 13554 degen faces removed; asset-only |
| G139 | 05a7659c | ✅ | ExploreHud/LapTimer/RegionWelcome/HappeningBanner 360x640/640x360 + live palette; all present in Client |
| G140 | fd3a3df5 | ✅ | lod_budget contact sheet; 63/63 LODs grounded (Max |dMinY|=0.00000); asset/tool-only |
| C143 | (C range) | ✅ | LegendContractService payout cap confirmed; routes through Ledger + Tiers + LegendContract config; present in Server.Services |

**15/15 source-verified ✅ — 0 OWNER items in this batch**

---

## Structural checks

**G67 Remote audit (carry-over — still passing):**
- `PassAction` ✅, `CrewAction` ✅ in Remotes.NAMES
- Display-only remotes correctly absent ✅
- WeeklyBoardService ✅ in Server.Services

**Audio preload (carry-over — still passing):**
- All 4 sound IDs present (uiClick 120095615441688, toggle 101600514617108, celebrate 139913402154578, impact 87396909371715) ✅
- 0 "Asset type does not match" warnings ✅

**Test suite (repo):**
- 163 lines matched `^(PASS|FAIL|ERROR)` — 0 FAIL, 0 ERROR ✅
- `python tools/run_tests.py --require-types` exit 0 ✅

---

## Remaining OWNER items (unchanged from prior run)

1. **G109** — Place Prop_Container / prop LODs in Studio, verify minY = 0.000
2. **G113** — Review cars_narrow Blender clearance sheets before narrow-car upload
3. **G114** — Review Prop_Crate.png, verify zero Z-fighting on Crate_Planks/Frame OBJs
4. **G115** — Place Forklift + UtilityTrailer in Studio, verify zero carriage/rail Z-fighting
5. **G120** — Verify 27 Wreck_*D{1,2,3}_LOD.obj swap distance in Studio Play
6. **G122** — Upload icons_sheet.png to Creator Hub, fill IconSheet.SHEET_ID, then re-verify in Studio

---

## Carry-over blocked (no change)

- **G78 / G79** — Awaiting Claude remotes
- **X70 / X71 / X80** — Require Parker in live session (first-purchase, paint sync, stale arrows)
- **G56 + C103** — GameLite meshes: awaiting Parker import of cars_game_lite/*.obj and CarMeshes.IDS fill
- **G55** — Vehicle Icons Atlas: awaiting Creator Hub upload + IconSheet.SHEET_ID fill
- **G58** — Storm Visuals: requires Weather=Storm trigger in Play with Parker
- **G60 / G63** — Moderation + MapScreen rescue pins: specific game-state triggers (WinchActive, BarnReady) with Parker
- **G64 / G89** — Store art frames: awaiting Parker upload to Creator Hub slots 1–7

---

## Board entry

`[studio-qa] 2026-12-25T06:40Z: DevQA 17/17 PASS, G126-G140+C143 source-verified (16 items, 15 Gemini + 1 Claude). UiAudit 0 small buttons 0 scroll traps. 0 new OWNER items. 6 prior OWNER items still queued. G78/G79 still awaiting Claude remotes.`
