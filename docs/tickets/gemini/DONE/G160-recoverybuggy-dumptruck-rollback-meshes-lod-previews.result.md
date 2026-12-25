# G160 Result — `RecoveryBuggy` / `DumpTruck` / `RollbackWrecker` Mesh, Bounds & Preview Regeneration

- **Meshes regenerated** via Blender 5.3 (`GAMEWIDE=1`, `LITE=1`, `NOPREVIEW=1` `tools/art/car_kit.py`):
  - [DumpTruck_Body.obj](file:///C:/Users/Parker/Documents/MotorTycoon/assets/meshes/cars_game_lite/DumpTruck_Body.obj) now includes the solid dump-bed floor slab closing the seam above tapered rear fenders (`2,928` kit triangles, under `3,500` budget).
  - [RecoveryBuggy_Glass.obj](file:///C:/Users/Parker/Documents/MotorTycoon/assets/meshes/cars_game_lite/RecoveryBuggy_Glass.obj) now exports only the front windshield strip without floating side/rear window glass (`3,184` kit triangles, under `3,500` budget).
  - `RollbackWrecker` regenerated cleanly (`3,188` kit triangles, under `3,500` budget; OBJs unchanged).
  - Note: these three vehicles live only under `assets/meshes/cars_game_lite/` (not in `cars/`, `cars_narrow/`, or decimated `lod/` targets).
- **Config & Manifest synced**:
  - Updated `RecoveryBuggyGameLite.Glass` bounds in [CarMeshes.luau](file:///C:/Users/Parker/Documents/MotorTycoon/src/shared/Config/CarMeshes.luau#L344) (`size = { 5.36, 0.04, 0.67 }`, `center = { 0.00, 2.03, -3.39 }`).
  - Regenerated [MESH_MANIFEST.md](file:///C:/Users/Parker/Documents/MotorTycoon/docs/CONTENT/MESH_MANIFEST.md) via `python tools/art/manifest.py` (`10 groups, 663154 faces`).
- **Studio Previews regenerated & visually inspected**:
  - Re-rendered [RecoveryBuggy.png](file:///C:/Users/Parker/Documents/MotorTycoon/assets/previews/RecoveryBuggy.png), [DumpTruck.png](file:///C:/Users/Parker/Documents/MotorTycoon/assets/previews/DumpTruck.png), and [RollbackWrecker.png](file:///C:/Users/Parker/Documents/MotorTycoon/assets/previews/RollbackWrecker.png) + [manifest.json](file:///C:/Users/Parker/Documents/MotorTycoon/assets/previews/manifest.json) with Blender 5.3 (`tools/art/render_previews.py --prefer-game-lite --only RecoveryBuggy,DumpTruck,RollbackWrecker --force`) using the raised `z_elev = 0.38` framing.
- **Verification**:
  - `python tools/art/mesh_bounds.py --audit-geometry --audit-clearance --compare-lite`: `0 errors`, `0` unexpected lite drifts, `0` duplicate verts/degenerate faces.
  - `python tools/art/lod_budget.py --report-only`: `63` LODs checked, `Max |dMinY| = 0.00000`, `0` tri overflows/geometry issues.
  - `stylua --check src tests`, `selene src`, `python -u tools/run_tests.py --require-types`: exit 0 (`382 ok, 0 failed`, `0 require cycles`, `0 new types`, `163/163 PASS`).
