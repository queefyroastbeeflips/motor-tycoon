# Result: G19 - Pass and rewards screens

- Status: DONE
- Completed UTC: 2026-12-15 07:40 UTC

## Changes
- `src/shared/Config/Pass.luau`:
  - Built 40-level Season Pass track table (`Pass.LEVELS`) with escalating XP thresholds (`Pass.xpForLevel`), cosmetic/sidegrade Free & Premium rewards culminating in Season Truck `Trailblazer` (`Restore` path on Free, custom cosmetic on Premium), plus `Pass.mockState()`, `Pass.xpRatio`, `Pass.canClaim`, and `Pass.unclaimedCount`.
- `src/client/PassUi.client.luau`:
  - Built client-only Pass UI gated behind `ReplicatedStorage:GetAttribute("PassActive") == true`, featuring XP bar, `All Tiers` / `Unclaimed` / `Preview Pass` toggles (`>= 44x44`), 40-tier scrollable cards with `IconSheet` badges, responsive `UiKit.fit` layout, gamepad `SelectionGroup`/`closeOnB`, and client mock reward claiming with `UiKit` sound hooks.
- `docs/REMOTES.md`:
  - Added `## Requested Remotes (Gemini G19 -> Claude)` defining `PassAction` (`"open" | "claim"`), `PassState`, and `PassActive` replication for `PassService`.
- `tests/test_pass_ui.luau`:
  - Verified 40 levels, strictly increasing XP thresholds, valid `IconSheet` keys on every Free & Premium reward, `canClaim`/`unclaimedCount`, and `xpRatio`.

## Verification
- `stylua --check src/shared/Config/Pass.luau src/client/PassUi.client.luau` -> exit 0
- `selene src/shared/Config/Pass.luau src/client/PassUi.client.luau` -> `0 errors, 0 warnings, 0 parse errors` (exit 0)
- `python -u tools/run_tests.py --require-types` -> exit 0 (`compile: 280 ok, 0 failed`, `require cycles: 0`, `types: 0 new`, all tests `PASS` including `test_pass_ui.luau`)
