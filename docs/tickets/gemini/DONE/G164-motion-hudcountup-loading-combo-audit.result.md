# G164 Result — Motion, HudCountUp, Loading & Combo `PreferredTextSize` & `ReducedMotion` Cleanup Audit

- **Motion** ([Motion.luau](file:///C:/Users/Parker/Documents/MotorTycoon/src/client/Motion.luau)):
  - Added weak per-`(instance, prop)` active tween tracking (`activeByInstance`) and `Motion.cancel(instance)` so rapid state transitions or mid-tween `ReducedMotion` snaps cancel prior conflicting `Tween` instances before applying final properties cleanly.
- **HudCountUp** ([HudCountUp.luau](file:///C:/Users/Parker/Documents/MotorTycoon/src/client/HudCountUp.luau)):
  - Added `HudCountUp.snap(state)` to immediately settle any active mid-flight count-up to its finite `targetValue` with bounded duration/elapsed cleanup when `ReducedMotion` toggles on mid-animation.
- **Loading & RespawnFade** ([Loading.client.luau](file:///C:/Users/Parker/Documents/MotorTycoon/src/client/Loading.client.luau)):
  - Added `syncRespawnScale()` (`TextWrapped = true`, `AutomaticSize = Enum.AutomaticSize.Y`, viewport-clamped width, `UiKit.MIN_BODY_TEXT..24` scaling) wired to `PreferredTextSize` and `CurrentCamera`/`ViewportSize` rebinding on `RespawnFade`.
  - Added `cleanupReducedMotion()` on `Setting_reducedMotion` and engine `ReducedMotionEnabled` canceling active `fill`/`curtain`/`rLabel` tweens cleanly.
- **Combo & Full Load Stamp** ([Combo.client.luau](file:///C:/Users/Parker/Documents/MotorTycoon/src/client/Combo.client.luau)):
  - Added `PreferredTextSize` (`Largest` 1.4x) + `CurrentCamera` viewport-clamped sizing (`applyTextScale`), `TextWrapped = true`, and `UITextSizeConstraint` bounds on `combo` and `stamp`.
  - Added `cleanupReducedMotion()` + `Motion.cancel` guards on rapid combo steps, full-load stamps, and live `ReducedMotion` toggles.
- **Tests** ([test_motion.luau](file:///C:/Users/Parker/Documents/MotorTycoon/tests/test_motion.luau), [test_loading_ui.luau](file:///C:/Users/Parker/Documents/MotorTycoon/tests/test_loading_ui.luau), [test_hud_countup.luau](file:///C:/Users/Parker/Documents/MotorTycoon/tests/test_hud_countup.luau)):
  - Added unit tests for `Motion.cancel` / rapid tween replacement / reduced-motion snap cancellation, `HudCountUp.snap`, `Combo.client.luau` `PreferredTextSize` & `ReducedMotion` cleanup, and `Loading.client.luau` `RespawnFade` scaling & cleanup.
