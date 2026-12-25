# G138 — `car_kit.py` & `wreck_kit.py` Duplicate-Vert & Degenerate-Face `bmesh` Cleanup Pass

**Status:** Complete  
**Date:** 2026-12-25  
**Scope:** `tools/art/car_kit.py`, `tools/art/wreck_kit.py`, `tools/art/mesh_bounds.py`, affected `.obj` meshes in `assets/meshes/{cars,cars_game_lite,cars_narrow,cars_narrow_lite,parts}/`

## Summary
- **`tools/art/car_kit.py`**:
  - Added deterministic `_face_is_degenerate(...)`, `clean_bmesh(...)`, and `clean_mesh(...)` helpers (`bmesh.ops.remove_doubles` at `1e-4`, `bmesh.ops.dissolve_degenerate` at `1e-4`, removal of `< 1e-8` zero-area faces including faces collapsing to zero area at OBJ `%.6f` export precision, `bmesh.ops.triangulate` + post-triangulation degenerate removal, loose edge/vertex cleanup, optional `bmesh.ops.recalc_face_normals`, and optional 38-degree `shade_smooth_by_angle`).
  - Wired cleanup into `finish(...)`, after `bpy.ops.object.join()` for bed/wrecker/fin/wing `Body` attachments, and into `split_roof(...)` (`recalc_normals=False` for open sheets `Glass`, `Stripe`, and `Roof`).
- **`tools/art/wreck_kit.py`**:
  - Wired `ck.clean_mesh(...)` after `deform(...)` on `Body`, `Trim`, and `Interior`, and after `DECIMATE` on each `*_Lite` shell in `build(...)`.
- **`tools/art/mesh_bounds.py`**:
  - Added `audit_obj_geometry(...)`, `audit_geometry(...)`, and `--audit-geometry` CLI mode (with configurable `--dup-tol` defaulting to `1e-4` and `--area-eps` defaulting to `1e-8`) checking duplicate vertices, degenerate zero-area faces, and zero-length `vn` normals across `cars`, `cars_lite`, `cars_game_lite`, `cars_narrow`, `cars_narrow_lite`, `parts`, and `wrecks` without altering `--audit-clearance`.
- **Regeneration & Cleanup in Blender 5.3.1**:
  - Regenerated `assets/meshes/cars_game_lite/` (all 8 kits via `GAMEWIDE=1 LITE=1 NOPREVIEW=1 car_kit.py`) and affected `assets/meshes/parts/` (`part_PassRigTire.obj`, `part_Tyre.obj` via `part_kit.py --only PassRigTire,Tyre`).
  - Applied `ck.clean_mesh(...)` in Blender 5.3.1 to the `75` affected legacy OBJs in `assets/meshes/cars/` (`20`), `assets/meshes/cars_narrow/` (`31`), and `assets/meshes/cars_narrow_lite/` (`24`), preserving `CarMeshes.luau` bounds and `--compare-lite` parity.
  - Verified `assets/meshes/wrecks/` (`144` OBJs already at `0` duplicate verts / `0` degenerate faces, matching `assets/meshes/lod/Wreck_*_LOD.obj`) and verified a full 9-car (`144` OBJs) `wreck_kit.py` run in scratch (`0` duplicate verts, `0` degenerate faces, `0` zero normals).

## Before / After Geometry Counts (`mesh_bounds.py --audit-geometry`)
| Folder | OBJs | Verts (Before -> After) | DupVerts (Before -> After) | Faces (Before -> After) | DegenFaces (Before -> After) | ZeroNormals (Before -> After) | Affected Files (Before -> After) |
|---|---|---|---|---|---|---|---|
| `cars` | 63 | 21,597 -> 20,879 | 718 -> 0 | 41,502 -> 40,227 | 1,216 -> 0 | 5 -> 0 | 20 -> 0 |
| `cars_lite` | 14 | 3,254 -> 3,254 | 0 -> 0 | 6,136 -> 6,136 | 0 -> 0 | 0 -> 0 | 0 -> 0 |
| `cars_game_lite` | 48 | 12,146 -> 12,164 | 126 -> 0 | 22,634 -> 22,722 | 2 -> 0 | 0 -> 0 | 9 -> 0 |
| `cars_narrow` | 128 | 71,674 -> 62,842 | 8,832 -> 0 | 135,764 -> 119,956 | 12,330 -> 0 | 0 -> 0 | 31 -> 0 |
| `cars_narrow_lite` | 109 | 26,170 -> 25,346 | 824 -> 0 | 46,908 -> 46,756 | 6 -> 0 | 0 -> 0 | 24 -> 0 |
| `parts` | 9 | 3,184 -> 3,096 | 88 -> 0 | 5,426 -> 5,426 | 0 -> 0 | 0 -> 0 | 2 -> 0 |
| `wrecks` | 144 | 143,577 -> 143,577 | 0 -> 0 | 278,191 -> 278,191 | 0 -> 0 | 0 -> 0 | 0 -> 0 |
| **Total** | **515** | **281,602 -> 271,158** | **10,588 -> 0** | **536,561 -> 519,414** | **13,554 -> 0** | **5 -> 0** | **86 -> 0** |

## Modified Files
- `tools/art/car_kit.py`
- `tools/art/wreck_kit.py`
- `tools/art/mesh_bounds.py`
- `assets/meshes/cars/` (`20` affected `.obj` files)
- `assets/meshes/cars_game_lite/` (`23` `.obj` files from 8-kit regeneration)
- `assets/meshes/cars_narrow/` (`31` affected `.obj` files)
- `assets/meshes/cars_narrow_lite/` (`24` affected `.obj` files)
- `assets/meshes/parts/` (`2` affected `.obj` files: `part_PassRigTire.obj`, `part_Tyre.obj`)
- `docs/tickets/gemini/DONE/G138-bmesh-duplicate-degenerate-cleanup.result.md`

## Verification Commands
- `python -m py_compile tools/art/*.py`: PASS.
- `python tools/art/mesh_bounds.py --audit-geometry`: PASS (`0` errors across `515` OBJs in `7` folders; `0` dup verts, `0` degenerate faces, `0` zero normals).
- `python tools/art/mesh_bounds.py --audit-clearance`: PASS (`0` errors; all `cars`, `cars_lite`, `cars_game_lite`, `cars_narrow_lite` kits `Luau = OK` and `BodyIntr = 0`).
- `python tools/art/mesh_bounds.py --audit-wrecks`: PASS (`36` kits / `144` OBJs, `9` LODs verified, `0` errors).
- `python tools/art/mesh_bounds.py --compare-lite`: PASS (`0` unexpected drifts).
- `python tools/art/update_car_meshes.py --dry-run`: exit `0` (`DRY RUN: 323 geometry lines, 76 seat entries, changed=True` — note only the pre-existing `Forklift` SEAT comment spacing and `0.01`-stud `UTVLite.Body` / `PickupGameLite.Glass` rounding inside `LUAU_TOL = 0.02`).
- `python tools/art/lod_budget.py --report-only`: PASS (`63 LOD(s)`, `Max |dMinY|: 0.00000`, `Status: OK (0 errors)`).
- `python tools/art/manifest.py --root assets/meshes --dry-run`: `10 groups, 663294 faces (dry-run)`.
