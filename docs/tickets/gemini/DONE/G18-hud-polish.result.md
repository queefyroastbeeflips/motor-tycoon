# Result: G18 - HUD polish

- Status: DONE
- Completed UTC: 2026-12-15 07:35 UTC

## Changes
- `src/client/HudPolish.luau`:
  - Created pure helpers (`animateStep`, `easeOutQuad`, `counterAlpha`, bounded FIFO toast queue `enqueueToast`/`popToast`/`toastSlotTop`, `tierProgress`, and `hudMetrics` with `>= 44 px` target bounds).
- `src/client/HudBar.luau`:
  - Added smooth `Heartbeat`-driven cash counter interpolation, `TierProgress` XP bar driven by `Config/Progression`, `UiKit.PALETTE` + `Strings` reuse, and compact vs large layout modes while preserving `HudBar.build(frame)(state)`.
- `src/client/Celebrate.client.luau`:
  - Added gold `UIStroke` glow pulse, `UIScale` pop, short entrance/exit tweens honoring `reducedMotion()`, `Strings.t("CELEBRATE_DEFAULT_TITLE")`, and `UiKit.PALETTE`/`FONTS`.
- `src/client/init.client.luau` & `src/client/Strings.luau`:
  - Replaced the overwriting `toast` with a queued `HudPolish` toast stack, wired `TotalEarned` + `HudToggle` (`>= 44x44`) compact/large HUD toggle across viewports, and added HUD strings cleanly.
- `tests/test_hud_polish.luau`:
  - Added unit coverage for counter animation, FIFO toast queueing, non-overlapping slots, `tierProgress`, `hudMetrics`, and HUD `Strings` keys.

## Verification
- `stylua --check src` & `stylua --check tests/test_hud_polish.luau` -> exit 0
- `selene src` -> `0 errors, 0 warnings, 0 parse errors` (exit 0)
- `.\.tools\luau-compile.exe --null` on all changed files -> exit 0
- `python -u tools/run_tests.py --require-types` -> exit 0 (`compile: 276 ok, 0 failed`, `require cycles: 0`, `types: 0 new`, `PASS test_hud_polish.luau`)
