# G149 Result: MapScreen & Minimap PreferredTextSize Legend Scaling & 360x640 Pin-Filter Truncation Audit

## Summary
- Added live `GuiService.PreferredTextSize` (`Largest` 1.4x) scaling and `360x640` legend/pin-filter truncation fixes across `MapScreen.client.luau` and `Minimap.client.luau`.

## Changes
- **`src/client/MapScreen.client.luau`**:
  - Connected `ShopCardHelper.connectScrollIntoView(legendScroll, false, 6)` so D-pad/gamepad focus inside `LegendScroll` scrolls rows cleanly into view.
  - Added `applyTextScale()` bound to `GuiService:GetPropertyChangedSignal("PreferredTextSize")` updating `pinReadout`, `legendToggle`, `clearPinBtn`, `close`, `button`, `legendHeader`, `resetFiltersBtn`, `keyHeader`, `storyRow`, legend rows, and filter buttons.
  - Widened pin-filter labels (`Position = fromOffset(22, 0)`, `Size = UDim2.new(1, -60, 1, 0)`) and tightened `StateBadge` (`32x24` at `-4`) while scaling compact 2-column `360x640` pin-filter labels up to `16 px` (`19 px` in wide mode) and dynamically computing `filterH`, `legendH`, `storyH`, and `legendScroll.CanvasSize`.
- **`src/client/Minimap.client.luau`**:
  - Added `applyTextScale()` bound to `GuiService:GetPropertyChangedSignal("PreferredTextSize")` and `updateRingSize()` scaling `zoneLabel`, `pinDistBadge` (widening badge width/height proportionally), and `north` without overflowing the circular ring or colliding with `ExploredLabel`.
- **`tests/test_minimap.luau` & `tests/test_ui_contrast.luau`**: Added G149 contract assertions verifying `PreferredTextSize` listeners, `UiKit.fontSize`, `connectScrollIntoView`, and widened `360x640` `PinLabel`.

## Verification
- `stylua` formatted all 4 modified `.luau` files (`stylua --check src tests` exit `0`).
- `selene src` -> `0 errors, 0 warnings`.
- `python -u tools/run_tests.py --require-types` -> `compile: 382 ok, 0 failed`, `require cycles: 0`, `types: 0 new`, `163/163 PASS`.
