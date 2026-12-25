# Studio QA — Run Report
**Run time:** 2026-12-25T09:41Z (cron, automated)
**Branch:** main @ 95d90f85 (HEAD, up to date with origin)
**Studio:** place 104536036654705, universe 10780541589 (public)
**Rojo:** PID 16416 (running since 2026-12-18, live sync active)
**DevQA:** 17/17 PASS
**MapAudit:** 572 pass / 0 fail
**Output errors:** 0 (2 stale AssistantCommand errors from MCP slot — pre-existing, not game code)
**UiAudit:** 0 small buttons (<40 px), 0 scroll traps

---

## Scope of this run

Previous run: 2026-12-25T06:40Z (G126–G140+C143 source-verified @ 746b2aea). Since then, Gemini completed **G141–G147** (commits `bb6f3416`..`8ea1da54`, 7 commits). This run source-verified G141–G147 against live Studio.

---

## Results: G141–G147 source verification

| Ticket | Commit | Verified | Notes |
|--------|--------|----------|-------|
| G141 | bb6f3416 | ✅ | AuctionUi/TradeUi/ConvoyUi Strings.t keys + wireFeedback + NextSelection focus restore; GamepadFocus present in Client |
| G142 | d943c4e5 | ✅ | 11 prop_*.obj bmesh cleanup (Crate_Frame, CrewTrophy, EngineHoist, Forklift x2, PressWreck, ScrapBin, Shack, SignPost, TyreStack, WaterTank); asset-only |
| G143 | d8791017 | ✅ | HudBar/DailyChip/HudDock/CosmeticNext PreferredTextSize signal connect; GuiService.PreferredTextSize listeners present in all 4 scripts |
| G144 | 4ea73fa2 | ✅ | 23 badge_*.png supersampled AA regen; art-only; no src changes |
| G145 | c5b63c4c | ✅ | GarageInspect/ShopCardHelper PreferredTextSize + scrollIntoView; ShopCardHelper.connectScrollIntoView + scrollIntoViewOffset present; GarageInspect PreferredTextSize signal connect ✅ |
| G146 | 95d90f85 | ✅ | DriveHud/Headlights/Sprint/WinchUi UIStroke high-contrast + compact touch bottom-right clearance; UIStroke instances present in all 4 scripts |
| G147 | 8ea1da54 | ✅ | store/banner_1920x1080.png, frame_1–3,5–7_*.png supersampled AA + frame_7_season1_dustbowl.png added; art-only |

**7/7 source-verified ✅ — 0 OWNER items in this batch**

---

## Structural checks (all pass)

**G67 Remote audit (carry-over — still passing):**
- `PassAction` ✅, `CrewAction` ✅ in Remotes.NAMES
- Display-only remotes correctly absent ✅
- WeeklyBoardService ✅ in Server.Services

**Audio preload (carry-over — still passing):**
- All 4 sound IDs present (uiClick 120095615441688, toggle 101600514617108, celebrate 139913402154578, impact 87396909371715) ✅
- 0 "Asset type does not match" warnings ✅

**New services (G143-G146 carry-over structural):**
- SeasonPassService ✅, YardCrewService ✅, LegendContractService ✅ all present in Server.Services

**G141–G146 client structural (14/14):**
- AuctionUi ✅, TradeUi ✅, ConvoyUi ✅, HudBar ✅, DailyChip ✅, HudDock ✅, CosmeticNext ✅, GarageInspect ✅, ShopCardHelper ✅, DriveHud ✅, Headlights ✅, Sprint ✅, WinchUi ✅, Strings ✅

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

`[studio-qa] 2026-12-25T09:41Z: DevQA 17/17 PASS, G141-G147 source-verified (7 items, 7 Gemini). UiAudit 0 small buttons 0 scroll traps. 0 new OWNER items. 6 prior OWNER items still queued.`
