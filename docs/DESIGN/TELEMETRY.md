# Telemetry and funnel design (claude C18, 2026-12-15)
Status: design plus a pure event table (`src/shared/Config/Telemetry.luau`, tested by `tests/test_telemetry.luau`). Nothing is sent yet; there is no logger, remote or flag. Not verified in Studio.

## Events
| Event | Fields | Once per player | Per-session cap |
|---|---|---|---|
| sessionStart | tier, isNew | no | 1 |
| firstDismantle | objectId, secondsIn | yes | 1 |
| firstHaul | region, secondsIn | yes | 1 |
| firstSale | coins, secondsIn | yes | 1 |
| firstMachine | machineId, secondsIn | yes | 1 |
| tierUp | tier, hoursPlayed | no | 6 |
| vehicleBought | vehicleId, tier | no | 10 |
| contractDone | tier | no | 50 |
| saveFailed | attempts, onRelease | no | 5 |
| sessionEnd | minutes, tier, reason | no | 1 |

Funnel order: sessionStart, firstDismantle, firstHaul, firstSale, firstMachine, tierUp. The step with the biggest drop from the one before it is the onboarding problem to fix first.

## Payload shape and limits
- Server side only. Clients never send telemetry, so there is no new remote to attack.
- `Telemetry.build(name, payload)` keeps only declared fields, checks types, refuses NaN/infinity and strings that are empty or longer than 32 characters, and returns nil otherwise.
- Privacy: no user name, display name, UserId, chat text or email. A session id made on join links events inside one session and is dropped after it. The test fails if any field name looks like personal data.
- Caps: the per-session cap stops a bug from flooding. `secondsIn` is seconds since join, never a clock time.

## How to read it
- Funnel table: count of players reaching each step in order, as a percent of sessionStart where isNew is true.
- Time to step: median secondsIn for each first* event; compare with the Pace targets in the bible.
- Tier pacing: tierUp.hoursPlayed per tier against 1 / 3.5-4 / 9-11 / 25-30 h. This is the real data that the offline balance sim cannot give.
- Save health: saveFailed rate per 1000 sessions; any rise after a release is a stop signal.
- sessionEnd.reason is a short fixed word (left, shutdown, kicked), not free text.

## Before it ships
1. Owner approves the event list and that Roblox analytics (or a similar service) is acceptable.
2. A server logger behind a new flag, off by default, with tests that a failed send never blocks gameplay or a save.
3. A Studio check that events fire once and in order.
