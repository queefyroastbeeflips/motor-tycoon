# G235 Result — `CarMeshes.luau` Geometry Sync

## Summary
Synchronized `src/shared/Config/CarMeshes.luau` with current checked-in OBJs via `tools/art/update_car_meshes.py`, resolving the `2` `0.01`-stud `bmesh` cleanup drifts (`UTVLite.Body.center.y` and `PickupGameLite.Glass`), updated `docs/CONTENT/CAR_MESHES.md`, and verified `update_car_meshes.py --dry-run` now reports `changed=False`.

## Changes
- `src/shared/Config/CarMeshes.luau`: Updated `UTVLite.Body.center[2]` (`0.88 -> 0.87`) and `PickupGameLite.Glass` (`size[2] 1.84 -> 1.83`, `center[2] 2.70 -> 2.69`).
- `docs/CONTENT/CAR_MESHES.md`: Added `G235` sync confirmation.
- `tests/test_car_meshes.luau`: Added `G235` assertions for synced `UTVLite.Body` and `PickupGameLite.Glass` bounds.

## Verification
- `python tools/art/update_car_meshes.py --dry-run`: exit `0` (`DRY RUN: 323 geometry lines, 76 seat entries, changed=False`).
- `python tools/art/mesh_bounds.py --audit-clearance --audit-geometry`: exit `0` (`Luau = OK`, `BodyIntr = 0`, `0` geometry errors across all folders).
- `stylua --check src tests`: exit `0`; `selene src`: `0 errors`; `python -u tools/run_tests.py --require-types`: `compile: 382 ok, 0 failed`, `require cycles: 0`, `types: 0 new`, all tests `PASS`.
