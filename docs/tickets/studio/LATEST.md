# Studio QA — 2026-12-22 12:50 UTC

Checkout: `cdb16c6`; gameplay revision: `8ef2c34`. Studio place `104536036654705`, universe `10780541589`. Rojo 7.7.1 on port 34880; four sampled script lengths matched the checkout (`DevQAService`, `DataService`, `WeeklyBoardService`, `GarageInspect`). Whole-place parity was not verified.

| Status | Check | Evidence |
| --- | --- | --- |
| VERIFIED | DevQA smoke suite | `ServerStorage.DevQA` ran in Studio Play and passed 17/17. Does not cover DataStore round trips, live remotes, or UI. |
| NOT TESTED | First sale | Play fixture stopped at the fresh-profile/data guard before any gameplay mutation. No cash or HUD outcome observed. |
| NOT TESTED | First purchase | No vehicle purchase or owned-list update exercised. |
| NOT TESTED | Paint selection | No paint selection or reopen exercised. |
| NOT TESTED | Adjacency | No neighboring machine timing or indicator check exercised. |
| NOT TESTED | Weekly earnings refresh | The same setup guard stopped the fixture; no earnings change or board refresh observed. |

Fresh first spawn and release flags were covered by the 09:51 UTC run against unchanged gameplay; not counted as new evidence. Play stopped, `FreshProfile` restored to its original unset state, and nothing was published to Roblox.

## Failures for lanes

None observed. The fixture setup guard prevented gameplay verification; it is not a gameplay failure.

## Suggested next checks

- Confirm the fresh-profile fixture is ready in the server DataModel without accessing stored player data. Run the salvage/load/sell flow and verify exactly one cash credit and the HUD objective transition.
- Buy an affordable vehicle with earned cash; verify one deduction and ownership. Select paint and reopen the garage to verify selection and finish agree.
- Compare neighboring machine timing and its indicator; trigger eligible earnings and verify the weekly board refreshes in the client.
