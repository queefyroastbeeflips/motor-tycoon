# G227 Result — OBJ `vt` UV Export Policy & 19-Kit `cars_narrow` Clearance Audit

## Summary
Audited `vt` UV export policy across all 664 checked-in OBJs (`cars`, `cars_lite`, `cars_game_lite`, `cars_narrow`, `cars_narrow_lite`, `parts`, `props`, `work`, `wrecks`, and `lod`), codified the untextured base-kit vs. UV-exported LOD policy in `tools/art/car_kit.py` and `tools/art/manifest.py`, and verified full ground/wheel-arch clearance and clean geometry across all 19 `cars_narrow` vehicle kits.

## Changes
- `tools/art/car_kit.py`:
  - Added explicit `EXPORT_UV = False` policy constant in `export()` documenting why base kits intentionally omit `vt` on disk (`Part.Color` untextured `MeshPart`s) while still running `verify_uv_bounds()` internally before export.
- `tools/art/manifest.py`:
  - Extended `scan(root)` to count `vt ` lines per OBJ and added `audit_uv_policy(uv_counts)` + `--audit-uv` CLI verification ensuring all 63 `lod/*_LOD.obj` files carry `vt` coordinates and all untextured base groups (`cars*`, `parts`, `props`, `work`, `wrecks`) omit `vt` cleanly.
- `tools/art/render_previews.py`:
  - Added a guard in `main()` raising a `RuntimeError` if `--sheet` resolves zero vehicle targets.
- `docs/CONTENT/MESH_MANIFEST.md`:
  - Added the `G227 UV Export Policy & 19-Kit cars_narrow Clearance Audit` section recording verified per-folder `vt` counts and 19-kit `cars_narrow` clearance/geometry metrics.
- `tests/test_car_meshes.luau`:
  - Added `G227` checks asserting `Body` geometry presence and grounded wheel-arch clearance (`minY` in `[-1.40, -1.20]`) across all mapped road vehicles in `CarMeshes.SET_OF`.

## Verification
- `python tools/art/manifest.py --audit-uv --dry-run`: `UV audit result: OK (0 policy violations)` (`63/63` `lod` OBJs with `vt`; `601/601` base kit OBJs with `0` `vt`).
- `python tools/art/mesh_bounds.py --audit-clearance assets/meshes/cars_narrow --audit-geometry`: `19 kits, 128 OBJs`, `BodyMinY = -1.250`, `KitMinY = -1.250`, `Clearance = 1.250`, `ArchMinR >= 1.789`, `BodyIntr = 0`, `0` dup verts, `0` degenerate faces, `0` zero normals (`OK (0 errors)`).
- Blender `5.3.1` headless `render_previews.py -- --prefer-narrow --sheet <scratch>/g227_narrow_clearance.png --samples 6`: exited `0`, visually inspected rendered 19-vehicle clearance sheet (`g227_narrow_clearance.png`).
- `stylua --check src tests`: exit `0`.
- `selene src`: `0 errors`, `0 warnings`, `0 parse errors`.
- `python -u tools/run_tests.py --require-types`: `compile: 382 ok, 0 failed`, `require cycles: 0`, `types: 0 new`, all tests passed (`test_car_meshes.luau`, full suite `PASS`).
