# G185 Result — Map & Store Art `get_flattened_data` / Straight-Alpha Edge Verification

- Status: DONE
- Files changed:
  - `tools/art/make_map_art.py`
  - `tools/art/make_store_pack.py`
  - `assets/ui/map/*` (regenerated tiles, contact sheets, and `manifest.json`)
  - `assets/store/*.png` (regenerated store pack artwork)
  - `tests/test_map_zones.luau`
- Summary:
  - Added `get_flattened_pixels(im)` (`im.get_flattened_data()` with Pillow fallback) and `resize_straight_rgba(im, size)` unpremultiplying LANCZOS alpha channels in both `tools/art/make_map_art.py` and `tools/art/make_store_pack.py`.
  - Seeded transparent supersample canvas pixels with adjacent rim/fill RGB (`(*rgb, 0)`) before LANCZOS downsampling in `finish_icon`, `build_locked_overlay`, `aa_rounded_rectangle`, and `aa_ellipse` to prevent dark-fringe edge bleed.
  - Added contrast (`15.35:1`) and straight-alpha semi-transparent AA pixel audit (`169648` pixels) at the end of `make_map_art.py`, closed `Image.open(path)` cleanly via context manager in `make_store_pack.py`, and added `MapZones`/`MapScreen` asset contract assertions in `tests/test_map_zones.luau`.
- Verification:
  - `python -m py_compile tools/art/make_map_art.py tools/art/make_store_pack.py`: exit 0.
  - `python -W default tools/art/make_map_art.py` & `python -W default tools/art/make_store_pack.py`: exit 0 with zero Pillow deprecation or resource warnings.
  - Visually inspected regenerated `assets/ui/map/map_zones_sheet.png`, `assets/ui/map/map_legend_sheet.png`, `assets/store/icon_512.png`, `assets/store/banner_1920x1080.png`, and `assets/store/frame_7_season1_dustbowl.png`.
  - `stylua --check tests/test_map_zones.luau` and `run_subset.py tests/test_map_zones.luau`: `compile: 7 ok`, `PASS tests/test_map_zones.luau`.
