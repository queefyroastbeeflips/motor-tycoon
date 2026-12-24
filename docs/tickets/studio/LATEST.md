# Studio QA Report — 2026-12-24T03:40Z

**Run:** Scheduled cron, no human watching  
**Studio:** 6305b42c-0489-47d9-8270-a73b470915eb  
**Place:** 104536036654705, universe 10780541589  
**Branch:** main @ HEAD 0371eeb1 (lock commit; src HEAD a0b01cd2)  
**Rojo sync:** Connected — WeeklyBoardHelper confirmed in runtime Client tree  
**Previous report:** 2026-12-24T00:40Z @ cc2cc68c  
**New src commits since last report:** G65 (cb7058d9), G66 (a0b01cd2)

---

## Commits Reviewed Since Previous Run

| Commit | Summary |
|--------|---------|
| G65 (cb7058d9) | Civic boards, WeeklyHaulTop/RescueTop attrs, 44px HUD buttons polish |
| G66 (a0b01cd2) | Season 1 modal panels: styling, progress tracks, Motion reveals |

---

## Playtest Startup (Edit → Play)

```
[Kit] skipped square flower bed: a road is in the way  (×2 — expected)
[Kit] skipped square picnic: a road is in the way  (×2 — expected)
[RegionBeacons] placed 6, missing: none
[MapService] salvage spots: Westfield 27, OpenCountry 30, Ironworks 35, PineRidge 30, CrusherQuarry 32, OldSmokey 32, Dustbowl 32, LakeRust 20
[MapService] map built: 921 road parts
[RegionSpawn] filled Ironworks 35, LakeRust 20, OpenCountry 30, PineRidge 30, Westfield 27
[MotorTycoon] server started
[MotorTycoon] client started
[MapAudit] SUMMARY ALL PASS: pass 572, fail 0, parts 25364, busiest chunk 364, road parts 921
```

**Result: CLEAN — no errors, no unexpected warnings. Zero "Asset type does not match" audio preload warnings.**

---

## DevQA (ServerStorage.DevQA:Invoke())

17/17 PASS — all checks green (recall fee, radio clue, wreck story, rope strain, town rep, comeback bonus, kill switch, Good Samaritan, move guard grace, happenings, next goal + 6 others). No FAIL entries.

---

## G65 — Civic Boards & HUD Widget Polish

| Check | Result | Detail |
|-------|--------|--------|
| WeeklyBoardHelper module present in runtime | ✅ VERIFIED | Found in Client tree |
| WeeklyBoard, CarShowBoard, TownButton, GoalsButton, TrialUi, LegendGoal, CosmeticNext in Client | ✅ VERIFIED | All 7 LocalScripts present (ClassName=LocalScript) |
| WeeklyHaulTop / WeeklyRescueTop as RS attrs | ✅ VERIFIED | Correctly wired as ReplicatedStorage attributes, not scripts — nil in fresh-profile (expected; server sets on active contest data) |
| Audio preload: zero Asset-type warnings in Output | ✅ VERIFIED | Console clean; PreloadAsync wraps Sound instances correctly per a6d9744a |
| 44px touch targets on HUD buttons | NOT VERIFIED: needs screen control | Pixel size checks require real viewport; console confirms MIN_TOUCH_TARGET=44 constant is set in GarageInspect |

---

## G66 — Season 1 Modal Panels Polish

| Check | Result | Detail |
|-------|--------|--------|
| SeasonPassUi present in Client tree | ✅ VERIFIED | ClassName=LocalScript |
| QuestUi present in Client tree | ✅ VERIFIED | ClassName=LocalScript |
| LegacyUi present in Client tree | ✅ VERIFIED | ClassName=LocalScript |
| SkillsUi present in Client tree | ✅ VERIFIED | ClassName=LocalScript |
| CrewUi present in Client tree | ✅ VERIFIED | ClassName=LocalScript |
| ClaimSeasonReward / ClaimQuestReward / HireCrewMember / UpgradeSkill remotes | NOT VERIFIED | Server remotes not yet wired (source search: 0 matches for these names in src/) — Season 1 panels are UI-only hooks; server integration pending. Flag for Gemini/Claude to wire. |
| P.RED close buttons, P.TRACK pill bars visible at 360x640, 640x360, 1920x1080 | NOT VERIFIED: needs screen control | Script logic confirmed; real size verification requires device emulator or screen control |
| Motion pop-in / Reduced Motion respected | NOT VERIFIED: needs screen control | |
| Gamepad focus order | NOT VERIFIED: needs screen control | |

---

## Legacy Queued Items (X70, X71, X80)

| Item | Result | Detail |
|------|--------|--------|
| X70 — first purchase cash deduction + vehicle in owned list | NOT TESTED | No src changes to purchase/shop path since last report (cc2cc68c). Requires fresh-profile interactive test with screen control. |
| X71 — paint selection sync on reopen | NOT TESTED | No src changes to paint path since last report. Requires interactive client test. |
| X80 — adjacent placement stale arrows | NOT TESTED | No src changes to placement/arrow path since last report. Requires interactive client test. |

---

## Items Requiring Owner Action (not AI-doable)

- **G55 vehicle icons / G56 meshes / G64 fleet art store upload:** `CarMeshes.IDS`, `IconSheet.SHEET_ID`, `Badges.IDS` need asset uploads in Creator Hub. Files are in `assets/`; wiring is waiting for Owner to fill the IDs per `docs/OWNER_TODO.md`.
- **G62 shop filter / turntable, G60 ModerationOn, G63 BarnReady/WinchActive interactive UI:** scripted checks pass; real-size and phone interaction verification requires screen control.

---

## Failures for Lanes

- **Gemini/Claude (Season 1 remotes):** `ClaimSeasonReward`, `ClaimQuestReward`, `HireCrewMember`, `UpgradeSkill` RemoteEvents/Functions not found anywhere in `src/`. Season 1 UI panels (G66) fire these but the server side is unimplemented. Add server handlers in `src/server/` and wire up the remotes in `src/shared/Remotes.luau`. Files: `src/server/SeasonService.luau` (new), `src/shared/Remotes.luau` (add entries).

---

## Needs Screen Control

- X70 fresh-profile garage purchase (earn $50 → open launcher → purchase → verify cash + owned list)
- X71 paint sync after close/reopen
- X80 stale adjacency arrows after placement drag
- G66 Season 1 panel button sizes (P.RED close, P.TRACK pills, P.CARD rows ≥44px) at 360x640, 640x360, 1920x1080
- G65 WeeklyBoard / GoalsBoard docking below MinimapRing + ExploredLabel at all three viewport sizes
- G62 turntable touch input + ConditionHintCard wear estimate on phone

---

## Summary

**VERIFIED: 11** (DevQA 17/17, MapAudit 572/0, G65 scripts+audio, G66 scripts present)  
**FAILED: 1** (Season 1 server remotes unimplemented — no crash, UI-only impact until server wired)  
**NOT TESTED / NOT VERIFIED: 10** (X70, X71, X80 unchanged; size/screen-control checks; Season 1 remote interactive tests)  
**No Studio edits made. No publish performed.**
