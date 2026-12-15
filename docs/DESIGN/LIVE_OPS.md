# Live-ops calendar design (claude C19, 2026-12-15)
Design only. No code, no flag, no Config edit. Not verified in Studio. Numbers use the C2/C17 sim (about 400 coins/min mid game, assumption-based).

## Cadence
- Daily: existing daily jobs and streak (PASS_AND_DAILIES.md). Untouched.
- Weekly: one themed week, Monday 00:00 UTC to Sunday 23:59 UTC. One rotating bonus (a region payout bonus, a rarer loot table in one region, or a contract board refresh). The server reads the UTC date; no client time.
- Seasonal: a 4-week season with one cosmetic track (skins, effects). Cosmetic only, no power.
- World events (Events.luau) keep their own timers; a weekly theme may raise their spawn chance but never their rewards.

## Reward budget (against the economy sim)
- Rule: all coin value an event adds in a week stays at or under 10% of a typical weekly earn for a player doing 5 h/week at their tier. At 400 coins/min that is 120,000 coins per week, so the cap is 12,000 coins of extra value per week.
- Multipliers are limited to 1.25x on one region's sales for the week; a 1.25x on a loop of 400 coins/min for a 5 h week is at most 30,000 extra, so a multiplier is capped by region minutes, not applied globally, and the real cap above wins (server clamps).
- Items: event drops use the existing rarity tables; no new rarity above what the region already drops.
- Never gate progression on an event: no tier threshold, unlock or required item is event-only.

## Toggling by flag
- One server-owned flag per event id in the flags config; off by default at launch. The server publishes the active set as a replicated attribute so the HUD shows it; clients never decide.
- Start and end come from a data table `{ id, startUtc, endUtc, rewardCapCoins }`; the server activates only if now is inside the window and the flag is on. Overlap rule: at most one weekly theme and one seasonal track at once.
- Ending an event mid-session finishes work in progress (a haul started inside the window still pays at event rates).

## Test hooks needed (offline)
1. `Calendar.activeAt(utcSeconds)` pure function over the data table, tested at boundaries (start, end-1, end, DST irrelevant because UTC).
2. `Calendar.validate(table)`: no overlaps, end after start, rewardCapCoins <= weekly cap from the formula above.
3. Budget test: for each event, sim bonus coins per week from `tools/balance_sim.py` stays under the cap.
4. Flag-off test: with the flag off, payouts equal the baseline exactly.
5. Time source stub: the same fake clock used by the daily tests.

## Open questions for the owner
Season length, whether a paid pass should include the seasonal cosmetics, and the first weekly theme.
