# Studio QA — Run Report
**Run time:** 2026-12-25T03:41Z (cron, automated)
**Branch:** main @ b392a8b9 (HEAD, up to date with origin)
**Studio:** place 104536036654705, universe 10780541589 (public)
**Rojo:** PID 16416 (running since 2026-12-18, live sync active)
**DevQA:** 17/17 PASS
**MapAudit:** 572 pass / 0 fail
**Output errors:** 0
**UiAudit:** 0 small buttons (<44 px), 0 scroll traps

---

## Scope of this run

Previous run: 2026-12-25T00:40Z (G103 source-verified). Since then, Gemini completed **G105–G125** (commits `437e8c62`..`b392a8b9`, 25 commits). This run source-verified all G105–G125 items.

---

## Results: G105–G125 source verification

| Ticket | Commit | Verified | Notes |
|--------|--------|----------|-------|
| G105 | 437e8c62 | ✅ | JobsUi/RollUi/SettingsUi/ReportMenu/WinchUi — all LocalScripts present in Client |
| G106 | 0cefac0f | ✅ | DriveHud/LapTimer/Sprint/Celebrate/Combo/MenuToggle — all present; DriveHud has onPaletteChanged at line 83 |
| G107 | b1959b00 | ✅ | Guide/NightWreckMarker/WeatherChip/WinchMarkers — all present in Client |
| G108 | 53b458e9 | ✅ | JobsUi/RollUi/SettingsUi/ReportMenu/PartsUi/DecorUi — all present in Client |
| G109 | 99732ca9 | OWNER | assets/previews/Prop_Container.png and prop LODs — visual Studio placement requires Parker |
| G110 | e4c3f5e2 | ✅ | PassUi/StatsUi/Starter present in Client |
| G111 | 4125949a | ✅ | CarShowBoard/EventResult/TownPerks/GoalsBoard present in Client |
| G112 | 829ff751 | ✅ | test_strings, test_string_keys, test_ui_contracts, test_ui_audio all present in repo |
| G113 | c538b197 | OWNER | Blender clearance sheets — visual review by Parker before Creator Hub upload |
| G114 | 3357fbae | OWNER | assets/previews/Prop_Crate.png — visual review by Parker |
| G115 | 8adabf10 | OWNER | Forklift/UtilityTrailer Studio placement — Parker to verify zero Z-fighting |
| G116–G119 | a3e890b8–ec04c661 | ✅ | StatsUi/GarageInspect/ShopUi/ContractsUi/YardPanel/CodexPanel/PaintPanel/AuctionUi/TradeUi/ConvoyUi/LegendGoal/TruckHelp all present |
| G120 | 762648a6 | OWNER | 63/63 Wreck LOD OBJs — mesh/LOD swap visual check requires Parker |
| G121 | 842cd7c9 | ✅ | MapScreen/RouteUi present; UiAudit LocalScript present (G124) |
| G122 | 66987c2f | OWNER | icons_sheet.png tile check — visual and Creator Hub upload requires Parker |
| G123 | 7893bf65 | ✅ | AuctionUi/TradeUi/ConvoyUi strings + SFX — test_ui_audio present |
| G124 | 6d733397 | ✅ | UiAudit LocalScript present in Client; RunUiAudit (Server Play) → 0 small buttons, 0 scroll traps |
| G125 | b392a8b9 | ✅ | WeeklyBoardHelper has rightBoardWidth + rightBoardPlacement; WEEKLY_* Strings present |

---

## Structural checks

**G67 Remote audit:**
- `PassAction` ✅ in Remotes.NAMES (SeasonPassService.luau:140)
- `CrewAction` ✅ in Remotes.NAMES (YardCrewService.luau:113)
- Display-only (ClaimSeasonReward / ClaimQuestReward / HireCrewMember / UpgradeSkill) ✅ absent (correct)
- SeasonPassService ✅ in Server.Services
- YardCrewService ✅ in Server.Services
- WeeklyBoardService ✅ in Server.Services (G125)

**Audio preload:**
- All 4 sound IDs present in Shared config (uiClick 120095615441688, toggle 101600514617108, celebrate 139913402154578, impact 87396909371715) ✅
- 0 "Asset type does not match" warnings in Output ✅

**DataStore:**
- Studio API services enabled — DataStore accessible ✅
- storeOverride: nil (live DataStore path) — OK for studio test

**Test suite (repo):**
- test_ui_contracts.luau ✅
- test_ui_contrast.luau ✅
- test_ui_audio.luau ✅
- test_weekly_board.luau ✅
- test_string_keys.luau ✅
- All other expected tests present ✅

---

## Remaining OWNER items (require Parker in-session)

These queue items require manual visual inspection or Creator Hub upload. Studio QA can verify post-upload.

1. **G109** — Place Prop_Container / prop LODs in Studio, verify minY = 0.000
2. **G113** — Review cars_narrow Blender clearance sheets before narrow-car upload
3. **G114** — Review Prop_Crate.png, verify zero Z-fighting on Crate_Planks/Frame OBJs
4. **G115** — Place Forklift + UtilityTrailer in Studio, verify zero carriage/rail Z-fighting
5. **G120** — Verify 27 Wreck_*D{1,2,3}_LOD.obj swap distance in Studio Play
6. **G122** — Upload icons_sheet.png to Creator Hub, fill IconSheet.SHEET_ID, then re-verify in Studio

---

## Carry-over from prior runs (no change this run)

- **X70 / X71 / X80** — first-purchase cash flow, paint sync, stale arrows: no player available for full rejoin test; ProjectEvolution joined but profile did not load in this test session. Owner to test with real session.
- **G56 + C103** — GameLite vehicle meshes: waiting for Parker to import cars_game_lite/*.obj and fill CarMeshes.IDS
- **G55 Vehicle Icons Atlas** — waiting for Creator Hub upload and IconSheet.SHEET_ID fill
- **G58 Storm Visuals** — requires Weather=Storm trigger in Play; needs Parker to test
- **G60 / G63** — Moderation + MapScreen rescue pins: requires specific game-state triggers (WinchActive, BarnReady) with Parker in session
- **G64 / G89** — Store art frames: awaiting Parker upload to Creator Hub slots 1–7
- **G78 / G79** — Awaiting Claude remotes (noted in Gemini LATEST.md across multiple runs)

---

## Board entry

`[studio-qa] 2026-12-25T03:41Z: DevQA 17/17 PASS, G105-G125 source-verified (21 items). UiAudit 0 small buttons 0 scroll traps. G67 remotes OK. 6 owner-visual items queued (G109/G113/G114/G115/G120/G122). G78/G79 still awaiting Claude remotes.`
