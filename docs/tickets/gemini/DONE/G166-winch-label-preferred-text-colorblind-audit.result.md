# G166: WinchUi, WinchMarkers, and LabelStyle PreferredTextSize (1.4x) Live Resize, Colorblind UIStroke Contrast & Compact Clearance Audit

- **Ticket:** `G166`
- **Status:** Complete
- **Files Changed:**
  - `src/client/WinchUi.client.luau`
  - `src/client/WinchMarkers.client.luau`
  - `src/client/LabelStyle.client.luau`
  - `tests/test_winch_ui.luau`
  - `tests/test_ui_contrast.luau`

## Summary of Fixes
1. **`WinchUi.client.luau`:** Fixed `drop.TextSize` using `UiKit.fontSize(UiKit.MIN_READABLE_TEXT)` (11 px) instead of `UiKit.MIN_BODY_TEXT` (14 px), fixed static `drop` position `(168, 52)` + `82` width overflowing the `248` px `compactTouch` panel by 2 px, scaled `panel`, `title`, `bar`, `reel`, `drop`, and `hook` proportionally under `PreferredTextSize` (`1.4x`), wired `layoutWinch()` into `applyTextScale()`, and tightened button/panel border stroke transparency (`0.15`) against colorblind palette tokens.
2. **`WinchMarkers.client.luau`:** Raised `BASE_TAG_HEIGHT` (`54 -> 56`), enabled `TextTruncate.AtEnd`, and tightened `UIStroke` border visibility (`Thickness = 1.5`, `Transparency = 0.15`) synced to live `pal.GOLD`.
3. **`LabelStyle.client.luau`:** Added `GuiService:GetPropertyChangedSignal("PreferredTextSize")` live scaling across all styled `BillboardGui` labels (`TextSize` and `UITextSizeConstraint.MaxTextSize` bounded to `UiKit.MIN_BODY_TEXT..MAX_WORLD_TEXT_SIZE`) and added live `UiKit.onPaletteChanged`-synced `UIStroke` borders on opaque/semi-opaque styled world labels.
4. **Tests:** Added G166 contract, `1.4x` button-fit, and Okabe-Ito colorblind contrast ratio assertions (`>= 4.5:1`) to `tests/test_winch_ui.luau` and `tests/test_ui_contrast.luau`.

## Verification
- Formatted all changed Luau files with `stylua`.
- `selene` clean on all 3 client scripts; full `stylua --check src tests`, `selene src`, and `python -u tools/run_tests.py --require-types` run after parallel subagents settle.
