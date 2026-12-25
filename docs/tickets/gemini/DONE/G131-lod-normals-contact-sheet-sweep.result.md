# G131 — `assets/meshes/lod/*_LOD.obj` Normals, Degenerate Tris & Contact-Sheet Sweep

**Status:** Complete  
**Date:** 2026-12-25  
**Scope:** `tools/art/lod_budget.py`, `assets/meshes/lod/{CrewShed,HydraulicShear,Work_Forklift,Work_UtilityTrailer,Wreck_HatchbackD3}_LOD.obj`, `docs/CONTENT/MESH_MANIFEST.md`

## Summary
- Audited all **63** `assets/meshes/lod/*_LOD.obj` files for normals, triangulation, and degenerate faces:
  - Caught **56** zero-area degenerate triangles (`Work_Forklift_LOD.obj`: `16`, `Work_UtilityTrailer_LOD.obj`: `40`) and **5** zero-length vertex normals (`CrewShed_LOD.obj`, `HydraulicShear_LOD.obj`, `Work_Forklift_LOD.obj`, `Work_UtilityTrailer_LOD.obj`, `Wreck_HatchbackD3_LOD.obj`, 1 each).
- **`tools/art/lod_budget.py`**:
  - Added a `bmesh` cleanup pass after `DECIMATE` (`remove_doubles` at `1e-4`, `dissolve_degenerate` at `1e-4`, `< 1e-8` zero-area face removal, loose vertex cleanup, `triangulate`, `recalc_face_normals`, `shade_flat`, and bound re-centering).
  - Updated `render_contact_sheet` to center arbitrary multi-row batches (`(rows - 1) * 0.5`) and enabled `--report-only --sheet <path>`.
- **Regenerated & Visually Verified**:
  - Re-exported the 5 repaired LOD OBJs via Blender 5.3.1 headless, ran `manifest.py` (`10 groups, 680441 faces`), and visually inspected both rendered contact sheets (`g131_repaired_lods.png`, `g131_lod_sample.png`) via `read_file`: clean flat normals, crisp cast shadows, zero dark shading artifacts, flush grounding.

## Verification
- `python -m py_compile tools/art/lod_budget.py`: PASS.
- `python tools/art/lod_budget.py --report-only`: PASS (`Checked: 63 LOD(s) | 163 -> 63 parts | 292921 -> 102436 tris (65.0% saved) | Max |dMinY|: 0.00000 | Max |dCenterX|: 0.00000 | Max |dCenterZ|: 0.00000 | Status: OK (0 errors)`).
- Geometry audit across `63/63` `*_LOD.obj`: `Degenerate: [] | ZeroVn: [] | NonTri: []`.
- `python tools/art/manifest.py`: PASS (`10 groups, 680441 faces`).
- `stylua --check src` + `python tools/run_tests.py --require-types`: verified after final wrap-up.
