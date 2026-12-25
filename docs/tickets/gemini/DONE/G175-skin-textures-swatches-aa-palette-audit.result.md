# G175 Result — `make_skin_textures.py` Pillow `get_flattened_data` / Straight-Alpha AA & `SkinSwatches.luau` Live Palette / `PreferredTextSize` Audit

- **Status:** DONE
- **Changed Files:**
  - [tools/art/make_skin_textures.py](../../../tools/art/make_skin_textures.py)
  - [src/client/SkinSwatches.luau](../../../src/client/SkinSwatches.luau)
  - `assets/ui/skins/` (`32` `swatch_*.png`, `8` `decal_*.png`, `5` `plate_*.png`, [skins_sheet.png](../../../assets/ui/skins/skins_sheet.png), `skins_sheet.jpg`, [manifest.json](../../../assets/ui/skins/manifest.json))
  - [tests/test_skin_swatches.luau](../../../tests/test_skin_swatches.luau)
  - [docs/tickets/gemini/DONE/G175-skin-textures-swatches-aa-palette-audit.result.md](G175-skin-textures-swatches-aa-palette-audit.result.md)

## Summary of Changes

1. **`tools/art/make_skin_textures.py` & `assets/ui/skins/`**:
   - Replaced deprecated `Image.getdata()` (which triggered a Pillow `13.0.0` `DeprecationWarning` for Pillow 14 removal) with `get_flattened_pixels(im)` calling `im.get_flattened_data()` with fallback to `im.getdata()`.
   - Added `resize_straight_rgba(im, size)` to resample RGB and Alpha independently with `Image.LANCZOS`, and initialized transparent backing buffers to each layer's exact rim/overlay RGB (`border_col` for swatches/borders, `DECAL_RIM_RGB = (255, 205, 60)` for decals, `fg` for plates, and overlay accent colors for `m_galaxy` / `m_lava` / `stripe`) instead of `(0, 0, 0, 0)`.
   - Eliminated premultiplied `LANCZOS` dark/white alpha-bleed along anti-aliased rims across all 45 generated textures (previously: e.g. `plate_gold.png` had `1,358` dark-bleed pixels, `plate_ironworks.png` had `1,344`, `plate_pineridge.png` had `1,333` white-bleed + `1` dark-bleed, `plate_westfield.png` had `636` dark-bleed, `swatch_base_*.png` had `15` dark-bleed pixels, and `decal_racing_double.png` had `(255, 255, 0, 1)` / `(255, 0, 0, 1)` quantization bleed; now: **`0` dark-bleed and `0` white-bleed pixels across `259,245` AA edge pixels**).
   - Updated `audit_skin_assets()` to verify `>= 4.0:1` luminance contrast across all `7` rarity + `7` colorblind borders, `5` plates, finish tag pill, and `DECAL_RIM_RGB` on `DECAL_BG_RGB`/`CARD`/`INK`, plus `RGBA` dimensions, `>= 100` AA edge pixels, and `0` dark/white bleed across all `32` swatches, `8` decals, and `5` plates.
   - Included `resize_straight_rgba` in `func_sig(...)` manifest hashes so incremental runs invalidate stale cached renders and skip unchanged assets cleanly.

2. **`src/client/SkinSwatches.luau`**:
   - Replaced `UiKit.MIN_READABLE_TEXT` (`11 px`) and `MaxTextSize = 12` in `createDecalPickerRow` with `UiKit.MIN_BODY_TEXT` (`14 px`) and dynamic `UiKit.fontSize(14)` (`14 px` at `1x`, `20 px` at `1.4x`), with `TextWrapped = true` and `TextTruncate = Enum.TextTruncate.AtEnd`.
   - Added `UITextSizeConstraint` (`MinTextSize = UiKit.MIN_BODY_TEXT`, `MaxTextSize = math.max(UiKit.MIN_BODY_TEXT, UiKit.fontSize(14))`), horizontal `UIPadding`, and `TextTruncate = Enum.TextTruncate.AtEnd` on `decorateSwatch`'s `FinishTag` badge, scaling badge dimensions (`48x18` at `1x`, `67x24` at `1.4x`) and `createDecalPickerRow` cell sizes (`44x44` at `1x`, `62x62` at `1.4x`) with `UiKit.textScale()`.
   - Removed stale `local P = UiKit.PALETTE` caches in `decorateSwatch` and `createDecalPickerRow`, added weak-keyed registries (`decoratedSwatches`, `pickerRows`), and bound `UiKit.onPaletteChanged()` and `GuiService:GetPropertyChangedSignal("PreferredTextSize")` via `ensureLiveHooks()` so strokes, badges, buttons, and rows update live on colorblind toggles and text-scale changes.

3. **`tests/test_skin_swatches.luau`**:
   - Added assertions verifying `DecalPickerRow` button constraints (`>= 14 px`), wrapping/truncation, `decorateSwatch` `FinishTag` sizing/constraints, live `UiKit.setColorblindSafe(true/false)` palette updates on both `DecalPickerRow` and `decorateSwatch`, source-contract checks (`MIN_READABLE_TEXT` removed, `UiKit.MIN_BODY_TEXT` / `UiKit.onPaletteChanged` / `PreferredTextSize` present), and `PreferredTextSize = "Largest"` (`1.4x`) scaling (`CellSize >= 62 px`, `FinishTag >= 67x24`, `MaxTextSize == 20`).

## Observed Verification Output
- `python -m py_compile tools/art/make_skin_textures.py` -> exit `0`
- `python -W default tools/art/make_skin_textures.py --force` -> exit `0` (zero warnings):
  - `Rendered 47, skipped 0 unchanged files (32 swatches, 8 decals, 5 plates) in C:\Users\Parker\Documents\MotorTycoon\assets\ui\skins`
  - `Audit OK: 7 rarity + 7 colorblind borders, 5 plates >= 4.0:1 contrast; 32 swatches, 8 decals, 5 plates 4x supersampled straight-alpha AA verified (0 dark/white bleed across 259245 AA edge pixels).`
- `python -W default tools/art/make_skin_textures.py` -> exit `0` (`Rendered 0, skipped 47 unchanged files`, zero warnings).
- Visually inspected regenerated contact sheet [assets/ui/skins/skins_sheet.png](../../../assets/ui/skins/skins_sheet.png) via `read_file`.
- `stylua --check src/client/SkinSwatches.luau tests/test_skin_swatches.luau` -> exit `0`
- `selene src/client/SkinSwatches.luau` -> exit `0` (`0 errors, 0 warnings, 0 parse errors`)
- `.tools\luau-compile.exe --null src/client/SkinSwatches.luau tests/test_skin_swatches.luau` -> exit `0` (`Compiled 0 KLOC into 26 KB bytecode`)
- Offline Luau test + type check (`tools/run_tests.py` harness):
  - `PASS test_skin_swatches.luau`
  - `PASS test_ui_contrast.luau`
  - `PASS test_garage_inspect.luau`
  - `PASS test_shop_ui.luau`
  - `PASS test_trade_auction_ui.luau`
  - `require_cycles: []`
  - `types: 0 new` (`type_check: 0`)
