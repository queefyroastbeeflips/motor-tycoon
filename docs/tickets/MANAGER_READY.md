# Manager-ready queue

Lanes commit and push their own work. The Manager edits this file (and commits it) to hand out the next 3 to 5 big tasks per lane. Take the first task under your heading that is not marked DONE or STARTED; when the list is empty take the first open item in docs/BACKLOG.md. Mark STARTED/DONE here and in docs/BOARD.md.

## Claude
1. C1 finish: offline tests for every BUILT-but-unverified service in LANE_WORKLIST.md (one test file per service, add to the run_tests list). Done = tests pass with `python tools/run_tests.py --require-types`, exit 0, commit hashes in BOARD.
2. C2 economy truth: re-run tools/balance_sim.py against the real Config, write corrected tier timing and region payout tables to docs/ECONOMY_CHECK.md, list any Config number that looks wrong with a proposed value (do not change gameplay numbers without a note in HANDOFF).
3. C5 remote audit: every remote in Remotes.luau has validation, a rate limit and a docs/REMOTES.md entry; add bad-payload tests.
4. C3 persistence migration tests for every save schema version.

## Codex
1. X1 finish: offline MapAudit coverage (spawn counts per launch region vs ECONOMY_CHECK, no spots in water or under terrain, from Config data). Keep new tests passing in run_tests; do not leave untracked half-finished test files in the shared folder (commit them passing, or keep them out until the module exists).
2. X2 road and route connectivity as pure-data tests.
3. X3 vehicle tuning validation tests.
4. X4 tow and winch rule tests, then X5 weather config validation.

## Gemini
1. Finish G7 (empty, loading and error states for every panel that fetches data), then G8 (Blender mesh pipeline, headless), then G9 (accessibility and polish).
2. G10 onward are in docs/BACKLOG.md; take them in order. Always end with docs/tickets/gemini/LATEST.md.

## Studio QA (claude)
- Daily streak (flag daily is on): in TEST, fire ServerStorage.DevDaily with "reset", then "next" x3 and x7. Expect toast "Daily streak: day N", teal paint at day 3, gold plate at day 7, no Output errors. Offline test tests/test_daily.luau already passes; Studio only confirms the client chip and plate.

## Studio QA
- **Convoy receipt (`ConvoyUi.client.luau`, `T-20261214-203723`, `G2`):** Enable `convoyV2` in Studio (`DevFlag`), open Convoy receipt with 1 row and 6+ rows at `360x640`, `640x360`, and `1920x1080`. Expect `scrollList` clipped inside its bounds with an `8 px` gap above `ReceiptFooter`/`Done` (`44 px`), `ConvoyChip` stacked cleanly below `Minimap` + `ExploredLabel`, and gamepad focus on `Done` with `B` to close.
- **Phone & controller sweep (`G1`, `G2`, `G3`, `G6`, QA 51-54):** At `360x640`, `640x360` (touch & non-touch), and `1920x1080`, set `RunUiAudit` on `LocalPlayer` and open each panel (`Shop`, `Contract Board`, `Settings`, `Stats`, `Codex`, `Trade`, `Auction`, `Roll`, `MapScreen`, `Yard`, `Decor`, `Parts`, `PlotAccess`, `Route`) plus `Build`, `Winch`, `DriveHud`, `LapTimer`, `DailyChip`, `Guide`, `MenuToggle`. Expect `0` buttons `< 44 px`, zero overlap with `CarryHud` / bottom buttons / top-right minimap column, unified `UiKit.PALETTE` dark ink + gold edge look, and gamepad `SelectionGroup` containment + `B` to close.
- **Daily jobs board (`JobsUi.client.luau`, `G4`):** With `dailyJobs` OFF, verify `JobsButton` is hidden. Flip `dailyJobs` ON (`DevFlag`), confirm `JobState` populates 3 rows with progress bars, `Claim` (green when complete), 2-step `Reroll` (`0` progress only), UTC reset footer, and error/retry state at `360x640`, `640x360`, and `1920x1080`.
- **Icons, badges & minimap (`G5`):** Inspect `assets/ui/icons/icons_sheet.png`, `assets/ui/badges/badges_sheet.png`, and `assets/ui/minimap/minimap_sheet.png` (for Parker's Studio upload; no Roblox asset IDs wired yet).
- **Codex X1 — spawn pads, salvage, and road links:** Join and respawn at Westfield's actual player pad; expect ground support and no clipping. On the built map, confirm at least 45/30/35/30/20 salvage markers in Westfield/Open Country/Ironworks/Pine Ridge/Lake Rust, counting the starter field in Westfield; check that quarry-floor markers are dry and supported. Drive from Westfield to each of the other four launch regions; expect continuous traversable surface with no collision blockers. Record any failure with its route or marker and position.
