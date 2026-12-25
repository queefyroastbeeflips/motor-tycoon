# G133 — Pre-Upload Asset Manifest & ID Validation Audit

**Status:** Complete  
**Date:** 2026-12-25  
**Scope:** `src/shared/Config/CarMeshes.luau`, `src/shared/Config/WheelMeshes.luau`, `src/client/IconSheet.luau`, `src/shared/Config/Badges.luau`, `tests/test_car_meshes.luau`, `tests/test_wheel_meshes.luau`, `tests/test_badges.luau`

## Summary
- **`src/shared/Config/CarMeshes.luau`**:
  - Confirmed `CarMeshes.SET_OF` covers all 13 vehicles in `Config/Vehicles.luau` (and all shop vehicles in `Config/Shops.luau`), every mapped geometry set exists in `CarMeshes.GEOMETRY` with `Body`, and every geometry part name resolves in `CarMeshes.LOOK`.
  - Added `CarMeshes.normalizeAssetId`, `CarMeshes.isValidAssetId`, `CarMeshes.expectedParts`, `CarMeshes.isVehicleReady`, and `CarMeshes.readinessSummary`.
  - Hardened `CarMeshes.parts` and `CarMeshes.seat` against `nil`/non-string `vehicleId`, non-table `IDS`, and unset/zero/malformed asset IDs (`""`, `"   "`, `0`, `"0"`, `"rbxassetid://0"`, `"rbxassetid://"`, negative/fractional/non-numeric), while normalizing valid numeric, numeric-string, and `rbxassetid://<id>` entries to `"rbxassetid://<id>"`.
- **`src/shared/Config/WheelMeshes.luau`**:
  - Added explicit `WheelMeshes.SLOTS = { "Tyre", "Rim", "Brake" }` covering all three wheel mesh slots (`GEOMETRY` + `LOOK`), plus `WheelMeshes.normalizeAssetId`, `WheelMeshes.isValidAssetId`, `WheelMeshes.isReady`, and `WheelMeshes.readinessSummary`.
  - Hardened `WheelMeshes.parts` and `WheelMeshes.yaw` so unset/zero/malformed IDs (`""`, `0`, `"0"`, `"rbxassetid://0"`) and `nil` inputs fail safely without crashing or emitting invalid IDs, while valid numeric, numeric-string, and `rbxassetid://<id>` IDs normalize cleanly.
- **`src/client/IconSheet.luau`**:
  - Added `IconSheet.normalizeAssetId`, `IconSheet.isValidAssetId`, `IconSheet.resolvedSheetId`, and `IconSheet.hasSheetId`.
  - Fixed `IconSheet.createIconBadge` so unset/zero/malformed `IconSheet.SHEET_ID` values (`""`, `0`, `"0"`, `"rbxassetid://0"`, `nil`) safely hide `SheetIcon` (`Image = ""`) and render `FallbackTag`, while valid numeric, numeric-string, or `rbxassetid://<id>` values normalize and render `SheetIcon`.
  - Added `typeof(...) == "string"` guards to `hasTile`, `hasTag`, `rectFor`, `hasBadge`, `keyForBadge`, `tagForBadge`, `hasPassKind`, `hasRegion`, `keyForRegion`, `tagForRegion`, `hasShopItem`, `keyForShopItem`, and `tagFor`.
- **`src/shared/Config/Badges.luau`**:
  - Confirmed 28 core keys in `Badges.IDS` + 5 Season 1 keys in `Badges.FEATURE_IDS` (33 distinct keys total, full `BadgeHelper` and `IconSheet` parity, and `assets/ui/badges/badge_<key>.png` + `assets/ui/icons/icons_sheet.png` present on disk).
  - Added `Badges.parseId`, `Badges.isValidAssetId`, `Badges.formatAssetId`, and `Badges.readinessSummary`.
  - Hardened `Badges.idFor` and `Badges.localKey` against `nil`/empty keys, `""`, `0`, `"0"`, `"rbxassetid://0"`, negative/fractional/`NaN`/`inf` values, and added support for parsing valid numeric strings and `"rbxassetid://<id>"` strings as positive integer badge IDs.
- **`tests/test_car_meshes.luau`, `tests/test_wheel_meshes.luau`, `tests/test_badges.luau`**:
  - Extended test coverage for `Vehicles`/`Shops`/`WheelMeshes.SLOTS`/`Badges` (28 + 5) + `BadgeHelper` + `IconSheet` manifest parity, pre-upload readiness summaries, zero/empty/nil/malformed ID fallback safety, and valid numeric / `rbxassetid://` ID acceptance.

## Verification
- `stylua` on all 7 modified `.luau` files + `stylua --check src`: PASS (`exit 0`).
- `stylua --check tests/test_car_meshes.luau tests/test_wheel_meshes.luau tests/test_badges.luau`: PASS (`exit 0`).
- `selene src/shared/Config/CarMeshes.luau src/shared/Config/WheelMeshes.luau src/client/IconSheet.luau src/shared/Config/Badges.luau`: PASS (`0 errors, 0 warnings, 0 parse errors`).
- `selene src`: PASS (`0 errors, 0 warnings, 0 parse errors`).
- `python -u tools/art/update_car_meshes.py --dry-run`: PASS (`DRY RUN: 323 geometry lines, 76 seat entries, changed=True`).
- `python -u tools/art/mesh_bounds.py --audit-clearance`: PASS (`Audit result: OK (0 errors)`).
- `python -u tools/run_tests.py --require-types`: `compile: 382 ok, 0 failed`, `require cycles: 0`, `types: 0 new`, `162/163 PASS` (all scoped/related tests passed: `PASS test_car_meshes.luau`, `PASS test_wheel_meshes.luau`, `PASS test_badges.luau`, `PASS test_badges_ui.luau`, `PASS test_icon_coverage.luau`, `PASS test_icon_sheet.luau`, `PASS test_config_sanity.luau`; 1 unrelated pre-existing failure in concurrent workspace files `FxPlayer.luau` / `test_ui_contrast.luau`).
- `python -u tools/check_all.py --quick`: `stylua format`, `selene lint`, `rojo build`, `remote rate-limit audit`, `money only via Ledger`, `remotes documented`, `remote coverage` PASS (2 unrelated pre-existing failures: `flags in launch plan` and `test_every_flag_is_read`).
