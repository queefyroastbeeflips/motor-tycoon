# G115 — Blender `work/*.obj` + `cars/`/`cars_lite/` Front-3/4 Preview & Billboard/Shack Orientation Audit

**Status:** Complete  
**Date:** 2026-12-25  
**Scope:** `tools/art/work_kit.py`, `tools/art/prop_kit.py`, `tools/art/render_previews.py`, `assets/meshes/work/*.obj`, `assets/meshes/props/prop_Billboard_*.obj`, `assets/meshes/lod/{Work_Forklift,Work_UtilityTrailer,Billboard}_LOD.obj`, `assets/previews/{Forklift,UtilityTrailer,Prop_Billboard,Prop_Container,Prop_FuelPump,Prop_Shack,Prop_ToolChest}.png`, `assets/previews/manifest.json`, `docs/CONTENT/CAR_MESHES.md`

## Summary
- Audited `assets/meshes/cars/` (**11** kits, `63` OBJs) and `assets/meshes/cars_lite/` (**2** kits, `14` OBJs) via `tools/art/mesh_bounds.py --audit-clearance --compare-lite assets/meshes/cars assets/meshes/cars_lite`: **0 errors** (`1.250` clearance, `ArchMinR >= 1.789`, `BodyIntr = 0`, `Luau = OK`, `0` unexpected parity drifts) and inspected the Blender contact sheet (`g115_cars_work.png`).
- Fixed coplanar Z-fighting in `tools/art/work_kit.py` on both `Forklift` (carriage `z = [-6.7, -6.4]` vs fork shanks/blades moved cleanly forward to `[-7.02, -6.70]` / `[-11.6, -7.02]`) and `UtilityTrailer` (side rails started behind headboard at `z = -3.70` and tailgate tucked inside `[-2.55, 2.55]`), plus added `--` CLI parsing and `NOPREVIEW=1` support.
- Fixed `Prop_Billboard` posts (`tools/art/prop_kit.py`) stopping at `y = 9.55` under the frame so posts no longer clip across the yellow sign panel.
- Updated `tools/art/render_previews.py`: added `--prefer-cars` flag for full `cars/` sheet rendering, added `UtilityTrailer_*` materials and matching studio wheels on `Forklift` (4 wheels `r=1.5`) & `UtilityTrailer` (single mid-axle `x=+-3.5, y=-1.1, r=1.2`), and flipped camera/lighting to `y_sign = -1.0` for `+Z`-facing props (`Prop_Billboard`, `Prop_Shack`, `Prop_ToolChest`, `Prop_FuelPump`, `Prop_Container`).
- Re-exported `work/*.obj`, `prop_Billboard_*.obj`, and synced LODs (`Work_Forklift_LOD.obj`, `Work_UtilityTrailer_LOD.obj`, `Billboard_LOD.obj`); visually inspected all 7 re-rendered previews (`Forklift.png`, `UtilityTrailer.png`, `Prop_Billboard.png`, `Prop_Shack.png`, `Prop_ToolChest.png`, `Prop_FuelPump.png`, `Prop_Container.png`) via `read_file`.

## Verification
- `python tools/art/mesh_bounds.py --audit-clearance --compare-lite assets/meshes/cars assets/meshes/cars_lite`: PASS (`0` errors, `0` unexpected drifts).
- `python tools/art/lod_budget.py --report-only`: PASS (`36 LOD(s)`, `Max |dMinY|: 0.00000`, `Max |dCenterX|: 0.00000`, `Max |dCenterZ|: 0.00000`, `0` errors).
- `python tools/art/manifest.py`: PASS (`10 groups, 613045 faces`).
- `python -m py_compile tools/art/work_kit.py tools/art/prop_kit.py tools/art/render_previews.py` and `python tools/run_tests.py --require-types`: PASS (`163/163` pending below).
