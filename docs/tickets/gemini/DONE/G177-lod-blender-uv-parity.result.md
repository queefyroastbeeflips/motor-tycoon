# G177 Result — LOD Blender 5.3 `_bm_to_mesh_keep_mats` / `ensure_uv_and_materials` Parity

- Status: DONE
- Files changed:
  - `tools/art/lod_budget.py`
  - `assets/meshes/lod/*_LOD.obj` (56 regenerated LOD OBJ files)
- Summary:
  - Updated `decimate_kit_in_blender` in `tools/art/lod_budget.py` to replace raw `bm.to_mesh(obj.data)` with `car_kit._bm_to_mesh_keep_mats(bm, obj.data)`, clear stale pre-decimation UV layers, and invoke `car_kit.ensure_uv_and_materials(obj, lod_mat)` with an explicit `[0, 1]` UVMap bounds check and non-null material slot check prior to export.
  - Updated `render_contact_sheet` in `tools/art/lod_budget.py` to run `car_kit.ensure_uv_and_materials(obj, mat)` when staging each LOD mesh.
- Verification:
  - `python -m py_compile tools/art/lod_budget.py`: exit 0.
  - `"C:\Program Files\Blender Foundation\Blender 5.3\blender.exe" --background --python tools/art/lod_budget.py -- --sheet ...\lod_g177_sheet.png`: regenerated all 63 LODs (`292721 -> 102365` tris, `65.0%` savings, `Max |dMinY|: 0.00000`, `0` tri-budget overflows, `0` dup verts, `0` degen faces, `0` zero normals); visually inspected rendered sheet.
  - `python tools/art/lod_budget.py --report-only` and `python tools/art/mesh_bounds.py --check --audit-geometry --audit-wrecks`: OK (`0` errors).
