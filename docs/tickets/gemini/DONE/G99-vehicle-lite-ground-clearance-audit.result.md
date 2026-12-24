# G99 — Vehicle & Lite Ground Clearance Audit Result

## Summary
Audited all 59 vehicle kits (362 OBJ files) across `assets/meshes/cars`, `assets/meshes/cars_lite`, `assets/meshes/cars_game_lite`, `assets/meshes/cars_narrow`, and `assets/meshes/cars_narrow_lite`, added automated ground clearance, wheel-arch clearance, `Config/CarMeshes.luau` bounds parity, and lite-vs-full comparison checks to `tools/art/mesh_bounds.py`, added a `--sheet` / `--prefer-game-lite` clearance contact-sheet mode to `tools/art/render_previews.py`, and visually verified both existing studio previews and a newly rendered Blender 5.3.1 headless 8-vehicle clearance sheet.

All vehicle kits and lite counterparts pass with **0 errors**: every `Body` and kit `min_y` sits at `-1.250` studs (exact `1.250`-stud ground clearance above the `y = -2.500` tyre bottom for `WHEEL_Y = -1.0`, `WHEEL_R = 1.5`), zero `Body` vertices intrude into the tyre X-span wheel wells (`ArchMinR >= 1.789` studs vs `1.500` tyre radius), and all 42 `CarMeshes.GEOMETRY` kits in `src/shared/Config/CarMeshes.luau` match the source OBJs within rounding tolerance (`<= 0.02` studs).

## Files Modified / Created
- `tools/art/mesh_bounds.py`
  - Added `_read_obj_vertices`, `inspect_folder`, `load_car_meshes_geometry`, `measure_body_arch_clearance`, `audit_clearance`, and `compare_lite` while keeping `measure_folder` and `format_geometry` backwards compatible (`update_car_meshes.py --dry-run` verified).
  - Added CLI flags `--audit-clearance` and `--compare-lite` (plus existing `--check`) with non-zero exit code on any non-finite/empty/extreme vertex (`> 100.0`), `min_y` drift (`> 0.02`), `Body` wheel-arch intrusion (`r < 1.50`), `CarMeshes.luau` mismatch (`> 0.02`), or lite `Body` vertical/bounds drift.
- `tools/art/render_previews.py`
  - Added `--sheet <path>` and `--prefer-game-lite` (`discover_models`, `_spawn_target`, `render_clearance_sheet`) to render a `1920x1080` low-3/4 Blender 5.3.1 Cycles contact sheet with studio ground fixed at `z = -2.505` (true tyre-bottom plane `-2.500`).
- `docs/tickets/gemini/DONE/G99-vehicle-lite-ground-clearance-audit.result.md` (this report)

## Measured Clearance & Bounds Parity

### 1. Per-Folder Inventory & Clearance Metrics
Baseline from `tools/art/car_kit.py`: `BELLY = -1.25`, `WHEEL_Y = -1.0`, `WHEEL_R = 1.5` (tyre bottom `= -2.50`, expected belly clearance `= 1.250` studs), `AXLE_ZS = (-4.0, 4.0)`.

| Folder | Kits | OBJs | `Body min_y` | `Kit min_y` | Ground Clearance | `Body ArchMinR` Range | `Body` Intruding Verts (`r < 1.50`) | `CarMeshes.luau` Parity |
| --- | ---: | ---: | ---: | ---: | ---: | --- | ---: | --- |
| `assets/meshes/cars` | 11 | 63 | `-1.250` | `-1.250` | `1.250` | `1.789` – `1.994` | `0` | 11/11 `OK` |
| `assets/meshes/cars_lite` | 2 | 14 | `-1.250` | `-1.250` | `1.250` | `1.789` | `0` | 2/2 `OK` |
| `assets/meshes/cars_game_lite` | 8 | 48 | `-1.250` | `-1.250` | `1.250` | `1.789` – `1.791` | `0` | 8/8 `OK` |
| `assets/meshes/cars_narrow` | 19 | 128 | `-1.250` | `-1.250` | `1.250` | `1.789` – `1.791` | `0` | `N/A` (not in `CarMeshes.GEOMETRY`) |
| `assets/meshes/cars_narrow_lite` | 19 | 109 | `-1.250` | `-1.250` | `1.250` | `1.789` – `1.791` | `0` | 19/19 `OK` |
| **Total** | **59** | **362** | **`-1.250`** | **`-1.250`** | **`1.250`** | **`1.789` – `1.994`** | **`0`** | **40/40 car kits `OK`** |

*(Plus `work/` contributes 2 kits in `CarMeshes.GEOMETRY`, bringing `CarMeshes.GEOMETRY` to 42/42 kits with 0 mismatches.)*

### 2. Lite-vs-Full Parity (`--compare-lite`)
- **`cars` vs `cars_lite`** (2 shared kits: `Flatbed`, `TowTruck`):
  - `Body` max `|dMinY| = 0.0000`, max `|dSizeY| = 0.0000`, max `|dCenterY| = 0.0000`.
  - Shared parts (`Beacon`, `Body`, `Boom`, `Glass`, `LampF`, `LampR`, `Trim`) match identically; `Interior` is intentionally omitted in `cars_lite`.
- **`cars_narrow` vs `cars_narrow_lite`** (19 shared kits):
  - `Body` max `|dMinY| = 0.0000`, max `|dSizeY| = 0.0000`, max `|dCenterY| = 0.0000`.
  - `Interior` is intentionally omitted in all 19 lite kits.
  - Expected top-end / lamp simplification deltas (with zero floor drift):
    - `CrewCab_Trim`, `Pickup_Trim`: `dMinY = +0.000`, `dSizeY = 0.667`, `dCenterY = 0.333` (cab roof marker detail omitted in lite; bottom sill remains at `-1.250`).
    - 12 kits (`BoxTruck`, `Coupe`, `Crawler`, `DuneBuggy`, `Hatchback`, `HotRod`, `Muscle`, `Roadster`, `Sedan`, `Supercar`, `Van`, `Wagon`) `_LampF`: `dMinY = -0.060` (or `-0.060` on `Crawler`), `dSize = (0.300, 0.110, 0.000)` (`0.060` Y on `Crawler`) from lite headlamp geometry simplification.
- **`cars_narrow_lite` vs `cars_game_lite`** (4 shared kits: `CrewCab`, `DuneBuggy`, `Pickup`, `Trail`):
  - `Body` max `|dMinY| = 0.0000`, max `|dSizeY| = 0.0004`, max `|dCenterY| = 0.0002` (track widens cleanly to `3.90` studs with identical axle/belly height and length).

## Verification Commands & Exit Codes
All commands below were executed after the final edits to `tools/art/mesh_bounds.py` and `tools/art/render_previews.py`:

| Command | Result | Exit Code |
| --- | --- | ---: |
| `python tools/art/mesh_bounds.py assets/meshes/cars --check` | `11 kits, 63 OBJs verified (non-empty, finite bounds)` | `0` |
| `python tools/art/mesh_bounds.py assets/meshes/cars_lite --check` | `2 kits, 14 OBJs verified (non-empty, finite bounds)` | `0` |
| `python tools/art/mesh_bounds.py assets/meshes/cars_game_lite --check` | `8 kits, 48 OBJs verified (non-empty, finite bounds)` | `0` |
| `python tools/art/mesh_bounds.py assets/meshes/cars_narrow --check` | `19 kits, 128 OBJs verified (non-empty, finite bounds)` | `0` |
| `python tools/art/mesh_bounds.py assets/meshes/cars_narrow_lite --check` | `19 kits, 109 OBJs verified (non-empty, finite bounds)` | `0` |
| `python tools/art/mesh_bounds.py --audit-clearance` | `Audit result: OK (0 errors)` across all 5 folders & `CarMeshes.luau` | `0` |
| `python tools/art/mesh_bounds.py --compare-lite` | `Lite comparison result: OK (0 unexpected drifts)` | `0` |
| `python tools/art/update_car_meshes.py --dry-run` | `DRY RUN: 323 geometry lines, 76 seat entries, changed=True` (backwards-compat verified; `CarMeshes.luau` left untouched) | `0` |
| `"C:\Program Files\Blender Foundation\Blender 5.3\blender.exe" --background --python tools/art/render_previews.py -- --sheet "C:\Users\Parker\.gemini\antigravity\brain\2d9feda8-a171-4d65-a09c-bbd29bb33415\scratch\vehicle_clearance_preview.png" --samples 16` | Rendered `1920x1080` 8-vehicle sheet in Blender 5.3.1 | `0` |

## Visual Inspection Notes
- **Rendered Blender 5.3.1 Clearance Sheet**: `C:\Users\Parker\.gemini\antigravity\brain\2d9feda8-a171-4d65-a09c-bbd29bb33415\scratch\vehicle_clearance_preview.png`
  - Showcases `RecoveryBuggy`, `HeavyWrecker`, `RollbackWrecker`, `DumpTruck`, `DuneBuggy`, `Pickup` (all from `cars_game_lite`), plus `TowTruck` and `Flatbed` (from `cars_lite`), with tyres placed at `y = -1.0, r = 1.5` and ground plane fixed at `z = -2.505`.
  - Every vehicle's four tyres sit flush on the studio floor with crisp contact shadows and zero floating or sinking.
  - Every wheel arch wraps cleanly around the `1.5`-stud radius tyres with clean radial clearance and uniform `1.25`-stud sill/belly ground clearance across both stretched `cars_game_lite` chassis and standard `cars_lite` chassis.
- **Existing Studio Previews Inspected** (`assets/previews/*.png`):
  - `RecoveryBuggy.png`, `HeavyWrecker.png`, `RollbackWrecker.png`, `DumpTruck.png`, `DuneBuggy.png`, `Pickup.png`, `TowTruck.png`, `Flatbed.png`, `Trail.png`, `CrewCab.png`, `Crawler.png`: all show clean wheel-arch framing, centered tyre placement in arches, and consistent ground contact shadows; no preview regeneration was needed.
