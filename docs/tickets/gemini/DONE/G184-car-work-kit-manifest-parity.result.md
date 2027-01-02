# G184 Result — `car_kit.py`, `work_kit.py` Blender 5.3 Parity & `MESH_MANIFEST.md` Sync

- Status: DONE
- Files changed:
  - `tools/art/car_kit.py`
  - `tools/art/work_kit.py`
  - `docs/CONTENT/MESH_MANIFEST.md`
- Summary:
  - Guarded `mat.use_nodes` and `world.use_nodes` assignments in `tools/art/car_kit.py` and `tools/art/work_kit.py` with `if getattr(..., "node_tree", None) is None` so headless Blender 5.3 / 6.0 preview renders and builds execute with zero deprecation warnings.
  - Added pre-export `ensure_uv_and_materials` validation inside `car_kit.export()` (also used by `work_kit.py`) verifying `uv_layers >= 1`, `mat_slots >= 1`, and zero empty material slots before exporting OBJs.
  - Audited `tools/art/*.py` confirming all Pillow pixel readers (`make_map_art.py`, `make_store_pack.py`, `make_badges.py`, `make_icons.py`, `make_minimap_icons.py`, `make_skin_textures.py`) use `get_flattened_data()` safely and regenerated `docs/CONTENT/MESH_MANIFEST.md` (`10 groups, 663097 faces`) to restore 100% parity with regenerated `assets/meshes/lod/` meshes.
- Verification:
  - `python -m py_compile tools/art/car_kit.py tools/art/work_kit.py`: exit 0.
  - `"C:\Program Files\Blender Foundation\Blender 5.3\blender.exe" --background --python tools/art/work_kit.py -- ...\g184_v2 Forklift` and `car_kit.py -- ...\g184_v2 Coupe`: exit 0 with zero Blender warnings; inspected rendered PNG previews (`Forklift_front.png`, `Forklift_side.png`, `UtilityTrailer_front.png`, `Coupe_front.png`).
  - `python tools/art/manifest.py --dry-run` (`10 groups, 663097 faces`) and `python tools/art/mesh_bounds.py --check --audit-clearance --compare-lite --audit-geometry --audit-wrecks`: OK (`0` errors).
