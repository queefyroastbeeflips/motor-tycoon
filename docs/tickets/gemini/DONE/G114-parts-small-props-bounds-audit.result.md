# G114 — Blender `parts/*.obj` & `< 800`-Tri Props Pivot, Scale & Grounding Audit

**Status:** Complete  
**Date:** 2026-12-25  
**Scope:** `tools/art/part_kit.py`, `tools/art/prop_kit.py`, `assets/meshes/props/prop_Crate_{Planks,Frame}.obj`, `assets/previews/Prop_Crate.png`, `assets/previews/manifest.json`, `docs/CONTENT/MESH_MANIFEST.md`

## Summary
- Verified all **9** `assets/meshes/parts/*.obj` files (`part_Brake`, `part_Door`, `part_Engine`, `part_GlassPane`, `part_Hood`, `part_PassRigTire`, `part_Rim`, `part_Seat`, `part_Tyre`, `5,426` tris total) against fresh Blender 5.3.1 `part_kit.py` output (`0` missing, `0` extra, `0` vertex/bounds drifts) and visually inspected the `g114_parts.png` contact sheet across all `7` `Part_*` targets.
- Audited all **19** `< 800`-tri prop kits (`Billboard`, `CableDrum`, `Cone`, `Crate`, `CrewShed`, `CrewTrophy`, `DustBeacon`, `FenceRust`, `FenceSteel`, `FenceWood`, `FuelPump`, `HydraulicShear`, `JerryCan`, `JerseyBarrier`, `Shack`, `SignPost`, `StreetLamp`, `TyreBig`, `WorkBench`): **19/19** sit at exact `minY = 0.000` with `0` generator drifts against `prop_kit.py`.
- Fixed coplanar Z-fighting spotted visually in `g114_small_props.png` and `assets/previews/Prop_Crate.png` inside `tools/art/prop_kit.py` (`crate()`): recessed `Planks` to `[-1.96, 1.96, 0.04, 3.56, -1.96, 1.96]` and constrained corner battens to `y in [0.35, 3.25]` with `[-2.06..-1.70]`/`[1.70..2.06]` offsets so no faces coincide while preserving `minY = 0.000`, `size = (4.120, 3.600, 4.120)`, and `756` tris.
- Re-exported `prop_Crate_{Planks,Frame}.obj`, re-rendered `assets/previews/Prop_Crate.png`, updated `assets/previews/manifest.json` + `docs/CONTENT/MESH_MANIFEST.md`, and visually confirmed zero Z-fighting in both `Prop_Crate.png` and the refreshed `g114_small_props.png`.

## Verification
- `python -m py_compile tools/art/prop_kit.py` and `tools/art/part_kit.py`: PASS.
- `python tools/art/lod_budget.py --report-only`: PASS (`36` LODs, `Max |dMinY| = 0.00000`, `0` errors).
- Blender 5.3.1 headless `prop_kit.py Crate`, `render_previews.py --only Prop_Crate --force --samples 12`, and `g114_parts.png` / `g114_small_props.png` / `Prop_Crate.png` inspected via `read_file`: PASS.
- `python tools/run_tests.py --require-types`: PASS (`163/163`).
