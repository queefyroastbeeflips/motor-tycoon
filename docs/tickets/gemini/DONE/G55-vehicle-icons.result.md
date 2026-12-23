# G55 Result — Bespoke Vehicle Icon Art Expansion

- **Status:** DONE
- **Changed files:**
  - `tools/art/make_icons.py`: appended 5 flat-vector 256x256 vehicle icons (`RecoveryBuggy`, `HeavyWrecker`, `RollbackWrecker`, `DumpTruck`, `DuneBuggy`) at indices 28..32 (row 4, cols 0..4) using `_tire` and `_cage_tube` helpers without altering indices 0..27.
  - `assets/ui/icons/icon_RecoveryBuggy.png`, `icon_HeavyWrecker.png`, `icon_RollbackWrecker.png`, `icon_DumpTruck.png`, `icon_DuneBuggy.png`, `icons_sheet.png`, `icons_sheet.jpg`, `manifest.json`: regenerated `7x5` (`1792x1280`) atlas (`33` icons total) and visually verified `icons_sheet.png` via `read_file`.
  - `src/client/IconSheet.luau`: added the 5 row-4 entries to `IconSheet.TILES`, `FALLBACK_TAG` codes (`BUG`, `WRK`, `RBK`, `DMP`, `DUN`), and mapped `VEHICLE_ICON` entries for those 5 vehicles to their bespoke tiles.
  - `tests/test_icon_coverage.luau`, `tests/test_icon_sheet.luau`: updated atlas bounds (`5` rows / `1280` px / `33` tiles) and verified all 5 vehicles map to their bespoke row-4 tiles.
  - `docs/ICONS_STATUS.md`: updated icon count (`33`) and `7x5` sheet documentation.
- **Verification:**
  - `python tools/art/make_icons.py assets/ui/icons` -> `Generated 33 icons in assets/ui/icons`; visually inspected `icons_sheet.png`.
  - `stylua --check src/client/IconSheet.luau` and `selene src/client/IconSheet.luau` -> `0` errors/warnings.
  - `python tools/run_tests.py --require-types` -> `PASS test_icon_coverage.luau`, `PASS test_icon_sheet.luau`, `PASS test_ui_contracts.luau`, `types: 0 new`.
- **Studio Check Needed:**
  - Re-upload `assets/ui/icons/icons_sheet.png` (`7x5`, `1792x1280`) in Creator Hub when uploading the icon atlas so `RecoveryBuggy`, `HeavyWrecker`, `RollbackWrecker`, `DumpTruck`, and `DuneBuggy` render their bespoke shop/garage tiles once `IconSheet.SHEET_ID` is set.
