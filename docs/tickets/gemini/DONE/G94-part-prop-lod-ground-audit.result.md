# Result: G94 — Part & Prop LOD Ground Audit

- **Status:** DONE (`tools/art/lod_budget.py` updated, `Part_Rim_LOD.obj` & `Part_PassRigTire_LOD.obj` generated in Blender 5.3.1 headless, `--report-only` ground/origin audit passed with 0 errors across all 29 LODs, and `docs/CONTENT/MESH_MANIFEST.md` refreshed)
- **Changes:**
  - [tools/art/lod_budget.py](../../../tools/art/lod_budget.py):
    - Added `PART_HEAVY_MIN_TRIS = 1100` and `MAX_LOD_MINY_DRIFT = 0.02`.
    - Extended `select_lod_targets()` to include `parts` kits with `tris >= PART_HEAVY_MIN_TRIS`, normalizing `part_<Name>` to `Part_<Name>` (`Part_Rim` from `part_Rim` at `1,474` tris, `Part_PassRigTire` from `part_PassRigTire` at `1,188` tris) while keeping existing `props` (`16`), `wrecks` (`9`), and `work` (`2`) target selection intact (`29` total targets).
    - Added `inspect_existing_lods()` and `audit_lod_offsets()` so both `--report-only` and Blender generation mode verify `lod/*_LOD.obj` against source kit `min_y` (failing on any `abs(dMinY) > 0.02`, missing LOD, or orphan LOD).
    - Updated `render_contact_sheet()` to frame small `--only` batches (`<= 6` LODs) in a closer 3/4 view while preserving the 6-column full-sheet framing for larger batches.
  - [assets/meshes/lod/Part_Rim_LOD.obj](../../../assets/meshes/lod/Part_Rim_LOD.obj): `1,474 -> 514` tris (`65.1%` saved), `320` verts, size `0.9 x 1.8 x 1.8` studs, center `(-0.15, 0.00, 0.00)`, `dMinY = +0.00000`.
  - [assets/meshes/lod/Part_PassRigTire_LOD.obj](../../../assets/meshes/lod/Part_PassRigTire_LOD.obj): `1,188 -> 415` tris (`65.1%` saved), `409` verts, size `1.26 x 3.50 x 3.50` studs (displayed `1.3 x 3.5 x 3.5`), center `(0.00, 0.00, 0.00)`, `dMinY = +0.00000`.
  - [docs/CONTENT/MESH_MANIFEST.md](../../../docs/CONTENT/MESH_MANIFEST.md): Refreshed via `python tools/art/manifest.py` (`10` groups, `610,865` total faces; `lod` group updated from `27` to `29` files).

- **Ground / Origin Offset Audit (`python tools/art/lod_budget.py --report-only`):**
  - Source meshes (excluding `lod/`): `601` OBJs (`556,683` faces / `557,217` tris / `292,958` verts across `9` groups; `parts` = `9` files / `5,426` tris, `props` = `39` kits / `81` files / `40,750` tris, `work` = `2` kits / `5` files / `1,228` tris, `wrecks` = `36` kits / `144` files / `256,869` tris).
  - LOD totals: `29` single-mesh `*_LOD.obj` files (`16` `props`, `9` `wrecks`, `2` `work`, `2` `parts`), collapsing `72 -> 29` parts and `93,935 -> 32,860` tris (`65.0%` reduction).
  - `dMinY` findings: All `29 / 29` LODs matched source `min_y` with `0` errors (`Max |dMinY| = 0.00000`, `Max |dCenterX| = 0.00000`, `Max |dCenterZ| = 0.00000`; `0` missing, `0` orphans, `0` drifted above `0.02`).
    - `Part_Rim`: `orig_minY = -0.90000`, `lod_minY = -0.90000`, `dMinY = +0.00000`
    - `Part_PassRigTire`: `orig_minY = -1.74801`, `lod_minY = -1.74801`, `dMinY = +0.00000`
    - All `27` pre-existing `props` (`16`), `wrecks` (`9`), and `work` (`2`) LODs also showed `|dMinY| = 0.00000`.

- **Visual Preview Inspection (`part_lods_preview.png`):**
  - Rendered via `"C:\Program Files\Blender Foundation\Blender 5.3\blender.exe" --background --python tools/art/lod_budget.py -- --only Part_Rim,Part_PassRigTire --sheet C:\Users\Parker\.gemini\antigravity\brain\2d9feda8-a171-4d65-a09c-bbd29bb33415\scratch\part_lods_preview.png` and inspected via `read_file`.
  - `Part_Rim_LOD` (left): Clean barrel and outer lip silhouette, 5-spoke face and hub/lug details remain intact without holes or degenerate spikes, seated cleanly on the ground plane.
  - `Part_PassRigTire_LOD` (right): Clean desert/all-terrain tire silhouette with alternating sidewall/crown tread blocks and inset beadlock ring/hub center clearly readable, seated cleanly on the ground plane.

- **Checks:**
  - `"C:\Program Files\Blender Foundation\Blender 5.3\blender.exe" --background --python tools/art/lod_budget.py -- --only Part_Rim,Part_PassRigTire --sheet C:\Users\Parker\.gemini\antigravity\brain\2d9feda8-a171-4d65-a09c-bbd29bb33415\scratch\part_lods_preview.png` — exit `0`
  - `python tools/art/lod_budget.py --report-only` — exit `0` (`29/29` LODs OK, `0` errors)
  - `python tools/art/lod_budget.py --report-only --only Part_Rim,Part_PassRigTire` — exit `0` (`2/2` LODs OK, `0` errors)
  - `python tools/art/mesh_bounds.py assets/meshes/lod` — exit `0`
  - `python tools/art/manifest.py` — exit `0` (`10 groups, 610865 faces`)
