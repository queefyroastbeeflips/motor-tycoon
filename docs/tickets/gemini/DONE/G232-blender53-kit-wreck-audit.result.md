# G232 Result — Blender 5.3.1 Headless `car_kit`/`work_kit`/`wreck_kit` Smoke Sweep & Geometry Audit

## Summary
Verified Blender `5.3.1` headless `--` CLI execution (`NOPREVIEW=1`) across `tools/art/car_kit.py`, `tools/art/work_kit.py`, and `tools/art/wreck_kit.py` into scratch, audited generated geometry (`mesh_bounds.py --audit-geometry`) and checked-in repo wrecks/LODs (`--audit-wrecks --audit-geometry`, `lod_budget.py --report-only`), and added `CarMeshes.GEOMETRY` work-kit bounds assertions.

## Changes
- `tests/test_mesh_budget.luau`:
  - Added `G232` check verifying `Forklift` and `UtilityTrailer` geometry entries (`Body` + `Trim`) in `CarMeshes.GEOMETRY`.
- No edits required to `tools/art/car_kit.py`, `tools/art/work_kit.py`, `tools/art/wreck_kit.py`, or `docs/CONTENT/MESH_MANIFEST.md` (all generators and checked-in assets passed cleanly with `0` errors).

## Verification
- Blender `5.3.1` (`NOPREVIEW=1`) headless CLI smoke runs -> exit `0` across all scripts (`Sedan` `6,012` tris, `Pickup` `6,364` tris, `NARROW=1 Hatchback` `5,932` tris, `Forklift` `608` tris, `UtilityTrailer` `524` tris, `NARROW=1 LITE=1` `Hatchback` + `Sedan` base/`D1`/`D2`/`D3` `24` wreck OBJs).
- Fresh smoke geometry & bounds (`mesh_bounds.py --audit-geometry` & `--check`): `20` car OBJs, `5` work OBJs, `24` wreck OBJs -> `0` dup verts, `0` degen faces, `0` zero normals, finite non-empty bounds (`OK (0 errors)`).
- Repo `python tools/art/mesh_bounds.py --audit-wrecks --audit-geometry` -> exit `0` (`36` wreck kits / `144` OBJs, `Max |LOD - Kit min_y| = 0.00000`, `601` base OBJs across 9 folders with `0` dup verts, `0` degen faces, `0` zero normals).
- `python tools/art/lod_budget.py --report-only` -> exit `0` (`63/63` LODs grounded, `0` tri overflows, `0` geometry issues).
- `stylua --check src tests`: exit `0`; `selene src`: `0 errors`; `python -u tools/run_tests.py --require-types`: `compile: 382 ok, 0 failed`, all tests `PASS`.
