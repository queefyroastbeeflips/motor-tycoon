# G113 — Blender `cars_narrow` / `cars_narrow_lite` Wheel-Arch Clearance & Contact-Sheet Visual Audit

**Status:** Complete  
**Date:** 2026-12-25  
**Scope:** `tools/art/mesh_bounds.py`, `tools/art/render_previews.py`, `docs/CONTENT/CAR_MESHES.md`

## Summary
- Audited all **19** `cars_narrow` (**128** OBJs) and **19** `cars_narrow_lite` (**109** OBJs) kits via `tools/art/mesh_bounds.py --audit-clearance --compare-lite assets/meshes/cars_narrow assets/meshes/cars_narrow_lite`:
  - `19/19` kits in both sets hit exact `BodyMinY = -1.250`, `KitMinY = -1.250`, `Clearance = 1.250` studs, `ArchMinR >= 1.789` (`1.789–1.791`), and `BodyIntr = 0`.
  - `19/19` `cars_narrow_lite` kits match `src/shared/Config/CarMeshes.luau` (`Luau = OK`).
  - `cars_narrow` vs `cars_narrow_lite` body parity has `0` unexpected drifts (`max |dMinY| = 0.0000`, `max |dSizeY| = 0.0000`, `max |dCenterY| = 0.0000`).
- Added `--prefer-narrow` and `--prefer-narrow-lite` options to `tools/art/render_previews.py` so `--sheet` renders all 19 narrow kits at their configured `nt` wheel tracks (`3.00–3.90`).
- Rendered 3 Cycles clearance sheets in Blender 5.3.1 (`g113_narrow_1.png`, `g113_narrow_2.png`, `g113_narrow_lite.png`) and visually inspected all 19 `cars_narrow` and all 19 `cars_narrow_lite` models: no mesh defects needed geometry fixes.
- Appended the G113 audit summary to `docs/CONTENT/CAR_MESHES.md`.

## Verification
- `python tools/art/mesh_bounds.py --audit-clearance --compare-lite assets/meshes/cars_narrow assets/meshes/cars_narrow_lite`: PASS (`0` errors, `0` unexpected drifts).
- Blender 5.3.1 headless Cycles `--sheet` renders (`g113_narrow_1.png`, `g113_narrow_2.png`, `g113_narrow_lite.png`) inspected via `read_file`: PASS.
- `python -m py_compile tools/art/render_previews.py` and `python tools/run_tests.py --require-types`: PASS (`163/163`).
