# G170 Result: Wreck & Prop UV/Material Slot Parity and LOD Check

## Summary
Updated `tools/art/wreck_kit.py` and `tools/art/prop_kit.py` for `_bm_to_mesh_keep_mats` / `ensure_uv_and_materials` parity with `tools/art/car_kit.py` and `tools/art/work_kit.py` (G155), and verified all wreck kits/damage tiers, all props, LOD budgets, geometry cleanup, and a scratch LOD contact sheet in headless Blender 5.3.1.

## Changes Made
- **[tools/art/wreck_kit.py](file:///C:/Users/Parker/Documents/MotorTycoon/tools/art/wreck_kit.py)**:
  - Added `_ensure_uv_and_materials(obj, mat=None)` to clear stale/interpolated UV layers after deformation (`deform()`) or decimation (`DECIMATE` for `*_Lite`) and recompute a valid `[0, 1]` box-projected `UVMap` while preserving non-null material slots via `ck.ensure_uv_and_materials()`. (Initial Blender 5.3.1 testing caught `Wreck_SedanD1_Lite` drifting to `V = 1.000207` after `DECIMATE`; clearing and re-projecting keeps all UVs strictly within `[0, 1]`.)
  - Applied `_ensure_uv_and_materials()` across `build()` for `Trim`, `Interior`, `Body` (with `rust` material), and `Lite`, as well as imported wreck/LOD OBJs inside `render_sheet()`.
- **[tools/art/prop_kit.py](file:///C:/Users/Parker/Documents/MotorTycoon/tools/art/prop_kit.py)**:
  - Updated `obj_of()` to call `ck.ensure_uv_and_materials(o, mat)` after `ck.finish(...)` so all `PROPS` using `obj_of()` carry a `[0, 1]` `UVMap` and non-null material slot.
  - Updated `wreck()` to call `ck.ensure_uv_and_materials(shell, shell_mat)` after importing `Wreck_Sedan_Lite.obj` and running `ck.clean_mesh(shell, smooth=True)`.
  - Updated `rust_patches()` to convert `out` via `ck._bm_to_mesh_keep_mats(out, mesh)` instead of `out.to_mesh(mesh)` and call `ck.ensure_uv_and_materials(obj, rust_mat)` after `ck.clean_mesh(...)`.

## Repo Assets & Scratch OBJ Comparison
- No checked-in OBJs, LODs, `CarMeshes.luau`, or `docs/CONTENT/MESH_MANIFEST.md` were modified (out of scope for G170; `car_kit.export` exports with `export_materials=False, export_uv=False`).
- Scratch OBJ exports generated in Blender 5.3.1 into `<artifact_scratch>` were audited against checked-in OBJs:
  - `wrecks` (144/144 OBJs, no missing/extra files): 144 files differ in geometry/tri counts vs checked-in `assets/meshes/wrecks` (e.g., `Wreck_CoupeD1_Body.obj`: 2,168 vs 2,212 tris, generated without `NARROW=1` / current `car_kit.py`); scratch audit passed with `0` duplicate verts, `0` degenerate faces, and `0` zero normals.
  - `props` (81/81 OBJs, no missing/extra files): 65 files differ in OBJ text/formatting; 63 of 65 have identical tri/vert counts (0 geometry diff), while `prop_Wreck_Shell.obj` (571 vs 576 tris) and `prop_Wreck_Rust.obj` (66 vs 94 tris) reflect `clean_mesh` on the imported `Wreck_Sedan_Lite.obj`; scratch audit passed with `0` duplicate verts, `0` degenerate faces, and `0` zero normals.

## Verification
- **Headless Blender 5.3.1 UV & Material Verification** (`C:\Program Files\Blender Foundation\Blender 5.3\blender.exe --background --python <artifact_scratch/verify_g170.py>`):
  - `wreck_kit.py`: Verified all 9 wreck classes (`Hatchback`, `Sedan`, `Coupe`, `Wagon`, `Muscle`, `Pickup`, `Van`, `Trail`, `Cruiser`) x 4 tiers (base, `D1`, `D2`, `D3`) = 144 mesh parts (`Body`, `Trim`, `Interior`, `Lite`); all reported `uv_layers == 1`, `mat_slots >= 1`, `empty_mats == 0`, and UV coordinates within `[0, 1]`.
  - `prop_kit.py`: Verified all 39 props / 81 mesh parts in `PROPS`; all reported `uv_layers == 1`, `mat_slots >= 1`, `empty_mats == 0`, and UV coordinates within `[0, 1]`.
- **`python tools/art/lod_budget.py --report-only`**:
  - `63` LODs checked (`163 -> 63` MeshParts, `292,721 -> 102,422` tris, `65.0%` reduction), `Max |dMinY|: 0.00000`, `Max |dCenterX|: 0.00000`, `Max |dCenterZ|: 0.00000`, `0` missing/orphan LODs, `0` tri-budget overflows, `0` dup verts, `0` degen faces, `0` zero normals.
- **`python tools/art/mesh_bounds.py --audit-geometry --audit-wrecks`**:
  - Wreck audit: `36` kits / `144` OBJs (`9` LODs verified, `Max |Lite - Body min_y|: 0.0739`, `Max |LOD - Kit min_y|: 0.00000`), `OK (0 errors)`.
  - Geometry audit: `515` OBJs across `cars`, `cars_lite`, `cars_game_lite`, `cars_narrow`, `cars_narrow_lite`, `parts`, and `wrecks` (`OK (0 errors)` — `0` dup verts, `0` degen faces, `0` zero normals).
- **LOD Spot-Check Sheet** (`blender.exe --background --python tools/art/lod_budget.py -- --report-only --only Wreck_Coupe,Wreck_Pickup,Wreck_Cruiser,Billboard,CrewShed,HydraulicShear --sheet <artifact_scratch/lod_spot.png>`):
  - Rendered to scratch (`6` LODs, `Max |dMinY|: 0.00000`, `0` geometry issues) and visually inspected via `read_file`; all 6 LODs sit cleanly on the ground plane with intact silhouettes and shadows, and no scratch PNGs remain inside the repo.
