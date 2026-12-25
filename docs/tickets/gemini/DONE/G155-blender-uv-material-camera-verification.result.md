# G155 Result: Blender UV/Material Slot & Studio Camera Elevation Verification (`RecoveryBuggy` / `DumpTruck` / `RollbackWrecker` / `work_kit`)

## Summary
Audited `tools/art/car_kit.py`, `tools/art/work_kit.py`, and `tools/art/render_previews.py` in headless Blender 5.3.1 for `RecoveryBuggy`, `DumpTruck`, `RollbackWrecker`, `Forklift`, and `UtilityTrailer`.

## Root Causes Found & Fixed
- **Material-slot wipe on `bm.to_mesh()` (`tools/art/car_kit.py`)**: `clean_mesh()` and `split_roof()` called `bm.to_mesh(mesh)` without saving and restoring `mesh.materials`, which wiped assigned material slots across parts. Added `_bm_to_mesh_keep_mats(bm, mesh)` and `ensure_uv_and_materials(obj, mat)` so every generated mesh in both `car_kit.py` and `work_kit.py` preserves valid non-null material slots (`mat_slots == 1`, `empty_mats == 0`) and carries an active box-projected `UVMap` (`uv_layers == 1`) without relying on view3d operators.
- **`RecoveryBuggy` door-sill & rear open-cab glass shards (`tools/art/car_kit.py`)**: Skipped side `windows` quads and `rear` cab glass when `car.get("cage")` is set in `glass()`, eliminating the floating blue shard on the open door sill while keeping the low front windshield bar (`screen`).
- **`DumpTruck` bed-floor seam (`tools/art/car_kit.py`)**: Added a full-width floor slab (`box(bm, -w, w, 1.45, 1.78, z0, z1)`) inside `bed_walls()` so tapered rear fenders leave no open daylight slit inside the dump bed.
- **Studio camera elevation & framing (`car_kit.py`, `work_kit.py`, `render_previews.py`)**: Updated `car_kit.preview()` and `work_kit.preview()` to compute subject bounding boxes and frame elevated 3/4 views (`dir = (0.72, 0.60, 0.36)` normalized) from vertical FOV; raised `render_previews.frame_target()` 3/4 elevation (`z_elev = 0.38`) for tall/multi-deck work rigs (`RecoveryBuggy`, `DumpTruck`, `RollbackWrecker`, `HeavyWrecker`, `Flatbed`, `Forklift`).

## Verification
- `C:\Program Files\Blender Foundation\Blender 5.3\blender.exe --background --python ...`: Verified all 8 `RecoveryBuggy` parts, all 7 `DumpTruck` parts, all 8 `RollbackWrecker` parts, plus `Forklift` (2 parts) and `UtilityTrailer` (3 parts) report `uv_layers == 1`, `mat_slots == 1`, `empty_mats == 0`; visually inspected all 5 elevated Cycles renders via `read_file`.
- `python tools/art/manifest.py --dry-run`: Confirmed `10 groups, 663056 faces` consistent with `docs/CONTENT/MESH_MANIFEST.md`.
