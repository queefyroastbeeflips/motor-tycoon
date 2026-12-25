# G144 Result: UI Icon, Badge & Minimap Colorblind Contrast & Alpha-Halo Fringe Audit

## Summary
- Audited and updated `tools/art/make_icons.py`, `tools/art/make_badges.py`, and `tools/art/make_minimap_icons.py` to eliminate premultiplied dark alpha-halo fringes and improve deuteranopia / dark-slate contrast across all UI sprite sheets.
- Regenerated all 33 icon PNGs + `assets/ui/icons/icons_sheet.png`, all 33 badge PNGs + `assets/ui/badges/badges_sheet.png`, and all 8 minimap PNGs + `assets/ui/minimap/minimap_sheet.png`.
- Added G144 fallback-glyph and locked-badge state assertions in `tests/test_icon_sheet.luau`.

## Root Fixes
- **`tools/art/make_icons.py`**: Separated drop shadow (`shadow`) from the foreground layer (`fg_work`), initialized foreground transparent pixels with `RIM_RGB = (236, 240, 247)` instead of `(0, 0, 0)` before `LANCZOS` downsampling, and restored straight-alpha RGB via `unpremul_fg()` before compositing onto the blurred drop shadow so semi-transparent rim edges carry light rim RGB instead of black fringe. Verified `min_margin = 10` px across all 33 tiles.
- **`tools/art/make_badges.py`**: Updated palette contrast for deuteranopia and `#2E3442` `SLATE` backgrounds (`RED = (242, 82, 82)`, `GREEN = (76, 224, 150)`, `PURPLE = (196, 128, 255)`), switched `draw_barn` door fill from `COPPER` to `GOLD` (`2.06` deuteranopia luminance contrast vs `1.01` before), and filled transparent canvas RGB with `DARK` in `finish()` (`dark_edge_files = 0`, `min_margin = 9` px across 33 badges). All badge accents achieve `>= 3.40` sRGB contrast and `>= 3.71` deuteranopia contrast vs `SLATE`.
- **`tools/art/make_minimap_icons.py`**: Adjusted `GREEN = (72, 224, 165)` for crisp legibility and filled transparent canvas RGB with `DARK` in `finish()` (`near_black_fringe_files = 0`, `min_margin = 12` px across 8 minimap icons).
- **`tests/test_icon_sheet.luau`**: Verified every `IconSheet.TILES` key resolves to a 2–3 character `fallbackGlyph` and `createIconBadge(..., locked = true)` sets `ImageTransparency = 0.45`, `TextTransparency = 0.35`, and `"LCK\n..."` prefix.

## Visual & Automated Verification
- Visually inspected `assets/ui/icons/icons_sheet.png`, `assets/ui/badges/badges_sheet.png`, and `assets/ui/minimap/minimap_sheet.png` via `read_file` at high resolution.
- `python -m py_compile tools/art/make_icons.py tools/art/make_badges.py tools/art/make_minimap_icons.py` -> exit `0`
- `python tools/art/make_icons.py`, `make_badges.py`, `make_minimap_icons.py` -> regenerated `33 + 33 + 8` icons & 3 sheets cleanly
- `stylua tests/test_icon_sheet.luau && stylua --check src tests` -> exit `0`
- `selene src` -> `0 errors, 0 warnings`
- `python -u tools/run_tests.py --require-types` -> `compile: 382 ok, 0 failed`, `require cycles: 0`, `types: 0 new`, `163/163 PASS`
