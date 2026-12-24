# Studio QA — 2026-12-24T12:41Z

**Head:** `654d3227` (G87 — Work fleet LODs; last Gemini commit before this run)
**Last QA base (prior run):** `2acdc97a`
**Lock:** taken 12:41Z, released 12:50Z (clean)
**New commits since last QA:** G84 (`7a51538e`), G85 (`b9d28534`), G87 (`654d3227`)

---

## Code-static checks (new files)

| Check | Result |
|---|---|
| `stylua --check` AuctionUi / TradeUi / TradeAuctionHelper / MapScreen / MapZones / Minimap | ✅ PASS |
| `selene` same files | ✅ 0 errors, 0 warnings |
| `run_tests --require-types` | ✅ compile 382 ok, 0 failed; require cycles 0; types 0 new |
| Targeted tests (test_trade_auction_ui, test_map_zones, test_minimap) | ✅ PASS |

---

## Studio sync verification

| Item | Result |
|---|---|
| Rojo process alive (since 12/18) | ✅ pid 16416 |
| AuctionUi present in StarterPlayerScripts.Client | ✅ |
| MapZones present in StarterPlayerScripts.Client | ✅ |
| TradeAuctionHelper script content (rarity/borderColor type) | ✅ G84 live |
| MapZones script content (G85 zone metadata) | ✅ G85 live |
| DataService.STORE_NAME | ✅ `PlayerData_v1_TEST` (studio store, not live) |
| DataService schema | ✅ 17 |

---

## DevQA — 17/17 PASS

| # | Test | Detail |
|---|---|---|
| 1 | TruckHelp recall fee and cooldown | near 0 far 225 |
| 2 | Radio clue text | A flat voice: something rattles west… |
| 3 | Wreck story reveal | Plate BN-0417… |
| 4 | Rope strain is higher in rain | clear 1 rain 1.15 |
| 5 | Town rep earns on a real sale only | min sale rule |
| 6 | Retention comeback bonus | away 1000 same-day 0 |
| 7 | Trading kill switch covers trade and auction | Flags.killed present |
| 8 | Good Samaritan reward and title at 10 | bonus 40 |
| 9 | MoveGuard grace silences a jump | nil |
| 10 | Happenings theme this week | Big Haul Week |
| 11 | Vehicle wear survives a save round trip (schema 17) | wear 0.4 |
| 12 | Server health rules fix bad cash and inventory | bad 2 |
| 13 | Anti-exploit guards: zero false alerts | alerts 0 |
| 14 | Season 1 progress survives a save round trip | pass level 1 |
| 15 | Season pass level steps at XP thresholds | level 1 at 310 |
| 16 | Yard crew hire gating | tier 3 fee 25000 |
| 17 | Next goal line | Next: Tier 1 at $1,500 |

---

## Map audit (server startup)

ALL PASS: 572 spots, 0 fail, 25364 parts, busiest chunk 364, 921 road parts
Salvage: Westfield 27, OpenCountry 30, Ironworks 35, PineRidge 30, CrusherQuarry 32, OldSmokey 32, Dustbowl 32, LakeRust 20

---

## Visual snapshot (1256×628 Client viewport, 2026-12-24T12:48Z)

- HUD: $505,543, Carry 593/100, Tier 1 ($10,140/$60,000), minimap with N compass, Westfield region label
- Convoy: Steel Sheet 0/172, 860kg, $1548 split by weight, 27:53 left
- Waypoint: "Next upgrade: Flatbed at Ironworks Equipment [you can afford it!]" — readable, no overlap
- Weekly leaders top-right: "Nobody has earned this week yet"
- Bottom nav: Yard / Codex / Garage / Map (M) — no layout regressions
- Output log: no errors from G84/G85 scripts

---

## Console errors

None. G84 AuctionUi / TradeUi scripts loaded cleanly. G85 MapZones / MapScreen scripts loaded cleanly.

---

## Deferred

- G78 (Garage Repair remote) — awaiting Claude lane server remote
- G79 (Quest Accept remote) — awaiting Claude lane server remote
- DataStore round trip, live remotes, UI: not covered by headless DevQA (by design)

---

## Summary

**ALL PASS.** G84 and G85 Gemini commits are live and clean in Studio. 17/17 DevQA, all code-static checks, all map spots pass. No regressions. G87 (Work fleet LODs — art only, no Luau changes) requires no QA beyond the existing build checks.
