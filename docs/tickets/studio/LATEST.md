# Studio QA — 2026-12-24T09:40Z

**Head**: 2acdc97a  
**Last QA base**: af45f9f6 (c715bd2c — 06:40Z report)  
**Lock**: taken + released cleanly  
**Studio**: place 104536036654705, Edit mode, Rojo synced (started 2026-12-18)

## DevQA headless: 17/17 PASS

| Test | Result | Detail |
|---|---|---|
| TruckHelp recall fee and cooldown | ✅ PASS | near 0 far 225 |
| Radio clue text | ✅ PASS | A flat voice: something rattles west… |
| Wreck story reveal | ✅ PASS | Plate BN-0417… |
| Rope strain is higher in rain | ✅ PASS | clear 1 rain 1.15 |
| Town rep earns on a real sale only | ✅ PASS | min sale rule |
| Retention comeback bonus | ✅ PASS | away 1000 same-day 0 |
| Trading kill switch | ✅ PASS | Flags.killed present |
| Good Samaritan reward at 10 | ✅ PASS | bonus 40 |
| MoveGuard grace silences a jump | ✅ PASS | nil |
| Happenings theme this week | ✅ PASS | Big Haul Week |
| Vehicle wear save round trip (schema 17) | ✅ PASS | wear 0.4 |
| Server health rules | ✅ PASS | bad 2 |
| Anti-exploit guards | ✅ PASS | alerts 0 |
| Season 1 progress save round trip | ✅ PASS | pass level 1 |
| Season pass level steps at XP thresholds | ✅ PASS | level 1 at 310 |
| Yard crew hire gating | ✅ PASS | tier 3 fee 25000 |
| Next goal line | ✅ PASS | Next: Tier 1 at $1,500 |

Not covered by DevQA: DataStore round trip, live remotes, UI.

## Code-static checks (against synced source)

| Item | Commit | Status |
|---|---|---|
| PassAction + CrewAction in Remotes.luau | G83 | ✅ FIXED (was FAIL last run) |
| Season 1 Strings: CREW, PASS, QUEST keys | G83 | ✅ PASS |
| StatsUi gamepad NextSelection wiring | G82 | ✅ PASS |
| TownPerks closes on B (UiKit.closeOnB) | G82 | ✅ PASS |
| GoalsBoard closes on B (UiKit.closeOnB) | G82 | ✅ PASS |
| QuestUi NextSelection (track↔close loop) | G83 | ✅ PASS |
| SeasonPassUi NextSelection (dynamic close→firstReady) | G83 | ✅ PASS |
| GarageInspect turntableDragDelta + isTurntablePointer | G69 | ✅ PASS |
| GarageInspect InputBegan handler present | G69 | ✅ PASS |
| MenuToggle Season 1 tiles present | G74 | ✅ PASS |
| LegacyStars on nameplates/yard signs | G80 | ✅ PASS |
| Colorblind retint on UIStroke/semantic tokens | G75 | ✅ PASS |

## Visual snapshot

Client screenshot (2026-12-24T09:40Z):
- HUD renders cleanly: cash $505,543, cargo bar, Tier 1 progress, minimap, region label, bottom nav (Yard / Codex / Garage / Map)
- Convoy active: Copper Wire 0/267, 801kg, $4326 split, 29:01 left
- Waypoint line: "Next upgrade: Flatbed at Ironworks Equipment [you can afford it!]" — readable, no overlap
- Weekly board visible top-right: "Nobody has earned this week yet"
- No layout regressions on 1936×1048 viewport

## Map audit (server startup)

ALL PASS: 572 spots, 0 fail, 25364 parts, busiest chunk 364, 921 road parts.  
Salvage spots: Westfield 27, OpenCountry 30, Ironworks 35, PineRidge 30, CrusherQuarry 32, OldSmokey 32, Dustbowl 32, LakeRust 20.

## Commits checked (G69–G83, since last QA)

| Commit | Tag | Summary |
|---|---|---|
| acb535e9 | G69 | Touch/mouse drag to GarageInspect TurntableViewport |
| 595fb351 | G70 | Prevent narrow-phone right HUD overlap below MinimapRing |
| 3d4351eb | G71 | Season 1 LegacyStars/SkillRanks in StatsUi; PassUi polish |
| edf4aadf | G72 | 5 Season 1 Blender props + previews |
| 857a07bd | G73 | HUD strings localized; CosmeticNext WCAG contrast fix |
| d7b83abf | G76 | PassRigTire Season 1 desert tire OBJ + preview |
| 550cf6f9 | G74 | Season 1 quick-open tiles in compact MenuToggle grid |
| a4b442b9 | G75 | Live-retint semantic text + UIStroke tokens on colorblind toggle |
| 1994847d | G81 | 35% LOD meshes for CrewShed, HydraulicShear, PressWreck |
| 028582e0 | G83 | Season 1 Strings sweep; Crew/Quest/Pass gamepad focus |
| 107181e6 | G82 | StatsUi Season 1 D-pad; TownPerks/GoalsBoard B-close |
| 41d481d0 | G80 | LegacyStars on nameplates, yard signs, leaderboards |
| 2acdc97a | docs | Gemini 09:26Z run summary + BACKLOG/MANAGER_READY update |

## Previous FAILs resolved

- **PassAction / CrewAction missing from Remotes.luau** — FIXED by G83 (commit 028582e0). Both remote bindings confirmed present at lines 60–61.

## Items not covered (need live playtest)

- UI panel open/close in-game (Season Pass, Crew, Quest panels)
- Phone form-factor HUD overlap (G70 fix — static code looks correct, needs phone-width test)
- Colorblind toggle in live session (G75 — retint logic confirmed in source; needs click test)
- Actual DataStore round trip with real player data
- Gamepad navigation in-session (B closes, D-pad traversal)

## Status

**PASS** — all DevQA checks green, all previous FAILs resolved, no new regressions detected in static review or visual snapshot.
