# G198 Result: `skin_preview.py`, `make_yard_scene.py`, `update_car_meshes.py` Blender 5.3 Compatibility & `MESH_MANIFEST.md` Parity

## Changes
- `tools/art/skin_preview.py`:
  - Added Blender `--` CLI argument slicing (`args = sys.argv[sys.argv.index("--") + 1 :] if "--" in sys.argv else sys.argv[1:]`) with default `skin_preview.png`.
  - Guarded `mat.use_nodes = True` behind `getattr(mat, "node_tree", None) is None` in `style()` and `glow()` for Blender 5.3 node-tree compatibility and skipped `None` material slots cleanly.
  - Preserved each car spec's original `stripe` value after iterating skins instead of deleting it via `.pop()`.
- `tools/art/make_yard_scene.py`:
  - Added Blender `--` CLI argument slicing with default `yard_scene.png`.
- `docs/CONTENT/MESH_MANIFEST.md`:
  - Regenerated via `python tools/art/manifest.py` (`10 groups, 663064 faces`) so `prop_Wreck_Shell.obj` and `prop_Wreck_Rust.obj` entries match `assets/meshes/` at 100% parity.

## Verification
- `NARROW=1 LITE=1 blender --background --python tools/art/skin_preview.py -- <scratch>\g198_skin_preview.png Muscle`: Cycles rendered in 36s (`Blender 5.3.1`), visually verified via `read_file`.
- `blender --background --python tools/art/make_yard_scene.py -- <scratch>\g198_yard_scene.png`: Cycles rendered in 38.5s (`Blender 5.3.1`), visually verified via `read_file`.
- `python tools/art/update_car_meshes.py --dry-run` and `blender --background --python tools/art/update_car_meshes.py -- --dry-run`: both exited 0 cleanly (`323 geometry lines, 76 seat entries`).
- `python tools/art/mesh_bounds.py --audit-clearance`: `OK (0 errors)`.
- `python tools/art/manifest.py --dry-run`: `10 groups, 663064 faces`, exact parity with `docs/CONTENT/MESH_MANIFEST.md`.
