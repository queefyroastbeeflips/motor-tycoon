# G142 — `part_kit.py` & `prop_kit.py` `bmesh` Cleanup Pass

## Summary
Wired deterministic `car_kit.clean_mesh` (`bmesh` `remove_doubles`, `dissolve_degenerate`, zero-area prune, triangulation, normal recalculation) cleanly across `tools/art/part_kit.py` and `tools/art/prop_kit.py`, regenerated `parts/` and `props/` in Blender 5.3.1 headless, updated the 11 affected prop OBJs with identical axis bounds, and verified all geometry and LOD checks pass with zero issues.

## Changes
- `tools/art/part_kit.py`: Added `recalc_normals=True` forwarding on `part` and `obj_of` into `car_kit.finish(..., recalc_normals=recalc_normals)`.
- `tools/art/prop_kit.py`: Added `recalc_normals=True` forwarding on `obj_of` and wired `car_kit.clean_mesh(...)` directly into `wreck()` (`smooth=True`) and `rust_patches()` (`recalc_normals=False, smooth=False` for open sheets).
- `assets/meshes/props/*.obj` (`11` files updated): `prop_Crate_Frame.obj`, `prop_CrewTrophy_Trophy.obj`, `prop_EngineHoist_Hoist.obj`, `prop_Forklift_Forks.obj`, `prop_Forklift_Mast.obj`, `prop_PressWreck_Bands.obj`, `prop_ScrapBin_Bin.obj`, `prop_Shack_Roof.obj`, `prop_SignPost_Board.obj`, `prop_TyreStack_Tyres.obj`, `prop_WaterTank_Tank.obj` (`dup_verts 328 -> 0`, `degen_faces 24 -> 0`, `verts 21496 -> 21084`, `faces 40750 -> 40493`).
- `docs/CONTENT/MESH_MANIFEST.md`: Appended G142 summary.

## Verification
- `"C:\Program Files\Blender Foundation\Blender 5.3\blender.exe"` headless export of `part_kit.py` (`9` OBJs, `5,426` tris) and `prop_kit.py` (`81` OBJs across `39` props + visually verified `props_sheet.png` via `read_file`).
- `python tools/art/mesh_bounds.py --audit-geometry assets/meshes/parts assets/meshes/props`: `0` dup verts, `0` degen faces, `0` zero normals.
- `python tools/art/mesh_bounds.py --audit-geometry --audit-clearance --audit-wrecks`: `OK (0 errors)`.
- `python tools/art/lod_budget.py --report-only`: `63/63` LODs `OK` (`Max |dMinY|: 0.00000`, `0` tri overflows, `0` geometry issues).
- `python tools/art/manifest.py --root assets/meshes --dry-run`: verified cleanly.
