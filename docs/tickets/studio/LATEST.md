# Studio QA — 2026-12-24T21:42Z

**Commit verified:** `b8c3a446` (G101 — harden LegacyUi & SkillsUi mobile 360×640, live palette, reduced motion, gamepad traps)
**Previous report base:** 2026-12-24T15:40Z (pre-G101)
**Place:** 104536036654705 / universe 10780541589
**Studio:** afbf3422 (Edit + Play)

## DevQA — Play server context

```
[DevQA] 17 of 17 passed. NOT covered: DataStore round trip, live remotes, UI.
```

All 17 headless checks PASS:
- TruckHelp recall fee and cooldown (near 0 far 225) ✅
- Radio clue text ✅
- Wreck story reveal ✅
- Rope strain higher in rain (clear 1 rain 1.15) ✅
- Town rep earns on a real sale only ✅
- Retention comeback bonus (away 1000 same-day 0) ✅
- Trading kill switch covers trade and auction ✅
- Good Samaritan reward and title at 10 (bonus 40) ✅
- MoveGuard grace silences a jump ✅
- Happenings theme this week (Big Haul Week) ✅
- Vehicle wear survives a save round trip (schema 17, wear 0.4) ✅
- Server health rules fix bad cash and inventory (bad 2) ✅
- Anti-exploit guards: zero false alerts in normal 10-min session ✅
- Season 1 progress survives a save round trip (pass level 1) ✅
- Season pass level steps at XP thresholds (level 1 at 310) ✅
- Yard crew hire needs tier 3, free slot and fee ($25,000) ✅
- Next goal line (Next: Tier 1 at $1,500) ✅

## MapAudit

```
[MapAudit] SUMMARY ALL PASS: pass 572, fail 0, parts 25364, busiest chunk 364, road parts 921
```

✅ 572 pass, 0 fail.

## G101 script verification (LegacyUi + SkillsUi)

Checked via `.Source` grep in Edit-mode Studio and confirmed in Play:

| Feature | LegacyUi | SkillsUi |
|---|---|---|
| ModalBackdrop (syncs to frame.Visible) | ✅ line 31 | ✅ line 30 |
| Close button 44×44 (UDim2.fromOffset(44,44)) | ✅ | ✅ |
| D-pad focus trap (NextSelection* self-loop) | ✅ | ✅ |
| Live palette (onPaletteChanged) | ✅ | ✅ |
| Reduced motion snap (isReduced / Setting_reducedMotion) | ✅ | ✅ |

## Money-rule grep

```
grep -rn '\.money = ' src/ (outside Ledger/DataService/WorldService) → 0 hits ✅
```

## DataStore access

DataStore access in Play: `true` (PlayerData_v1_TEST reachable, AutomaticRetry=true) ✅
Players in session: 1 ✅
No DataStore errors in console ✅

## NOT COVERED this run (needs Parker's screen)

- Real 360×640 viewport resize (mobile layout)
- Live UI panel open/close at 360px
- Phone/controller input walkthrough
- DataStore rejoin round trip with real player data

## Next suggested QA items

- C98: Run offline test suite `python tools/run_tests.py --require-types` after any shared-system change
- G102 (if Gemini queues it): verify live palette swap visible in-game with `GuiService.PreferredTextSize`
- Mobile 360×640 panel check when Parker is on screen
