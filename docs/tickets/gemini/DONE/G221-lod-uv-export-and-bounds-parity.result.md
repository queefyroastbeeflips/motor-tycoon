# G221 Result: LOD `[0, 1]` UV Export & Bounds Parity Audit

## Changes
- **Fixed Missing LOD UV Export (`tools/art/lod_budget.py`):**
  - Switched `bpy.ops.wm.obj_export(..., export_uv=True)` so exported `assets/meshes/lod/*_LOD.obj` files actually include box-projected `[0, 1]` `vt` UV coordinates (all 63 LOD files previously omitted `vt` entries despite in-memory validation).
  - Deduplicated UV validation via `ck.verify_uv_bounds`, added `vt` `[0, 1]` bounds parsing to `inspect_obj()`, and updated `audit_headroom_and_geometry()` to fail on missing or out-of-range LOD UVs.
- **Deduplicated Kit UV Guards (`tools/art/part_kit.py`, `tools/art/prop_kit.py`):**
  - Replaced local duplicate `verify_uv_bounds` implementations with delegation to `car_kit.verify_uv_bounds` and verified both kits export cleanly under Blender 5.3.1.
- **Added OBJ UV Export & Bounds Audits (`tools/art/mesh_bounds.py`):**
  - Added `audit_uv_bounds()`, `audit_lod_uvs()`, and `--audit-lod-uvs` CLI check verifying finite `[0, 1]` `vt` entries across all `assets/meshes/lod/*_LOD.obj` exports alongside `--compare-lite`, `--audit-clearance` (`CarMeshes.luau` bounds parity), `--audit-wrecks`, `--audit-parts-props`, and `--audit-geometry`.
- **Regenerated LODs, Contact Sheet & Manifest:**
  - Ran Blender 5.3.1 (`tools/art/lod_budget.py`) updating all 63 `assets/meshes/lod/*_LOD.obj` exports (`123,741` total `vt` entries, `0` out-of-range UVs, `Max |dMinY| = 0.00000`), inspected the rendered `lod_sheet_g221.png` contact sheet, refreshed `docs/CONTENT/MESH_MANIFEST.md`, and added `CarMeshes.GEOMETRY` / `SET_OF` bounds assertions in `tests/test_mesh_budget.luau`.

## Verification
- Blender 5.3.1 `--background --python tools/art/lod_budget.py`, `part_kit.py`, and `prop_kit.py`: exit `0`, 0 errors.
- `python tools/art/lod_budget.py --report-only`: OK (`63 LODs`, `0` drifts/overflows/geometry issues, all `[0, 1]` UVs present).
- `python tools/art/mesh_bounds.py --audit-lod-uvs --compare-lite --audit-clearance --audit-parts-props --audit-wrecks --audit-geometry`: OK (`0` errors across all audits).
- `stylua --check src tests`, `selene src`, and `python -u tools/run_tests.py --require-types`: passed (`382 ok, 0 failed`, `0 new` types).
