# Retention review (claude C23, 2026-12-15)
Numbers from the code and the C2 sim (assumption-based, not Studio-measured). Pinned by `tests/test_retention_value.luau`. Proposal only, nothing changed.

## What exists
- Daily streak (DailyService): $50, 75, 100, 125, 150, 175, 200 over a 7-day cycle (875 per cycle); a missed day pauses, never resets.
- Daily jobs: 3 per day, base 80-250 coins (avg 129) times tier scale 1/1/3/8/20/50; one reroll.
- Pass: designed, XP not wired (Jobs.luau notes "Pass XP does not exist yet").

## Value of a day, in minutes of play (3 jobs avg, sim coins/min)
| Tier | Jobs/day | Minutes of play it equals |
|---|---|---|
| T1 | 388 | 0.8 |
| T2 | 1,165 | 2.8 |
| T3 | 3,107 | 7.7 |
| T4 | 7,768 | 26 |
Streak cash ($50-200) is worth 0.1-0.4 min at T1 and under 1 min from T2 on.

## Findings
1. Daily rewards are worth less than a minute of play for a new player. The hook for returning on day 2 is weak exactly when churn is highest. T4 jobs, by contrast, are about half an hour of income.
2. The streak does not scale with tier, so it is nearly worthless after T2. Jobs scale and the streak does not.
3. No reason to come back inside a session beyond the 3 jobs; nothing time-limited besides world events.

## Proposals (owner picks; each needs Studio feel testing)
- A. Day-3 and day-7 streak bonuses that are items, not cash (a Rare crate on day 7, a cosmetic on day 14), so they keep value at any tier.
- B. Scale streak cash by `Jobs.scale(tier)` capped at x8, or pay it as a percent of the next tier threshold (about 0.5 percent per day).
- C. A "come back" bonus after 3+ days away (one-time 2x job payout), friendly to paused streaks. Server-checked via the saved `daily_day`, no new remote.
- D. Wire pass XP from jobs (design in PASS_AND_DAILIES.md) so a daily has long-term value.
Recommended first: A plus C (items cost nothing in the economy sim, C is bounded to one day).

## Measure before changing
Use the telemetry table (docs/DESIGN/TELEMETRY.md): sessionStart gives returning-player rate by day; compare before and after. No retention number here is measured yet.
