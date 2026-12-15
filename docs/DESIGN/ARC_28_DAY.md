# 28-day arc check (C86, claude, 2026-12-15)
Inputs: `tools/pace_model.py` (one player, steady play) and `tools/balance_sim.py` (seed 20261215). Hours are play hours, not calendar days.

| Goal | pace_model | balance_sim |
|---|---|---|
| Tier 1 / Plasma Cutter | 0.3 h | 0.2 h |
| Tier 2 / Hydraulic Shear | 4.3 h | 2.3 h |
| Tier 3 | 17.8 h | 11.9 h |
| Demolition Rig | 21 h | 13.9 h |
| Tier 4 | 31.9 h | 32.7 h |
| Industrial Shredder | 37 h | 41.7 h |
| Tier 5 | beyond 37 h | 128 h |

## Reading it
- Player at 1 hour a day: tier 2 on day 2 to 4, tier 3 around day 12 to 18, tier 4 around day 32. Top tier takes months, so nobody finishes inside 28 days. The top tier is not too fast; no Config change.
- Player at 3 hours a day: tier 3 in about a week, tier 4 in about 11 days, Shredder in 2 to 3 weeks. This is the group closest to running out of goals before day 28.
- Goal ladder per horizon (what is always visible):
  - 1 day: tier 1, Plasma Cutter, daily job, first Codex rows. Present.
  - 1 week: tier 2 and Hydraulic Shear (4 to 5 h), weekly haul and rescue boards (flags off). Present for tier 2; the boards need a reader screen.
  - 4 weeks: tier 3 / Demolition Rig for a light player, tier 4 / Shredder for a heavy one. Present.
  - Beyond: tier 5, Wrecking Crane (no buy time in the sim), wreck stories (20), town reputation (90 favors).

## Gaps and suggestions
- Heavy players (3+ h a day) hit the Shredder in about 3 weeks and then have only the Crane, stories and rep. Suggest a visible week-3 goal: a Codex completion badge or a convoy streak. Needs an owner pick, not a Config tweak.
- The two sims disagree by up to 2x at tier 2 and 3 (pace_model slower). Both agree on tier 4 at about 32 h. The earlier bible targets are still 3 times quicker than either; owner pick C14 / C17 stays open.
- The sims do not include come-back bonuses or reputation payouts. These are small (see ECONOMY_RERUN_2026-12-15.md).
