# G222 Result: WorldArt, WinchMarkers, LabelStyle, and FxPlayer

## Changes
- **Live Palette & Text Constraints (`src/client/WorldArt.client.luau`, `LabelStyle.client.luau`):**
  - `WorldArt.client.luau`: Bounded unset/infinite `BillboardGui.MaxDistance` to `DEFAULT_MAX_DISTANCE = 120`, enabled `TextWrapped = true` and `TextTruncate.AtEnd`, synced plain dark/white billboard text colors live to `pal.TEXT` (`isPlainWhiteOrBlack` + `syncText`), and invoked `applyPalette()` alongside `UiKit.onPaletteChanged(applyPalette)`.
  - `LabelStyle.client.luau`: Added `TextWrapped = true` and `TextTruncate.AtEnd` in `polish()`, synced plain dark text and `TextStrokeColor3` to `pal.TEXT` / `pal.INK` instead of static `Color3.new(0, 0, 0)`, and extracted + called `applyPalette()` alongside `UiKit.onPaletteChanged(applyPalette)`.
- **1.4x Billboard Scaling & Cleanup (`src/client/WinchMarkers.client.luau`, `FxPlayer.luau`):**
  - `WinchMarkers.client.luau`: Clamped `tagPixelSize()` scaling to `[1, 1.4]`, enforced `UiKit.MIN_BODY_TEXT` floor inside `applyTextScale()`, and invoked `applyPalette()` directly alongside `UiKit.onPaletteChanged(applyPalette)`.
  - `FxPlayer.luau`: Clamped `popupBillboardSize()` scale to `[1, 1.4]`, enabled `TextWrapped = true` on `MoneyPopGui`, destroyed active popup GUIs during `clearAll()`, and called `applyPopupPalette()` directly alongside `UiKit.onPaletteChanged(applyPopupPalette)`.
- **Tests Added:** Added `G222` checks in `tests/test_fx_presets.luau`, `tests/test_winch_ui.luau`, and `tests/test_ui_contrast.luau`.

## Verification
- `stylua --check src tests` passed.
- `selene src` passed (`0 errors`, `0 warnings`).
- `python -u tools/run_tests.py --require-types` passed (`382 ok, 0 failed`, `0 new` type errors, all test suites passed).
