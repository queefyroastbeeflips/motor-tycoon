# G81 Result — Season 1 Prop LODs (`CrewShed`, `HydraulicShear`, `PressWreck`)

- **Status:** DONE
- **Changed files:**
  - `tools/art/lod_budget.py`: added `"CrewShed"`, `"HydraulicShear"`, `"PressWreck"` to `ALWAYS_INCLUDE_PROPS`, added `--only <comma-list>` CLI filtering, and fixed `print_summary()` TOTAL count (`len(lod_records)`).
  - `assets/meshes/lod/CrewShed_LOD.obj` (`516 -> 180` tris, `65.1%` saved, `min_y = 0.00`).
  - `assets/meshes/lod/HydraulicShear_LOD.obj` (`384 -> 134` tris, `65.1%` saved, `min_y = 0.00`).
  - `assets/meshes/lod/PressWreck_LOD.obj` (`816 -> 284` tris, `65.2%` saved, `min_y = 0.00`).
  - `docs/CONTENT/MESH_MANIFEST.md`: regenerated via `manifest.py` (`25` LOD files, `609502` total faces).
- **Verification & Visual Inspection:**
  - `"C:\Program Files\Blender Foundation\Blender 5.3\blender.exe" --background --python tools/art/lod_budget.py -- --only CrewShed,HydraulicShear,PressWreck --ratio 0.35` -> exit `0`.
  - `python tools/art/lod_budget.py --report-only` & `python tools/art/manifest.py` -> exit `0`.
  - Visually inspected rendered preview PNG of all 3 LODs via `read_file`: silhouettes intact, clean `y >= 0` grounding, zero missing faces.
- **Studio Check Needed:**
  - Confirm `CrewShed_LOD`, `HydraulicShear_LOD`, and `PressWreck_LOD` import cleanly alongside base Season 1 props for distant LOD streaming.
