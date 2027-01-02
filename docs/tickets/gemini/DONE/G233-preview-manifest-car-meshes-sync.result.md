# G233 Result — Preview Manifest Pillow 13.0.0 Audit & `CarMeshes.GEOMETRY` Sync Check

## Summary
Audited `src/shared/Config/CarMeshes.luau` sync via `tools/art/update_car_meshes.py --dry-run`, verified all `109/109` preview PNGs and `assets/previews/manifest.json` under Python `-W error` (`Pillow 13.0.0`), ran a Blender `5.3.1` headless smoke test on `tools/art/scene_kit.py`, and documented findings in `docs/CONTENT/CAR_MESHES.md`.

## Changes
- `tools/art/render_previews.py`:
  - Guarded top-level `bpy`/`mathutils` imports for pure-Python `--audit-manifest` execution, added `seen_cars.add(name)` in the `cars_narrow` fallback path, and implemented `--audit-manifest` (with `--allow-stale-hashes`) using `Image.get_flattened_data()` so Pillow 13 `-W error` runs cleanly.
- `tools/art/update_car_meshes.py`:
  - Updated module docstring for `work`/`cars_game_lite`, matched StyLua spacing on `SEAT.Forklift`, and printed unified diff on `--dry-run`.
- `tools/art/scene_kit.py`:
  - Freed unlinked base wheel template meshes in `wheels()` and added `os.makedirs` in `render()`.
- `docs/CONTENT/CAR_MESHES.md`: Added `G233 Preview Manifest & CarMeshes Geometry Sync Audit` recording exact `0.01`-stud bounds drifts (`UTVLite.Body.center.y`, `PickupGameLite.Glass`), `109/109` pixel parity, and the `34/109` pre-G138/G142/G195 stale SHA-256 hashes.
- `tests/test_car_meshes.luau`: Added `G233` `Forklift` `GEOMETRY` and `SEAT` parity check.

## Verification
- `python -W error tools/art/update_car_meshes.py --dry-run` -> exit `0` (`323` geometry lines, `76` seat entries, `changed=True`: only `0.01`-stud `UTVLite.Body` and `PickupGameLite.Glass` within `LUAU_TOL = 0.02`).
- `python -W error tools/art/render_previews.py --audit-manifest --allow-stale-hashes` -> exit `0` (`109` manifest entries = `109` PNGs = `109` discovered targets; `109/109` `800x500` `RGBA`, `0.000%` border clip, `L mean=181.8..224.2`, `0` warnings; `WARN` on `34` stale hashes at `samples=12`).
- Blender `5.3.1` `scene_kit.py` smoke render -> exit `0`, rendered `scene_kit_smoke.png` (`160x100`, `4` samples) visually inspected via `read_file`.
- `stylua --check src tests`: exit `0`; `selene src`: `0 errors`; `python -u tools/run_tests.py --require-types`: `compile: 382 ok, 0 failed`, all tests `PASS`.
