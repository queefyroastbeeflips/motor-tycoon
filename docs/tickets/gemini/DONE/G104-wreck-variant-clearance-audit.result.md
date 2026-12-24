# G104 Result — Wreck & Damaged-Variant Grounding, Bounds & Sheet Audit

**Commit:** `<pending>` (verified with `mesh_bounds.py --audit-wrecks`, `lod_budget.py --report-only`, `manifest.py --dry-run`, and Blender 5.3.1 contact sheet render)

## Changes & Audit Findings
- `tools/art/mesh_bounds.py`:
  - Added `--audit-wrecks` auditing all `36` wreck kits (`144` OBJs across `base`, `D1`, `D2`, `D3`, and `Lite`) under `assets/meshes/wrecks/` alongside their `9` `_LOD.obj` meshes under `assets/meshes/lod/`:
    - `D1` (`9` kits): `Body min_y = [-1.408, -1.353]`, `Trim = [-1.260, -1.255]`, `Lite = [-1.406, -1.342]`
    - `base` (`9` kits): `Body min_y = [-1.587, -1.370]`, `Trim = [-1.319, -1.297]`, `Lite = [-1.563, -1.349]`
    - `D2` (`9` kits): `Body min_y = [-1.595, -1.363]`, `Trim = [-1.325, -1.288]`, `Lite = [-1.593, -1.363]`
    - `D3` (`9` kits): `Body min_y = [-1.844, -1.427]`, `Trim = [-1.436, -1.347]`, `Lite = [-1.790, -1.380]`
    - `Max |Lite - Body min_y| = 0.0739`; `Max |LOD - Kit min_y| = 0.00000` (`0` errors).
- `tools/art/wreck_kit.py`:
  - Added `--sheet` CLI / `render_sheet(...)` helper to render a 6-column (`D1`, `base`, `D2`, `D3`, `Lite`, `LOD`) x 3-row (`Coupe`, `Pickup`, `Cruiser`) Blender contact sheet at `1920x1080` directly from exported OBJs.
- No wreck OBJs required geometry edits (`0` errors across all 36 wreck kits and 9 LODs), so `docs/CONTENT/MESH_MANIFEST.md` remained unchanged (`10 groups, 610865 faces`).

## Files Changed
- `tools/art/mesh_bounds.py`
- `tools/art/wreck_kit.py`
- `docs/tickets/gemini/DONE/G104-wreck-variant-clearance-audit.result.md`

## Checks & Visual Inspection
- `python tools/art/mesh_bounds.py --audit-wrecks`: exit `0` (`36 kits, 144 OBJs`, `9` LODs verified, `Max |LOD - Kit min_y|: 0.00000`, `0 errors`)
- `python tools/art/lod_budget.py --report-only`: exit `0` (`29 LOD(s)`, `Max |dMinY|: 0.00000`)
- `python tools/art/manifest.py --dry-run`: exit `0` (`10 groups, 610865 faces`)
- Visual inspection of `wreck_clearance_sheet.png` (via `read_file`): all 18 wreck columns (`D1`, `base`, `D2`, `D3`, `Lite`, `LOD` across `Coupe`, `Pickup`, `Cruiser`) sit cleanly grounded on the dirt plane with crisp crumple damage progression and consistent LOD silhouettes.
