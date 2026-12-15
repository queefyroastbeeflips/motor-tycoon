# Result: G11 - Tutorial and first-run guide screens

- Status: DONE
- Completed UTC: 2026-12-15 04:33 UTC

## Changes
- `src/shared/Config/Guide.luau`:
  - Added `Guide.STEPS` (the 4 first-run steps: `drive`, `tow`, `sell`, `upgrade`) and `Guide.stepForGoal(goalId, guideName)` mapping `Objective` IDs and `GuideName` attributes to the active step.
- `src/client/Guide.client.luau`:
  - Added a non-blocking `TutorialOverlay` card (`Active = false`, `DisplayOrder = -1` under modal panels) wired to `Config/Guide.STEPS`, `Remotes.get("Objective")`, `GuideName`, and `NewDriver`.
  - Features step title, concise body text, 4 progress dots, touch-safe `44x44` `Next` / `Done` and `Skip` buttons (`UiKit.enforce`), and viewport-aware placement across portrait phones, landscape phones, and desktops.
- `tests/test_guide.luau`:
  - Added unit tests checking `Guide.STEPS` (`drive`, `tow`, `sell`, `upgrade`) and verifying every `Objectives` entry plus `upgrade` and `GuideName` strings resolve via `Guide.stepForGoal`.

## Verification
- `stylua src/shared/Config/Guide.luau src/client/Guide.client.luau tests/test_guide.luau` -> exit 0
- `stylua --check src` -> exit 0
- `selene src` -> `0 errors, 0 warnings, 0 parse errors` (exit 0)
- `python tools/run_tests.py --require-types` -> `compile: 272 ok, 0 failed`, `require cycles: 0`, `types: 0 new`, `66/66` tests PASS (`PASS test_guide.luau`, exit 0)
