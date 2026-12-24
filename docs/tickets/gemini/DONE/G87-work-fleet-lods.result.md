# G87 Result — Blender `Work` Fleet & Trailer LODs

- **Status:** DONE
- **Changed files:**
  - `tools/art/lod_budget.py`: included `work` kits prefixed as `Work_<kit>` (`Work_Forklift`, `Work_UtilityTrailer`) in `select_lod_targets` so they never overwrite `props`'s `Forklift_LOD.obj`, and added symmetric per-part structural Trim preservation in `decimate_kit_in_blender`.
  - `assets/meshes/lod/Work_Forklift_LOD.obj`: `624 -> 218` tris (`65.1%` saved, `min Y = -1.0`, `dMinY = +0.00`).
  - `assets/meshes/lod/Work_UtilityTrailer_LOD.obj`: `604 -> 216` tris (`64.2%` saved, `min Y = -2.4`, `dMinY = -0.00`).
  - `docs/CONTENT/MESH_MANIFEST.md`: updated via `manifest.py` (`27` LOD files, `609936` total faces).
- **Verification & Visual Inspection:**
  - `"C:\Program Files\Blender Foundation\Blender 5.3\blender.exe" --background --python tools/art/lod_budget.py -- --only Work_Forklift,Work_UtilityTrailer --ratio 0.35` -> exit `0` (`1228 -> 434` tris, `64.7%` saved).
  - `python -B tools/art/lod_budget.py --report-only` & `python -B tools/art/manifest.py` -> exit `0`.
  - Visually inspected rendered preview PNG of both LODs via `read_file`: mast/forks/cage/drawbar/coupler/jack stand/axle intact and pivot-aligned.
- **Studio Check Needed:**
  - Verify `Work_Forklift_LOD.obj` and `Work_UtilityTrailer_LOD.obj` import at expected vehicle/trailer pivots alongside `assets/meshes/work/`.
