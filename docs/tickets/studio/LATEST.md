# Studio QA — 2026-12-25T00:40Z

**Commit verified:** `312efcd1` (G103 — live-sync HUD notifications & ambient banners)
**Previous report base:** `b8c3a446` (G101 LegacyUi & SkillsUi)
**New commits checked:** G100 (`98f9e344`), G102 (`8c15e72b`), G103 (`312efcd1`)
**Place:** 104536036654705 / universe 10780541589
**Studio:** afbf3422 (Edit + Play)
**Build sync:** Rojo serve running (PID 16416, port 34880); all 14 client scripts present and have onPaletteChanged — build is current.

## DevQA — Play server context

```
[DevQA] 17 of 17 passed. NOT covered: DataStore rejoin round trip, live remotes, real viewport UI.
```

All 17 headless checks PASS:
- TruckHelp recall fee and cooldown (near 0 far 225) ✅
- Radio clue text ✅
- Wreck story reveal ✅
- Rope strain higher in rain (clear 1 rain 1.15) ✅
- Town rep earns on a real sale only ✅
- Retention comeback bonus (away 1000 same-day 0) ✅
- Trading kill switch covers trade and auction (Flags.killed present) ✅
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

## G100 — Shop & Garage Secondary Chips/Swatches ≥14px & Live Palette (`98f9e344`)

Source-verified in Studio Edit mode:

| Script | ≥14px MaxTextSize | onPaletteChanged |
|---|---|---|
| init.client (ShopUi) | ✅ (lines 254, 419, 538, 559, 713, 744, 840, 1834) | ✅ (line 790, 843) |
| GarageInspect | ✅ | ✅ |

**Result: VERIFIED** — ≥14px enforcement and live palette hooks present in both scripts.

## G102 — Yard & Route Utility Screens Live Palette & ≥14px Text (`8c15e72b`)

Source-verified in Studio Edit mode:

| Script | onPaletteChanged |
|---|---|
| BuildUi | ✅ line 238 |
| DecorUi | ✅ line 280 |
| RouteUi | ✅ line 232 |
| PlotAccessUi | ✅ |
| PartsUi | ✅ |

**Result: VERIFIED** — All 5 utility screens have live palette hooks.

## G103 — HUD Notification & Ambient Banner Live Palette (`312efcd1`)

Source-verified in Studio Edit mode:

| Script | onPaletteChanged |
|---|---|
| GoalsBoard | ✅ |
| HappeningBanner | ✅ line 43 |
| TownPerks | ✅ |
| CosmeticNext | ✅ |
| DailyChip | ✅ |
| ExploreHud | ✅ |
| RegionWelcome | ✅ line 44 |
| TrialUi | ✅ |

**Result: VERIFIED** — All 8 HUD notification/ambient scripts have live palette hooks.

## Money-rule grep

```
grep -rn '\.money = ' src/ (outside Ledger/DataService/WorldService) → 0 hits ✅
```

## Offline test suite

```
compile: 382 ok, 0 failed | require cycles: 0 | types: 0 new | all tests PASS ✅
```

## Console / Output (Play session)

- Errors: 0 ✅
- Audio asset-type warnings (uiClick/toggle/celebrate/impact): 0 ✅
- DataStore access (PlayerData_v1_TEST): true, AutomaticRetry=true ✅
- Players in session: 1 ✅

## NOT TESTED this run (needs Parker's screen / screen control)

- Real viewport pixel size checks (MCP viewport is 1×1; listed under "Needs screen control")
- Live UI panel open/close at 360×640 (colorblind toggle while panels open)
- Phone/controller input walkthrough for Season 1 panels
- DataStore rejoin round trip with real player data

## Needs screen control (Claude chat with screen control when Parker approves)

- G66/G90/G91: SeasonPassUi, QuestUi, CrewUi at 360×640/640×360/1920×1080 — verify ≥44px targets, ≥14px text, live palette swap
- G82/G83: Gamepad D-pad through StatsUi → Skills/Legacy quick buttons; B dismisses TownPerks/GoalsBoard
- G93: ConvoyUi/StatsUi gamepad — ModalBackdrop blocks HUD, D-pad trapped, B closes
- G97: TradeUi/AuctionUi/ConvoyUi gamepad — ModalBackdrop + B-dismiss + ≥44px targets

## Failures for lanes

None — no failures this run.

## Suggested next checks

- G105 (Claude/Gemini): GameplayHUD live palette audit — JobsUi, RollUi, SettingsUi, ReportMenu, WinchUi
- G106 (Gemini): Driving & overlay HUD live palette + reduced motion
- G107 (Gemini): World marker/prompt/label contrast & live palette
- G108 (Gemini): UiKit.enforce gamepad NextSelection* & B-dismiss completeness across remaining modals
- C97 (ongoing): DevQA 17/17 — still all passing; no new server-side failures
