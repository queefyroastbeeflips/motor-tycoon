# G136 Result — Motion & HudCountUp Reduced-Motion Edge Audit

**Commit:** `<pending>`

## Changes
- `src/client/Motion.luau`:
  - Added `isFiniteNumber`, `filterGoalProps`, and `hasInvalidDuration` helpers to harden `Motion.tween`, `Motion.emit`, and `Motion.burst` against invalid inputs.
  - `Motion.tween` now safely returns `nil` for nil `instance`, nil/empty goal tables, or goal tables whose numeric values are all non-finite (`NaN`/`+/-inf`), drops non-finite numeric entries while preserving valid goal properties, snaps immediately (and invokes `onComplete` synchronously when it is a function) when reduced motion is active or `info` has a missing/non-positive/non-finite duration (without passing invalid `TweenInfo` to `TweenService:Create`), and continues to respect `snapOnReduced = false` while still invoking `onComplete` synchronously under reduced motion.
  - `Motion.emit` now guards against nil `emitter` and rejects `+/-inf` (`math.huge`, `-math.huge`), `NaN`, negative, and `< 1` counts (previously `+inf` passed the `count <= 0 or count ~= count` check).
  - `Motion.burst` now checks `typeof(onReduced) == "function"` and `typeof(runBurst) == "function"` before invoking callbacks.
- `src/client/HudCountUp.luau`:
  - `HudCountUp.setTarget` now verifies `isFinite(state.duration) and state.duration > 0` before short-circuiting on matching active `targetValue`, and falls back to `HudCountUp.MAX_DURATION` (`0.4`) when `math.abs(target - current)` overflows to `math.huge` for extreme finite values.
  - `HudCountUp.step` now computes `span = target - start` using half-deltas (`target * 0.5 - start * 0.5`) when `span` overflows to `+/-inf`, ensuring `currentValue` remains finite and monotonic.
- `tests/test_motion.luau`:
  - Expanded coverage for `GuiService.ReducedMotionEnabled = true` alone and combined with `Setting_reducedMotion = true`, `nil` player with `Players.LocalPlayer == nil`, `snapOnReduced = false` and `play = false` synchronous `onComplete` ordering, `Motion.emit` with `+inf`/`-inf`/negative/fractional/nil emitter, and `Motion.tween` with nil instance, nil/empty/NaN/inf goals, mixed valid+NaN goals, and missing/zero/negative/NaN/inf `TweenInfo` durations.
- `tests/test_hud_countup.luau`:
  - Expanded coverage for `GuiService.ReducedMotionEnabled = true` alone and combined with `Setting_reducedMotion = true` (including overriding explicit `reducedMotion = false`), `nil` `Players.LocalPlayer` fallback, `new(+inf)`/`new(-inf)`/`computeDuration(+/-inf)`/`setTarget(-inf)`, zero and `-inf` `dt` in `step`, and extreme finite opposite-sign spans (`-1e308` to `1e308`).

## Checks
- `stylua src/client/Motion.luau src/client/HudCountUp.luau tests/test_motion.luau tests/test_hud_countup.luau` & `stylua --check src`: PASS (exit 0).
- `selene src/client/Motion.luau src/client/HudCountUp.luau`: PASS (0 errors, 0 warnings, 0 parse errors).
- `python -m unittest tests/test_reduced_motion.py`: PASS (1 test OK).
- `python tools/run_tests.py --require-types`:
  - `compile: 382 ok, 0 failed`
  - `require cycles: 0`
  - `types: 0 new`
  - `PASS test_motion.luau`
  - `PASS test_hud_countup.luau`
  - 1 unrelated failure in working tree: `FAIL test_ui_contrast.luau` (`FxPlayer MoneyPopGui bounds MaxDistance and scales TextSize with UiKit.fontSize`).
