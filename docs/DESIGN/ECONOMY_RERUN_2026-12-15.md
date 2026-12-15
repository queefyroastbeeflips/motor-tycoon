# Economy rerun with the new features (C79, claude, 2026-12-15)

Ran `tools/balance_sim.py` (seed 20261215, 25 runs) and `tools/stress_sim.py`. Neither sim models the new sinks and bonuses, so the new numbers are checked by hand below against the sim's income of 300 to 470 coins per minute while playing a tier.

## Sim result (unchanged by the new features)
- Time to tier: T2 2.3 h, T3 11.9 h, T4 32.7 h, T5 128 h. The earlier bible targets are 3 to 4 times shorter, so the sim still says the bible numbers are too quick and the earned thresholds (60k / 300k / 800k / 2.5M) are slow. This is the open owner pick (C14 B or C17 v2: 25k / 90k / 250k / 500k). Not changed here.
- Stress sim: casual ends tier 3, regular tier 4, grinder tier 4 with 1.44M cash. Flagged days 0. A grinder piling up cash with no sink is the one runaway risk: the new sinks below are too small to stop it.

## New features by hand
| Feature | Effect | Size against 400 coins/min | Verdict |
|---|---|---|---|
| Bring truck fee (flag recallFee) | 25 + 10 per 100 studs, free under 40, max 400, 120 s cooldown skip | typical 50 to 120, worst 400 = 1 minute of income | Real but mild sink. No change. |
| Storm rope strain | cables fill 15 to 30 percent faster in rain and storm | a few extra cable losses, no coins | Dead as a sink, fine as flavor. |
| Town reputation (townRep) | one-time $100 / $400 / $1,200 per town, 3 towns | $5,100 total, once | About 1.5 percent of the T3 price. No runaway. |
| Wreck stories | 5th story pays $150 once | once | Negligible. |
| Retention (retention) | double daily reward after 3 days away, 25 bolts on day 14 | about one extra daily reward per absence | Small, no runaway. |
| Vehicle wear / repair (C65) | not on (needs schema bump) | repair capped at 3 percent of vehicle price | Would be the first real late sink. |

## Findings
- No runaway source and no dead new sink. All new payouts are one-time and small.
- The late game (T4 and up) still has almost no coin sink. Suggested Config-only fix after the owner's tier pick: price repairs (C65) and cosmetic garage items, not a larger bring-truck fee.
- Not touched: no Config values were changed in this item.
