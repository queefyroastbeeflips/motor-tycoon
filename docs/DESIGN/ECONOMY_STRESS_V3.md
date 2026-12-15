# Economy stress sim v3 (claude, 2026-12-15) - findings only

Tool: `python tools/stress_sim.py [--seed N] [--days 30] [--json]`. Seed 20261215. It reuses the balance_sim loot, weight and
tool-ladder model and plays 30 days in three styles: casual (about 0.5 h/day, two days off a week), regular (about 1.5 h/day),
grinder (4 h/day). Nothing edits Config. Hours per day and the one-sink-at-a-time buying are assumptions, not measured play.

Flag rule: a day flags when end-of-day cash is over 5x the cheapest sink the player can buy now, or when every sink is tier-locked
and cash is over 5x the cheapest locked one.

| Style | Tier reached (day) | Cash at day 30 | Peak cash | Zero-spend days after day 5 | Flagged days |
|---|---|---|---|---|---|
| casual | T1 d1, T2 d5, T3 d25 | 25,793 | 299,055 | 24 of 25 | 0 |
| regular | T1 d1, T2 d2, T3 d8, T4 d22 | 78,110 | 568,215 | 23 of 25 | 0 |
| grinder | T2 d1, T3 d3, T4 d9 | 1,442,922 | 1,442,922 | 24 of 25 | 0 |

## Findings

1. No day trips the 5x flag, but only because the modelled sinks are few and expensive (tool ladder: 150 / 2,500 / 40,000 /
   300,000 / 600,000 / 2,000,000, plus the 4,000 Heavy Pickup). The flag cannot see a pile when the cheapest sink is huge.
2. The stronger signal is idleness: after day 5 every style spends on only 1-2 days. The rest of the month cash just grows.
   The grinder holds 1.44M at tier 4 with only the 2M Wrecking Crane (tier 5) ahead. Casual sits at 299k at tier 2, one
   tier short of the 300k Demolition Rig.
3. Not modelled and likely the real sinks: other vehicles (Flatbed 50,000, Mud Crawler 9,500, the two new tow vehicles), yard
   machines, decor, parts and recipes, cables, paint. Check these before treating the idle cash as a problem. Several
   are flag-gated off at launch.
4. The grinder reaches T4 on day 9 (about 36 play hours), the regular player on day 22 (about 33 hours): consistent with the
   C14/C17 pacing work, where T4 is slow against the bible's 9-11 h on the current thresholds.
5. Casual players are not locked out of progress: T3 by day 25 on about 12 hours total.

## Suggested follow-ups (owner picks, nothing applied)

- Add the vehicle and yard-machine prices to the sim's sink list so the flag has teeth.
- If the extra sinks still leave 5x piles, the answer is a mid-priced sink between 40,000 and 300,000 (a tier 2-3 purchase), not
  bigger rewards.
