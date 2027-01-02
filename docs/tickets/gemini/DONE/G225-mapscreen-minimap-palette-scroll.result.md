# G225 Result — MapScreen & Minimap Palette Tokens and 360x640 1.4x Filter Scroll

## Summary
Eliminated all remaining raw `Color3.fromRGB(...)` literals in `src/client/MapScreen.client.luau` and `src/client/Minimap.client.luau`, replacing open-terrain (`wildColor`, `wildCanvasColor`) and road fills with contrast-audited live `UiKit` / `MapZones` tokens, and refined `Filter_*` 1.4x wrapping and pill sizing inside `LegendScroll` with verified `ShopCardHelper.scrollIntoViewOffset` behavior at `360x640`.

## Changes
- `src/client/Minimap.client.luau`:
  - Replaced raw RGB values in `wildColor()` with `UiKit.PALETTE.INFO_TEXT` (colorblind-safe) and `UiKit.PALETTE.SUCCESS_TEXT` (standard), keeping `>= 4.5:1` contrast against `UiKit.PALETTE.INK`.
- `src/client/MapScreen.client.luau`:
  - Replaced open-canvas `Color3.fromRGB(...)` fills with `wildCanvasColor()` (`UiKit.PALETTE.ROW_ACTIVE` vs `UiKit.PALETTE.GREEN`) and applied it in both initial canvas creation and live `applyPalette()`.
  - Built `legendSwatchByKey` from `MapZones.legendItems()` and updated road rendering in `build()` to read `legendSwatchByKey.dirt_road` / `legendSwatchByKey.highway` (with live `UiKit.PALETTE` fallbacks) instead of raw RGB literals.
  - Enabled `TextWrapped = true` on `Filter_*` pin labels, scaled `Filter_*` row height (`math.max(44, pinFilterPx * 2 + 16)`), `statePill` dimensions (`math.max(32, statePx * 2 + 6)` wide), and `ResetFilters` width (`math.max(64, UiKit.fontSize(52))`) on `1.4x` text scale while preserving `ShopCardHelper.connectScrollIntoView(legendScroll, false, 6)`.
- `tests/test_minimap.luau`, `tests/test_map_zones.luau`, `tests/test_ui_contrast.luau`:
  - Added `G225` assertions verifying zero `Color3.fromRGB` calls remain in `MapScreen.client.luau` and `Minimap.client.luau`, `>= 4.5:1` AA contrast for `wildColor()` and `Filter_*` / `Reset` button states in both Standard and Colorblind Safe palettes, and `360x640` `1.4x` `LegendScroll` scroll-into-view behavior.

## Verification
- `stylua --check src tests`: exit `0`.
- `selene src`: `0 errors`, `0 warnings`, `0 parse errors`.
- `python -u tools/run_tests.py --require-types`: `compile: 382 ok, 0 failed`, `require cycles: 0`, `types: 0 new`, all tests passed (`test_minimap.luau`, `test_map_zones.luau`, `test_ui_contrast.luau`, full suite `PASS`).
