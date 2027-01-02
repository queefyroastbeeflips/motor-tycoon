# G208 Result: `Loading`, `HudCountUp`, & `UiSkin` `1.4x` `Largest` Scaling, `ReducedMotion` Snap, & Live Palette Audit

## Changes
- `src/client/Loading.client.luau`:
  - Raised `tipTag` from `11 px` (`46x20`) to `AutomaticSize = Enum.AutomaticSize.X` + `6 px` horizontal padding with `math.max(UiKit.MIN_BODY_TEXT, UiKit.fontSize(12))` and dynamic `applyLoadingLayout()` sizing (`tipTagPx` clamped `[14, 18]`), and floored `subtitle`, `status`, and `tipLabel` to `>= UiKit.MIN_BODY_TEXT` (`14 px`) across `360x640` / `640x360` / desktop viewports.
  - Passed `{ player = player }` to every `Motion.tween` call in `fadeDescendants` and loading backdrop fade-out, and expanded `cleanupReducedMotion()` to cancel active loading fade tweens and snap `curtain`/`rLabel` cleanly if `ReducedMotion` toggles on mid-fade.
- `src/client/UiSkin.client.luau`:
  - Upgraded header to `--!strict`.
  - Tracked all `press` / `pop` `UIScale` instances and wired `cleanupReducedMotion()` to `Setting_reducedMotion` and `GuiService.ReducedMotionEnabled` so active tweens cancel (`Motion.cancel(scale)`) and snap `Scale = 1` cleanly when `ReducedMotion` turns on.
  - Tracked `UiSkinTextLimit` (`UITextSizeConstraint`) instances and connected `GuiService:GetPropertyChangedSignal("PreferredTextSize")` to refresh `MaxTextSize = UiKit.fontSize(TYPE_SCALE.TITLE)` live.
  - Expanded `FG_KEYS` with `"ON_GOLD"` and `STROKE_KEYS` with `"TEXT"`, `"MUTED"`, `"CARD"`, `"TRACK"`, `"INK"` for complete `retintGui()` live colorblind coverage.
- `src/client/HudCountUp.luau`:
  - Audited clean: `--!strict`, monotonic bounded `<= 0.4 s` ease-out, `NaN`/`±inf` guards, and immediate `ReducedMotion` / `HudCountUp.snap()` settle.
- `tests/test_motion.luau`:
  - Added G208 regression assertions covering `Loading.client.luau` `>= 14 px` floor + `1.4x` `TipTag` scaling + `ReducedMotion` fade cancellation and `UiSkin.client.luau` `--!strict` + live `PreferredTextSize` constraint refresh + `UIScale` snap + palette key coverage.

## Verification
- `stylua --check src tests`: exit `0`.
- `selene src/client/Loading.client.luau src/client/HudCountUp.luau src/client/UiSkin.client.luau`: exit `0` (`0 errors, 0 warnings, 0 parse errors`).
- `python -u tools/run_tests.py --require-types`: full suite `163/163 PASS` (verifying `test_motion.luau`, `test_loading_ui.luau`, `test_hud_countup.luau`, `test_ui_contracts.luau`, `382 ok` compile, `0` new types).
