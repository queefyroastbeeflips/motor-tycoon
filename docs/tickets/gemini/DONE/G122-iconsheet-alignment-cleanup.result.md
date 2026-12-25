# G122 — `IconSheet`, `make_icons.py` & `docs/ICONS_STATUS.md` Tile Alignment & Cleanup Pass

**Status:** Complete  
**Date:** 2026-12-25  
**Scope:** `tools/art/make_icons.py`, `assets/ui/icons/icon_*.png`, `assets/ui/icons/icons_sheet.{png,jpg}`, `assets/ui/icons/manifest.json`, `docs/ICONS_STATUS.md`, `tests/test_icon_sheet.luau`

## Summary
- **`tools/art/make_icons.py`**:
  - Fixed `finish()` drop-shadow & rim clipping: compositing now runs on a padded canvas and auto-fits any oversized artwork/shadow cleanly inside a `>= 10 px` border on `256x256` output (`clamp_offset`).
  - Re-ran `python tools/art/make_icons.py assets/ui/icons`: eliminated bottom shadow clipping on `Coins` (`y1 = 256 -> <= 246`) and tight edge proximity on `CopperWire`, `GoldWire`, `Winch`, `HeavyWrecker`, `RollbackWrecker`, `DumpTruck`, and `DuneBuggy` (`33/33` icons checked, `0` margin violations `< 8 px`).
  - Visually inspected regenerated [icons_sheet.png](file:///C:/Users/Parker/Documents/MotorTycoon/assets/ui/icons/icons_sheet.png) via `read_file`: clean centering and rim/shadow margins across all 33 tiles.
- **`assets/ui/icons/manifest.json` & `docs/ICONS_STATUS.md`**:
  - Updated `badges` in `manifest.json` to list all **33** badges (adding the 5 Season 1 `Badges.FEATURE_IDS` badges: `rescuer`, `good_neighbour`, `story_start`, `skilled`, `crew_boss` alongside the 28 core keys).
  - Updated `docs/ICONS_STATUS.md` badge counts (`28 -> 33`, `IDS` + `FEATURE_IDS`) and Next Owner upload steps (`icons_sheet.png` `IconSheet.SHEET_ID` + all 33 badges).
- **Tests (`tests/test_icon_sheet.luau`)**:
  - Added contiguous 33-slot uniqueness checks across `(0,0)..(4,4)` (`0` overlaps/gaps) and `IconSheet.createIconBadge` fallback vs `SHEET_ID` image alignment verification.

## Verification
- `python -m py_compile tools/art/make_icons.py`: PASS.
- `python tools/art/make_icons.py assets/ui/icons` + Pillow margin check: `Generated 33 icons`, `Margin violations (<8px): []`.
- `stylua --check src`: PASS (`exit 0`).
- `selene src`: PASS (`0 errors, 0 warnings, 0 parse errors`).
- `python tools/run_tests.py --require-types`: PASS (`compile: 382 ok, 0 failed`, `require cycles: 0`, `types: 0 new`, `163/163 PASS`).
