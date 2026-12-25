# G169 Result — UI Art 4x Supersampled AA, Straight-Alpha Edges & WCAG 4:1 Luminance Audit

- **Status:** DONE
- **Changed Files:**
  - [tools/art/make_badges.py](../../../tools/art/make_badges.py)
  - [tools/art/make_icons.py](../../../tools/art/make_icons.py)
  - [tools/art/make_minimap_icons.py](../../../tools/art/make_minimap_icons.py)
  - `assets/ui/badges/` (`33` `badge_*.png` + `badges_sheet.png` + `badges_sheet.jpg`)
  - `assets/ui/icons/` (`33` `icon_*.png` + `icons_sheet.png` + `icons_sheet.jpg`)
  - `assets/ui/minimap/` (`8` `minimap_*.png` + `minimap_sheet.png` + `minimap_sheet.jpg`)
  - [tests/test_icon_sheet.luau](../../../tests/test_icon_sheet.luau)

## Summary of Changes
1. **`tools/art/make_badges.py`**:
   - Upgraded supersampling from `S = 2` (`1024x1024`) to `S = 4` (`2048x2048 -> 512x512` via `Image.LANCZOS`).
   - Added `resize_straight_rgba()` to resample RGB and Alpha channels independently so outer circular edges retain straight-alpha `DARK = (28, 32, 42)` RGB without premultiplied `(0, 0, 0)` quantization bleed (`0` near-black semi-transparent pixels vs `31,086` previously; `min_margin = 9` px).
   - Raised `RED = (255, 96, 96)` (`4.21:1` vs `SLATE`) and `COPPER = (220, 128, 64)` (`4.27:1` vs `SLATE`), added `BRONZE = (120, 62, 22)` (`5.62:1` vs `GOLD`) for `draw_coin` stamped inner detail, and added a `LIGHT` tire rim on `draw_rescuer`.
   - Added `audit_badges()` checking `>= 4.0:1` WCAG relative luminance across all 10 badge accents on `SLATE`/`DARK`/`SHEET`/`CARD`/`INK`, `BRONZE` on `GOLD`, `GREEN` vs `RED` colorblind separation (`>= 180`), `512x512` RGBA dimensions, `>= 9` px margin, `>= 1000` AA edge pixels via `.get_flattened_data()`, `0` near-black semi-transparent bleed, and `badges_sheet.png` `(1792x1280)`.
2. **`tools/art/make_icons.py`**:
   - Replaced double-unpremultiplying `unpremul_fg()` + premultiplied `LANCZOS` resize with `resize_straight_rgba()` + `clean_fg_edges()` (`0` blown-out `(255, 255, 255)` semi-transparent rim pixels vs `37` previously; `min_margin = 10` px).
   - Optimized `shade()` vertical gradient strip via `1 x N` -> `Image.NEAREST` resize (identical pixel output).
   - Raised `COPPER = (220, 128, 64)` (`4.92:1` vs `DARK`, `4.52:1` vs `SHEET_BG`).
   - Added `audit_icons()` checking `>= 4.0:1` WCAG relative luminance across all 10 icon accents on `DARK`/`SHEET`/`CARD`/`INK`, `RIM` vs `DARK`, `256x256` RGBA, `>= 10` px margin, `>= 500` AA edge pixels via `.get_flattened_data()`, `0` blown-out white semi-transparent pixels, and `icons_sheet.png` `(1792x1280)`.
3. **`tools/art/make_minimap_icons.py`**:
   - Added `resize_straight_rgba()` in `finish()` alongside `DARK` RGB clamping on `a == 0` and `0 < a < 255` edges (`0` near-black semi-transparent pixels; `min_margin = 12` px).
   - Added `audit_minimap_icons()` checking `>= 4.0:1` WCAG relative luminance across all 6 minimap accents on `DARK`/`SHEET`/`CARD`/`INK`, `GOLD` on `UNKNOWN_BG_RGB`, `DARK` on `GREEN`, `GREEN` vs `GOLD` colorblind separation (`>= 150`), `128x128` RGBA, `>= 8` px margin, `>= 200` AA edge pixels via `.get_flattened_data()`, and `minimap_sheet.png` `(1024x128)`.
4. **`tests/test_icon_sheet.luau`**:
   - Extended with G169 assertions verifying `createIconBadge` aligns `ImageRectOffset`/`ImageRectSize`/`ScaleType.Fit` across all 33 `IconSheet.TILES` keys, `BadgeHelper.list()` 33-badge parity with `IconSheet.keyForBadge` and `rectFor`, and `UiKit.contrastRatioRgb >= 4.0:1` across badge/icon/minimap palettes and `IconBadge` backing surfaces.

## Observed Verification Output
- `python -m py_compile tools/art/make_badges.py tools/art/make_icons.py tools/art/make_minimap_icons.py` -> exit `0`
- `python -W default tools/art/make_badges.py` -> `Generated 33 badges in assets\ui\badges` / `Audit OK: 10 badge accents >= 4.0:1 WCAG contrast; 33 badges 4x supersampled LANCZOS AA + straight-alpha edges verified.` (exit `0`, zero warnings)
- `python -W default tools/art/make_icons.py` -> `Generated 33 icons in assets\ui\icons` / `Audit OK: 10 icon accents >= 4.0:1 WCAG contrast; 33 icons 4x supersampled LANCZOS AA + straight-alpha rim edges (>=10 px margin) verified.` (exit `0`, zero warnings)
- `python -W default tools/art/make_minimap_icons.py` -> `Generated 8 minimap icons in assets\ui\minimap` / `Audit OK: 6 minimap accents >= 4.0:1 WCAG contrast; 8 minimap icons 4x supersampled LANCZOS AA + straight-alpha edges verified.` (exit `0`, zero warnings)
- Visually inspected [badges_sheet.png](../../../assets/ui/badges/badges_sheet.png), [icons_sheet.png](../../../assets/ui/icons/icons_sheet.png), and [minimap_sheet.png](../../../assets/ui/minimap/minimap_sheet.png) via `read_file`.
- `stylua tests/test_icon_sheet.luau` & `stylua --check src tests` -> exit `0`
- `luau-compile --null tests/test_icon_sheet.luau` -> `compile rc: 0 Compiled 0 KLOC into 10 KB bytecode`
- `luau` on `tests/test_icon_sheet.luau` (with `tests/harness.luau` + `src/**` module prelude) -> `test_icon_sheet rc: 0`
