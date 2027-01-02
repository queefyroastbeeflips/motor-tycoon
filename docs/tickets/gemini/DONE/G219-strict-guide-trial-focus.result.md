# G219 Result: Guide, GuideBeam, TrialUi, and TruckHelp

## Changes
- **--!strict & Live Palette Sync:** Verified `--!strict` headers across `Guide.client.luau`, `GuideBeam.client.luau`, `TrialUi.client.luau`, and `TruckHelp.client.luau` with zero `Color3.fromRGB` literals, and extracted/invoked `applyPalette()` alongside `UiKit.onPaletteChanged` in all four scripts.
- **Gamepad `SelectedObject` Dismiss Guards:**
  - `src/client/Guide.client.luau`: Cleared `GuiService.SelectedObject` when `TutorialOverlay` becomes hidden while selection is inside it (`IsDescendantOf(overlay)`).
  - `src/client/TrialUi.client.luau`: Cleared `GuiService.SelectedObject` when `button` hides while focused (`GuiService.SelectedObject == button`).
  - `src/client/TruckHelp.client.luau`: Cleared `GuiService.SelectedObject` when `gui.Enabled` becomes false while focused on `button`.
- **1.4x `PreferredTextSize = Largest` Wrap Headroom:**
  - `src/client/Guide.client.luau`: Scaled `stepLabel` height (`UiKit.fontSize(15) + 4`), body offset/height, `.TextSize` updates, and `extraH = math.round((UiKit.textScale() - 1) * 56)`.
  - `src/client/TrialUi.client.luau`: Enabled `TextWrapped = true` + `UITextSizeConstraint` (`>= MIN_BODY_TEXT`) on `button` and `result`, expanded wrapped 2-line heights under `scale > 1`, and lifted `result` via `btnOffsetY - btnH - 6`.
  - `src/client/TruckHelp.client.luau`: Added `UITextSizeConstraint` (`MinTextSize = UiKit.MIN_BODY_TEXT`) synced with `applyLayout()`.
- **Tests Added:** Added `G219` assertions to `tests/test_guide.luau`, `tests/test_trial_runs.luau`, and `tests/test_truck_help.luau`.

## Verification
- `stylua --check src tests` passed.
- `selene src` passed (`0 errors`, `0 warnings`).
- `python -u tools/run_tests.py --require-types` passed (`382 ok, 0 failed`, `0 new` type errors, all test suites passed).
