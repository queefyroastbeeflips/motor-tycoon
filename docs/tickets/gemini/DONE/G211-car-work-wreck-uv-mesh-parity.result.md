# G211 Result: `car_kit`, `work_kit`, & `wreck_kit` Blender 5.3 UV `[0, 1]` Bounds & Vehicle/Work/Wreck Mesh Parity Audit

## Changes
- `tools/art/car_kit.py`:
  - Added `verify_uv_bounds(obj, label)` checking non-empty `[0, 1]` finite UV coordinates and non-null material slots (`uv_layers >= 1`, `len(uv_layer.data) > 0`, `mat_slots >= 1`, `empty_mats == 0`) and wired it into `export()`.
- `tools/art/work_kit.py` & `tools/art/wreck_kit.py`:
  - Wired `ck.verify_uv_bounds(...)` inside `work_kit.build()` and `wreck_kit._ensure_uv_and_materials(...)` (`Body`, `Trim`, `Interior`, and decimated `Lite` shells).
- `tools/art/mesh_bounds.py`:
  - Added `assets/meshes/work` to `DEFAULT_GEOMETRY_FOLDERS` so `--audit-geometry` checks all 9 vehicle/work/part/prop/wreck folders by default.
- `assets/meshes/work/*.obj` & `docs/CONTENT/MESH_MANIFEST.md`:
  - Re-exported `assets/meshes/work/` (`Forklift_{Body,Trim}.obj`, `UtilityTrailer_{Body,Trim,LampR}.obj`) under Blender 5.3.1 after the geometry audit caught legacy uncleaned `work` OBJs (`74 dup_verts, 40 degen_faces` -> `0 dup_verts, 0 degen_faces, 0 zero_normals`; `Forklift 608 tris`, `UtilityTrailer 524 tris`).
  - Regenerated `docs/CONTENT/MESH_MANIFEST.md` via `python tools/art/manifest.py` (`10 groups, 663502 faces`).

## Verification
- `blender --background --python tools/art/work_kit.py -- assets/meshes/work` (`NOPREVIEW=1`, Blender 5.3.1): exit `0`, `[0, 1]` UV & materials verified (`Forklift 608 tris`, `UtilityTrailer 524 tris`).
- `blender --background --python tools/art/car_kit.py -- <scratch>\g211_cars Pickup TowTruck` (`NOPREVIEW=1`, Blender 5.3.1): exit `0` (`Pickup 6364 tris`, `TowTruck 5560 tris`).
- `blender --background --python tools/art/wreck_kit.py -- <scratch>\g211_wrecks Coupe` (`NOPREVIEW=1`, Blender 5.3.1): exit `0` (`Coupe 6344 tris`, `D1/D2/D3 6374 tris`).
- `python tools/art/mesh_bounds.py --audit-clearance --audit-wrecks --compare-lite --audit-geometry`:
  - `--audit-clearance`: `OK (0 errors)` across `cars` (`11`), `cars_lite` (`2`), `cars_game_lite` (`8`), `cars_narrow` (`19`), `cars_narrow_lite` (`19`).
  - `--audit-wrecks`: `OK (0 errors)` (`36` kits / `9` LODs, `Max |LOD - Kit min_y| = 0.00000`).
  - `--compare-lite`: `OK (0 unexpected drifts)`.
  - `--audit-geometry`: `OK (0 errors)` across all `9` folders (`466` OBJs across `cars*`/`work`/`parts`/`props`/`wrecks`, `0 dup_verts`, `0 degen_faces`, `0 zero_normals`).
- `python tools/art/manifest.py --dry-run`: `10 groups, 663502 faces`, exact parity with `docs/CONTENT/MESH_MANIFEST.md`.
