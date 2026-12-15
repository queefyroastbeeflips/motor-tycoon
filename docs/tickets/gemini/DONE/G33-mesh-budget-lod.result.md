# Result: G33 — Mesh Budget & Blender LOD Pass

- **Status:** DONE (`lod_budget.py` Blender 5.3.1 headless DECIMATE export, `mesh_bounds.py` bounds check, `manifest.py`, and `test_mesh_budget.luau` passed)
- **Changes:**
  - Created [tools/art/lod_budget.py](../../../tools/art/lod_budget.py) and extended [tools/art/mesh_bounds.py](../../../tools/art/mesh_bounds.py) to measure per-kit budgets against `Config/MapBudget.luau` and generate 22 single-mesh `*_LOD.obj` assets into `assets/meshes/lod/` (`13` heaviest props + `9` base wrecks).
  - Regenerated [docs/CONTENT/MESH_MANIFEST.md](../../../docs/CONTENT/MESH_MANIFEST.md) via `tools/art/manifest.py` (`10 groups, 590,354 faces`) with pre-LOD budget counts and generated LOD notes.
  - Created [tests/test_mesh_budget.luau](../../../tests/test_mesh_budget.luau).
- **Checks:** `python -u tools/art/lod_budget.py --report-only`, `python -u tools/art/mesh_bounds.py assets/meshes/lod`, `python -u tools/art/manifest.py`, `python -u tools/run_tests.py --require-types` (`PASS test_mesh_budget.luau`).
