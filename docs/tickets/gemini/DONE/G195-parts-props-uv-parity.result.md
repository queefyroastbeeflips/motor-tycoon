# G195 Result: `part_kit.py` & `prop_kit.py` Blender 5.3 `[0, 1]` UV Bounds & `assets/meshes/{parts,props}` Parity

## Changes
- `tools/art/part_kit.py`:
  - Updated `part()` to call `ck.ensure_uv_and_materials(obj, mat)` immediately after `ck.finish()` so standalone part helpers return objects with valid `[0, 1]` UV layers and populated material slots before export.
  - Added `verify_uv_bounds(obj, label)` and ran it before export across all 9 parts (`Door`, `Hood`, `Engine`, `Seat`, `GlassPane`, `PassRigTire`, `Tyre`, `Rim`, `Brake`).
- `tools/art/prop_kit.py`:
  - Added `verify_uv_bounds(obj, label)` and validated every exported prop sub-object (81 objects across all 39 prop kits) for `uv_layers >= 1`, `mat_slots >= 1`, `empty_mats == 0`, and finite `[0, 1]` UV coordinates.
  - Re-exported `Wreck` (`prop_Wreck_Shell.obj`, `prop_Wreck_Rust.obj`, `prop_Wreck_Blocks.obj`) in `assets/meshes/props/` under Blender 5.3.1 so `prop_Wreck_Shell.obj` matches the updated `assets/meshes/wrecks/Wreck_Sedan_Lite.obj` dimensions (`Z = 16.926` vs stale `14.117`).
- `tools/art/mesh_bounds.py`:
  - Added `assets/meshes/props` to `DEFAULT_GEOMETRY_FOLDERS`.
  - Added `audit_parts_props()` and `--audit-parts-props` CLI flag checking `assets/meshes/parts` inventory (9 OBJs), `assets/meshes/props` inventory (81 OBJs across 39 sets), ground-pivot bounds, `prop_Wreck_Shell` vs `Wreck_Sedan_Lite` parity, and duplicate vertices / degenerate faces / zero normals.

## Verification
- Blender 5.3.1 `tools/art/part_kit.py` run to scratch: `9/9` parts passed `verify_uv_bounds`, `5426` triangles exported cleanly.
- Blender 5.3.1 `tools/art/prop_kit.py` run to scratch (`NOPREVIEW=1` and full sheet render): `81/81` prop objects across `39` kits passed `verify_uv_bounds`, and `props_sheet.png` was visually inspected.
- `python tools/art/mesh_bounds.py --audit-parts-props`: `OK (0 errors)`.
- `python tools/art/mesh_bounds.py --audit-geometry`: `OK (0 errors)` across all 8 mesh folders (`parts`: 9 OBJs, `props`: 81 OBJs, plus cars/lite/wrecks).
