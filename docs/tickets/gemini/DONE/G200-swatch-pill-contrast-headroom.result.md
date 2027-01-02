# G200 Result: `GarageInspect`, `SkinSwatches`, and `ShopCardHelper` Interactive Swatch/Pill Contrast & `1.4x` Wrap Headroom

## Changes
- `src/client/SkinSwatches.luau`:
  - Added `SkinSwatches.readableTextOn(bg)` comparing `UiKit` `TEXT` vs `INK` against any `Color3` or RGB triplet background (`>= 4.5:1`), plus safe `toRgbTriplet` fallback for offline mocks.
  - Widened `FinishTag` badge scale (`badgeW = math.max(54, UiKit.fontSize(52))`, `>= 73x24` at `1.4x`) and `createDecalPickerRow` cell size (`cellSide = math.max(48, math.floor(48 * UiKit.textScale() + 0.5))`, `>= 67x67` at `1.4x`).
- `src/client/GarageInspect.luau`:
  - Switched paint swatches (`Swatch*`) and skin swatches (`Skin_*`) from hardcoded `pal.TEXT` (`1.06:1` on light paints/yellow) to `SkinSwatches.readableTextOn(...)` (`>= 4.5:1`) with top-aligned labels and clean stroke removal (`TextStrokeTransparency = 1`).
  - Expanded swatch grid (`swatchW >= 84..92`, `swatchH >= 54..60`), `tierPill` (`pillW = math.max(96, UiKit.fontSize(72))` + `AtEnd`), and `skinPreviewBar` (`previewLineH`, `previewH`) for `1.4x` wrap headroom on `360x640`.
- `src/client/ShopCardHelper.luau`:
  - Scaled `mobileMetrics.buyButtonWidth` (`scaledBuyW`) up to `1.3x` when `textScale > 1` so compact `360x640` shop buttons avoid clipping `"Confirm?"` / price strings at `1.4x`.
- `tests/test_garage_inspect.luau` & `tests/test_skin_swatches.luau`:
  - Added `SkinSwatches.readableTextOn` `>= 4.5:1` tests, `FinishTag` `>= 73x24` check at `1.4x`, `GarageInspect` source checks, and `ShopCardHelper.mobileMetrics(360, 640, 1.4)` check.

## Verification
- `stylua --check src tests`: 0 failures.
- `selene src`: 0 errors, 0 warnings.
- `luau-compile` + `luau` subset suite (`tests/test_garage_inspect.luau`, `tests/test_skin_swatches.luau`, `tests/test_shop_ui.luau`, `tests/test_ui_contrast.luau`): all 4 suites PASS.
