# Economy (test values, 2026-11-30)

All numbers live in `src/shared/Config/*`. They are placeholders for tuning, not final.

## Raw and processed values

| Material | Raw value | Notes |
|----------|-----------|-------|
| Mixed Scrap | 2 | sorted by conveyor |
| Steel Sheet | 5 | |
| Copper Wire | 9 | |
| Steel Bundle | 26 | 4 sheets (20 raw) -> +30% |
| Copper Bundle | 47 | 4 wire (36 raw) -> +30% |

Design intent: raw sale always works; pressing pays about 30% more per unit but costs a machine plus time. Sorting 10 scrap (20 raw) yields 4 steel sheets (20 raw) at no premium, so the conveyor exists to feed the press, not to print money.

## Time budget (first 30 minutes)

Rough run: a salvage object yields about 8-15 coins and takes 8-12 seconds to dismantle. That is about 60-90 coins per minute while walking between objects.

| Minute | Goal | Approx coins on hand |
|--------|------|----------------------|
| 0-5 | learn salvage + sell | start 100, earn ~300 |
| 5-10 | first run, sell | ~700 |
| 10-15 | buy utility trailer (350) | ~500 after |
| 15-20 | explore farther, bigger loads | ~1,100 |
| 20-25 | buy Sorting Conveyor (400) | ~800 after |
| 25-30 | buy Metal Press (900), process | ~900 |

This table is arithmetic from the placeholders. It has NOT been playtested. Playtest and adjust.

## Exploit watch list

- Buying a machine then reselling: machines are not sellable in MVP.
- Sell-all spam: server-side only, amounts computed from inventory.
- Press loops that out-earn freight: re-check once freight contracts exist.
- Duplicate unlocks: ShopService blocks re-buying owned vehicles/tools.

## Targets to measure in playtests

- Time to first sale (goal under 5 min).
- Coins per minute for each of the three earning paths (should be within 2x of each other).
- Percent of players who buy the trailer before minute 20.
