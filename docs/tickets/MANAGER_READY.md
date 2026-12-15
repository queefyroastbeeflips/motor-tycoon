# Manager-ready tickets — 2026-12-14

These are scoped drafts, not dispatched assignments. Do not launch an authenticated or billable worker under this cron run's restrictions. No Studio, publishing, spending, credential use, commits, or pushes in either task.

## Claude — recognize native Windows Luau diagnostics (DONE 2026-12-14, see HANDOFF)

Allowed outputs: `tools/run_tests.py` and, if needed, `tests/test_run_tests_diagnostics.py`. Edit no other files; preserve the baseline and do not make gameplay changes. Work in an isolated checkout. The current diagnostic pattern starts with `(?:.*?/)?(src/[^ ]+)` and does not recognize Windows backslashes. The Windows typed run compiled 269 files with zero require cycles and passed 63 tests, but reported the checker did not run despite diagnostic output. Linux CI passed on committed `63d5aac6c6e2617199a7dbd363002ce14b61ad91`.

Done: exercise native Windows and Linux diagnostic samples, including a baseline match, a new diagnostic, and an actual checker execution failure. `python tools/run_tests.py --require-types` must accurately report the Windows diagnostic outcome and preserve Linux behavior. List changed files, check results, and anything unverified. Do not suppress genuine diagnostics or change source to make the parser pass.

## Codex — audit map spawn and route checks

**DONE — static review.** Report: `C:/Users/Parker/AppData/Local/hermes/cache/scratch/mt-map-audit-review.md`. Built-map and drive checks remain with QA.

Read `src/server/World/MapAudit.luau` and its direct world dependencies only. Verified entry points: `MapAudit.run(verbose: boolean?): { passed: number, failed: number, results: { Result } }` and `MapAudit.anchors()`. No repository edits; write only `C:/Users/Parker/AppData/Local/hermes/cache/scratch/mt-map-audit-review.md`.

Done: identify which spawn and route-connectivity conditions are actually checked and any missing condition, with file:line evidence, or state that no gap was found. Give the smallest reproduction or follow-up check for each gap and separate static findings from what would require Studio QA. List the report path and what could not be verified.

## Studio QA (claude)
- Daily streak (flag daily is on): in TEST, fire ServerStorage.DevDaily with "reset", then "next" x3 and x7. Expect toast "Daily streak: day N", teal paint at day 3, gold plate at day 7, no Output errors. Offline test tests/test_daily.luau already passes; Studio only confirms the client chip and plate.

## Studio QA
- **Convoy receipt (`ConvoyUi.client.luau`, `T-20261214-203723`, `G2`):** Enable `convoyV2` in Studio (`DevFlag`), open Convoy receipt with 1 row and 6+ rows at `360x640`, `640x360`, and `1920x1080`. Expect `scrollList` clipped inside its bounds with an `8 px` gap above `ReceiptFooter`/`Done` (`44 px`), `ConvoyChip` stacked cleanly below `Minimap` + `ExploredLabel`, and gamepad focus on `Done` with `B` to close.
- **Phone & controller sweep (`G1`, `G2`, `G3`, `G6`, QA 51-54):** At `360x640`, `640x360` (touch & non-touch), and `1920x1080`, set `RunUiAudit` on `LocalPlayer` and open each panel (`Shop`, `Contract Board`, `Settings`, `Stats`, `Codex`, `Trade`, `Auction`, `Roll`, `MapScreen`, `Yard`, `Decor`, `Parts`, `PlotAccess`, `Route`) plus `Build`, `Winch`, `DriveHud`, `LapTimer`, `DailyChip`, `Guide`, `MenuToggle`. Expect `0` buttons `< 44 px`, zero overlap with `CarryHud` / bottom buttons / top-right minimap column, unified `UiKit.PALETTE` dark ink + gold edge look, and gamepad `SelectionGroup` containment + `B` to close.
- **Daily jobs board (`JobsUi.client.luau`, `G4`):** With `dailyJobs` OFF, verify `JobsButton` is hidden. Flip `dailyJobs` ON (`DevFlag`), confirm `JobState` populates 3 rows with progress bars, `Claim` (green when complete), 2-step `Reroll` (`0` progress only), UTC reset footer, and error/retry state at `360x640`, `640x360`, and `1920x1080`.
- **Icons, badges & minimap (`G5`):** Inspect `assets/ui/icons/icons_sheet.png`, `assets/ui/badges/badges_sheet.png`, and `assets/ui/minimap/minimap_sheet.png` (for Parker's Studio upload; no Roblox asset IDs wired yet).
