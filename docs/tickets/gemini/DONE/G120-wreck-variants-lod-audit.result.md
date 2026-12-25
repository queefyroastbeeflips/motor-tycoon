# G120 — Remaining `wrecks/` `D1`/`D2`/`D3` Non-Base Kits LOD Generation & Budget Verification

**Status:** Complete  
**Date:** 2026-12-25  
**Scope:** `tools/art/lod_budget.py`, `assets/meshes/lod/Wreck_*D{1,2,3}_LOD.obj`, `docs/CONTENT/MESH_MANIFEST.md`

## Summary
- Updated `tools/art/lod_budget.py` (`select_lod_targets`) to include all damaged wreck variants (`D1`, `D2`, `D3`) alongside the 9 base wrecks (`36/36` wreck kits instead of `9/36`).
- Generated **27** single-mesh `*_LOD.obj` files in `assets/meshes/lod/` via Blender 5.3.1 headless `DECIMATE` (`ratio = 0.35`, `Wreck_{Coupe,Cruiser,Hatchback,Muscle,Pickup,Sedan,Trail,Van,Wagon}D{1,2,3}_LOD.obj`), cutting every wreck variant from `6,504–8,826` tris across 3 parts to `2,276–3,088` tris (under the `3,500` budget) in 1 mesh.
- Verified `63/63` LODs (`Checked: 63 LOD(s) | Max |dMinY|: 0.00000 | Max |dCenterX|: 0.00000 | Max |dCenterZ|: 0.00000 | Status: OK`), regenerated `docs/CONTENT/MESH_MANIFEST.md` via `tools/art/manifest.py`, and visually inspected `g120_wreck_variant_lods.png` (`Trail`/`Van`/`Wagon` `D1..D3` LODs grounded cleanly with crisp roof racks and silhouettes).

## Verification
- `python -m py_compile tools/art/lod_budget.py`: PASS.
- `python tools/art/lod_budget.py --report-only`: PASS (`63 LOD(s)`, `0` missing, `0` orphans, `0` drifts, `Max |dMinY| = 0.00000`).
- `python tools/art/manifest.py`: PASS (`10 groups, 680497 faces`).
- `python tools/run_tests.py --require-types`: PASS (`compile: 382 ok, 0 failed`, `require cycles: 0`, `types: 0 new`, `163/163 PASS`).
