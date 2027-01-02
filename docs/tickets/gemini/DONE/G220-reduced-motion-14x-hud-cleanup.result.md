# G220 Result: Celebrate, Combo, HudBar, and HudDock

## Changes
- **Rapid `ReducedMotion` & `1.4x` Cleanup:**
  - `src/client/Celebrate.client.luau`: Connected `Setting_reducedMotion`, `ReducedMotion`, and `ReducedMotionEnabled` signals to `onMotionOrGraphicsChanged()`; tracked `activeBannerScale` and cancelled all active banner/scale/title/subtitle/glow/pulse tweens on toggle or cleanup, snapping visible banner elements to their settled states; updated `applyBannerTextScale()` to set `.TextSize` and clamp `MinTextSize = UiKit.MIN_BODY_TEXT`.
  - `src/client/Combo.client.luau`: Connected `ReducedMotion` alongside `Setting_reducedMotion` and `ReducedMotionEnabled` for `cleanupReducedMotion()`, and called `applyPalette()` directly alongside `UiKit.onPaletteChanged(applyPalette)`.
  - `src/client/HudBar.luau`: Added live `ReducedMotionEnabled`, `Setting_reducedMotion`, and `ReducedMotion` listeners (`onReducedMotion`) disconnected cleanly in `frame.Destroying`, snapping active `HudCountUp` counters (`money`, `xp`), `carryFill`, `truckFill`, and `moneyText` color to settled states; synced live `.TextSize` updates inside `applyTextScale()` and invoked `applyPalette()` cleanly.
  - `src/client/HudDock.client.luau`: Synced `explored.TextColor3 = pal.TEXT` inside `applyExploredStyle` and extracted `applyPalette()` called directly alongside `UiKit.onPaletteChanged(applyPalette)`.
- **Zero Raw RGB Audit & Tests:** Confirmed zero `Color3.fromRGB` literals across all four files and added `G220` assertions to `tests/test_combo.luau`, `tests/test_hud_countup.luau`, and `tests/test_hud_polish.luau`.

## Verification
- `stylua --check src tests` passed.
- `selene src` passed (`0 errors`, `0 warnings`).
- `python -u tools/run_tests.py --require-types` passed (`382 ok, 0 failed`, `0 new` type errors, all test suites passed).
