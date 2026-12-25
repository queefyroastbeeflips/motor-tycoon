# G140 — Full-Kit `assets/meshes/lod/` Blender Contact Sheet & `MapBudget` Chunk-Cap Headroom Verification

## Summary
Audited all `63/63` LOD kits under `assets/meshes/lod/` via `tools/art/lod_budget.py`, fixed multi-row `--sheet` camera framing so all 11 rows fit cleanly inside `1600x960`, added automated `MapBudget` chunk-cap headroom + geometry checks (`audit_headroom_and_geometry`), and repaired duplicate vertices on the 5 pre-G131 LOD files.

## Changes
- `tools/art/lod_budget.py`:
  - Updated `render_contact_sheet` camera distance, `look_at`, `lens=32`, and ground plane extent for `> 6`-kit batches so row 11 (`Work_UtilityTrailer_LOD`, `Part_Rim_LOD`, `Part_PassRigTire_LOD`) stays comfortably inside the `1600x960` PNG.
  - Added `audit_headroom_and_geometry(limits, lod_records)` asserting `0` `KIT_TRI_BUDGET` overflows, `MapBudget.MAX_PARTS_PER_CHUNK = 1500` chunk headroom (`500` road ceiling -> `1000` non-road chunk headroom; `163 -> 63` MeshParts; worst-case multi-part capacity `375 -> 1500` parts/chunk = `4.0x` gain), and `mesh_bounds.audit_obj_geometry` (`0` duplicate verts, `0` degenerate faces, `0` zero normals).
- `assets/meshes/lod/{EngineHoist_LOD,Forklift_LOD,Part_PassRigTire_LOD,PressWreck_LOD,ScrapBin_LOD}.obj`: Re-exported in Blender 5.3.1 headless (`bmesh` cleanup eliminated `57` remaining duplicate vertices).
- `docs/CONTENT/MESH_MANIFEST.md`: Appended G140 verification summary.

## Verification
- `"C:\Program Files\Blender Foundation\Blender 5.3\blender.exe" --background --python tools/art/lod_budget.py -- --report-only --sheet ...`: exit `0`; visually inspected `g140_full_lod_sheet.png` via `read_file` confirming all 63 kits across 11 rows render inside frame, grounded cleanly with flat normals.
- `python tools/art/lod_budget.py --report-only`: `63/63` LODs, `292921 -> 102422` tris (`65.0%` saved), `Max |dMinY|: 0.00000`, `Max |dCenterX|: 0.00000`, `Max |dCenterZ|: 0.00000`, `0` tri overflows, `0` dup verts, `0` degen faces, `0` zero normals.
- `python tools/art/manifest.py --root assets/meshes --dry-run`: `10 groups, 663280 faces (dry-run)`.
