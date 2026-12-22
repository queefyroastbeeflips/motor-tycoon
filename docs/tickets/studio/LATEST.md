# Studio QA latest — 2026-12-22 15:49 UTC

Tested checkout `359baf284a463aff7a9a75961b0765dd30f8d31d`. Studio-local solo Play, FreshProfile in-memory; place `104536036654705`, universe `10780541589`. Rojo connected; local source checks matched DataService, DevQAService, WeeklyBoardService and GarageInspect only. Play stopped, FreshProfile restored, and Studio in Edit. No publish or live player storage used.

Verified 3, failed 1, not tested 5. Exact gameplay sequences exceeded the scheduled short-play scope and stay queued.

- VERIFIED — Fresh-profile spawn: $150, 0 items, tier 0, first crate objective displayed at 1245×563.
- VERIFIED — Studio DevQA: all 17 fixture rows passed; see table below.
- VERIFIED — MapAudit: 572 passed, 0 failed; 25,364 parts, busiest chunk 364, 921 roads.
- FAILED — Four startup sound loads reported `Asset type does not match requested type`; see lane notes.
- NOT TESTED — First sale: no dismantle/load/yard sale or HUD transition exercised.
- NOT TESTED — First purchase: no legitimately earned cash/purchase/owned-list transition exercised.
- NOT TESTED — Paint selection: no actual garage selection/reopen exercised.
- NOT TESTED — Adjacency: zero machines at fresh spawn; no valid/invalid move exercised.
- NOT TESTED — Weekly earnings: WeeklyBoard UI existed and TotalEarned was 0; no qualifying earnings or refresh exercised.

## DevQA (in-Studio fixture results)

| Check | Result | Observed |
| --- | --- | --- |
| TruckHelp recall fee and cooldown | PASS | near 0 far 225 |
| Radio clue text | PASS | A flat voice: something rattles west of the Test Yard, a short walk. |
| Wreck story reveal | PASS | Plate BN-0417. A note on the seat: 'Back by supper, Mara.' A flooded ford took the engine. |
| Rope strain is higher in rain | PASS | clear 1 rain 1.15 |
| Town rep earns on a real sale only | PASS | min sale rule |
| Retention comeback bonus | PASS | away 1000 same-day 0 |
| Trading kill switch covers trade and auction | PASS | Flags.killed present |
| Good Samaritan reward and title at 10 | PASS | bonus 40 |
| MoveGuard grace silences a jump | PASS | nil |
| Happenings theme this week | PASS | Big Haul Week |
| Vehicle wear survives a save round trip (schema 17) | PASS | wear 0.4 |
| Server health rules fix bad cash and inventory | PASS | bad 2 |
| Anti-exploit guards: zero false alerts in a normal 10 minute session | PASS | alerts 0 (fixture only; no ten-minute play session) |
| Season 1 progress survives a save round trip (pass, crew, skill, quest) | PASS | pass level 1 |
| Season pass level steps at the XP thresholds | PASS | level 1 at 310 |
| Yard crew hire needs tier 3, a free slot and the fee | PASS | tier 3 fee 25000 |
| Next goal line | PASS | Next: Tier 1 at $1,500 |

## Failures for lanes

- Gemini (audio/asset triage): Audio config `src/shared/Config/Audio.luau:11–14`; rejected IDs `120095615441688` (uiClick), `101600514617108` (toggle), `139913402154578` (celebrate), `87396909371715` (impact). Verify asset type/usability and recommend valid, explicitly licensed replacements. No uploads or spend; coordinate config ownership before edits. No audible cues were verified.

## Suggested next checks

- Keep the five queued gameplay sequences pending for a supervised local playtest or an approved short exact-behavior harness. After audio remediation, retest startup logs and invoke each affected cue in Studio.

## Needs a published test place

- Real DataStore save/rejoin and shutdown are not tested. No separate verified private universe is configured; the public universe was not used for persistence QA. The DevQA round-trip fixture is not published persistence evidence.
