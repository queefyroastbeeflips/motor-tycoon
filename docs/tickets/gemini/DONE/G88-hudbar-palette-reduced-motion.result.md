# G88 Result — `HudBar` Live Palette / Reduced-Motion Sync & `HudCountUp` Bounds

- **Status:** DONE
- **Changed files:**
  - `src/client/HudBar.luau`: removed stale require-time color caches (`INK`, `TRACK`, `GOLD`, `ROOM`, `NEARLY`, `FULL`), read `UiKit.PALETTE` dynamically across meters, tier XP bar, and `floatDelta` (`SUCCESS_TEXT` / `ERROR`), subscribed `UiKit.onPaletteChanged` (`applyPalette`) with tween cancellation and `Destroying` cleanup, and settled zeroed meters immediately when `Motion.isReduced()` is active.
  - `src/client/HudCountUp.luau`: clamped non-positive/`NaN` `dt` safely and snapped `+inf` `dt` cleanly to `targetValue` with `active = false`.
  - `tests/test_hud_countup.luau` & `tests/test_hud_polish.luau`: added `+inf` `dt` step test, `HudBar` `onPaletteChanged` + `applyPalette` + reduced-motion instant settle checks, and semantic `SUCCESS_TEXT`/`ERROR` checks.
- **Verification:**
  - `stylua --check src`, `selene` (`HudBar.luau`, `HudCountUp.luau`), `python tools/run_tests.py --require-types` -> exit `0` (`PASS test_hud_countup.luau`, `PASS test_hud_polish.luau`, `PASS test_motion.luau`).
- **Studio Check Needed:**
  - Toggle Settings -> Colorblind Mode and Reduced Motion while driving/hauling and verify bottom `HudBar` cash delta popups, fill meters, and XP bar recolor live and snap zeroed meters immediately under Reduced Motion.
