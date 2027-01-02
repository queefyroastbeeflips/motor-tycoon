# G213 Result: Pillow 13+ `get_flattened_data()` & Straight-Alpha Parity Audit (`make_map_art`, `make_skin_textures`, `make_store_pack`)

## Changes
- `tools/art/make_map_art.py`:
  - Removed legacy `get_flattened_pixels()` `getdata()` fallback and switched directly to Pillow 13+ `tile.get_flattened_data()`.
- `tools/art/make_skin_textures.py`:
  - Removed legacy `get_flattened_pixels()` `getdata()` fallback and switched directly to `img.get_flattened_data()` inside `audit_skin_assets()`.
- `tools/art/make_store_pack.py`:
  - Removed legacy `get_flattened_pixels()` `getdata()` fallback.
  - Wrapped every `Image.open(...)` read in `paste_icon`, `paste_framed_photo`, `build_icon_512`, `build_banner_1920`, `paste_studio_card`, and `generate_all` in `with Image.open(...)` context managers to prevent `ResourceWarning`.
  - Added per-output RGB/dimensions/pixel-count audit via `im.get_flattened_data()` in `generate_all()`.

## Verification
- `python -W error tools/art/make_map_art.py <scratch>\g213_map`: exit `0`, zero warnings (`Audit OK: map/legend contrast 15.35:1, 169648 straight-alpha AA pixels verified.`).
- `python -W error tools/art/make_skin_textures.py <scratch>\g213_skins`: exit `0`, zero warnings (`Rendered 47`, `0 dark/white bleed across 259245 AA edge pixels`).
- `python -W error tools/art/make_store_pack.py <scratch>\g213_store`: exit `0`, zero warnings (`Audit OK: 9 store pack PNGs verified via get_flattened_data().`).
- Pixel-for-pixel comparison against committed assets:
  - `assets/ui/map`: `18 PNGs compared, pixel_diffs=0`
  - `assets/ui/skins`: `46 PNGs compared, pixel_diffs=0`
  - `assets/store`: `9 PNGs compared, pixel_diffs=0`
- Visually inspected `map_zones_sheet.png`, `map_legend_sheet.png`, `skins_sheet.png`, `banner_1920x1080.png`, `icon_512.png`, and `frame_7_season1_dustbowl.png` via `read_file`: clean edges, zero halos, sharp typography.
- `python -u tools/run_tests.py --require-types`: checking completion (`test_skin_swatches.luau`, `test_map_zones.luau`, full suite).
