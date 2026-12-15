# Convoys v2

Flag `convoyV2` (Flags.luau), OFF. With it off the game behaves exactly like convoy v1 (SYSTEMS_SPEC section 30). Rules live in `src/shared/Config/Convoys.luau`, the service is `ConvoyService`, tests are `tests/test_convoy_v2.luau`.

## What changes with the flag on

- **More than one material.** Lines = 1, +1 if the server's average tier is 1 or more, +1 if 3 or more players are online. Max 3. Every line is a different material from the convoy pool.
- **Bigger with more players.** Order weight grows 25% per extra player online, capped at double. Reward stays 1.8x raw value, so it grows with the weight.
- **Team bonus.** +5% reward for every extra person who delivered at least 5% of the order's weight. Max +15%. Paid by the game on top of the base reward, only when the order is completed. A player who left mid-job still counts if they had delivered 5% or more.
- **Split.** Same as v1: by delivered weight, remainder to the top contributor (`Contracts.convoySplit`).
- **Expired order.** Pays half (CONVOY_PARTIAL) of each contributor's delivered share, no bonus.
- **Leaving mid-job.** Settled at once at the partial rate with no bonus, paid on their next join (24 h, one order max). Their weight stays in the order, so the rest can still finish it. Nobody is paid twice for that weight.
- **Receipt.** When an order ends, every contributor still online gets a receipt: total, bonus, and one row per contributor (biggest first, "Left early" row last with amount 0).
- **Late join.** A player who joins mid-order is sent the current order at once.
- **Daily job.** The "convoy" daily job (Config/Jobs) is now fed with the kilograms delivered.

## Remote: `ConvoyState` (server to client only)

Sent on join, every 5 s while an order is open, after each delivery, and when an order ends.

Open order:

    { open = true, lines = { { material, name, qty, delivered, unitWeight } },
      orderWeight, deliveredWeight, reward (base), bonusNow (0 to 0.15), bonusMax,
      secondsLeft, contributors, yourWeight, yourPercent }

Order ended (sent once, before the next order's state):

    { open = false, receipt = { complete (bool), total, bonus,
      rows = { { userId, name, weight, percent, amount, leftEarly } } } }

`ConvoyService.snapshot(userId)` builds the open-order table.

## Numbers to tune

All in Config/Convoys.luau: MAX_LINES, SIZE_GROWTH, SIZE_MAX, TEAM_BONUS_PER, TEAM_BONUS_MAX, MIN_SHARE_FOR_BONUS. Base reward and timers stay in Config/Contracts.

## Not done

- The screen (Gemini, see the request list in docs/AI_LANES.md).
- Studio test with two real players.
- Turning the flag on.

## Verified offline (claude C7, 2026-12-15)
`tests/test_convoy_edges.luau` (pure rules) plus the existing `test_convoy_v2.luau` and `test_convoy_leaver.luau` (service paths):
- Split: 300 random weight sets and totals, shares always sum to the total exactly, are whole and non-negative, only contributors are paid. One coin among three players is not lost. Empty, all-zero, zero and negative inputs pay nothing.
- Leaver: share is the partial rate (never the team bonus), paid on next join once, expires after 24 h (leaver test). A leaver's weight stays in the split as userId 0 and is never paid twice.
- Expiry and zero order weight: no divide by zero, nothing delivered pays nothing, full delivery pays only the partial rate.
- Bonus: capped at TEAM_BONUS_MAX with any number of contributors or leavers, never lowers the reward.
- Disconnect during delivery: covered by the leaver test (contribute then leave then the order completes).
Not verified: real multiplayer timing, two clients delivering in the same frame, and DataStore failure while a pending share is written (Studio QA).
