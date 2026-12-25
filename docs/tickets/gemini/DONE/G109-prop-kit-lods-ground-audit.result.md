# G109 — Blender Prop Kit Bounds, Grounding & >= 800-Tri LOD Audit Result

- **Backlog ID:** `G109`
- **Status:** DONE (`2026-12-25T01:28Z`)

## What Changed

1. **`tools/art/prop_kit.py` & Grounded `Prop_Container` Meshes/Preview**
   - Fixed `container()` bottom steel rails (`y0 = 0.3` -> `0.0`), grounding `prop_Container_*.obj` flush on `y = 0` (`minY: +0.300 -> 0.000`, `size: 5.16 x 5.20 x 18.30`).
   - Re-exported `assets/meshes/props/prop_Container_{Doors,Hardware,Ribs,Shell}.obj` (`4,212` tris total) and re-rendered `assets/previews/Prop_Container.png` in Blender 5.3.1, confirming the bottom skids meet the ground cleanly without floating gaps.

2. **`tools/art/lod_budget.py` & New `>= 800`-Tri Prop LODs**
   - Lowered `PROP_HEAVY_MIN_TRIS` from `1100` to `800`.
   - Generated `7` new single-part LOD OBJs in `assets/meshes/lod/` and regenerated `Container_LOD.obj` via Blender 5.3.1 `DECIMATE` (`0.35` ratio):
     - `Container_LOD.obj` (`4212 -> 1474` tris, `4 -> 1` part, `dMinY = 0.00`)
     - `CrushedCube_LOD.obj` (`972 -> 340` tris, `2 -> 1` part)
     - `Pallet_LOD.obj` (`972 -> 340` tris, `1 -> 1` part)
     - `Barrel_LOD.obj` (`932 -> 326` tris, `2 -> 1` part)
     - `TyreWall_LOD.obj` (`864 -> 302` tris, `1 -> 1` part)
     - `TyrePile_LOD.obj` (`840 -> 294` tris, `1 -> 1` part)
     - `TyreStack_LOD.obj` (`840 -> 294` tris, `1 -> 1` part)
     - `FenceSection_LOD.obj` (`816 -> 284` tris, `2 -> 1` part)
   - Visually inspected the rendered Blender contact sheet (`g109_prop_lods.png`) across all 8 props: silhouettes, barrel hoops, fence pickets, tyres, and container skids remain intact and grounded.

3. **`docs/CONTENT/MESH_MANIFEST.md`**
   - Regenerated via `python tools/art/manifest.py` (`10` groups, `613,045` total faces across base meshes + `36` LODs).

## Checks Run

- Blender 5.3.1 `tools/art/prop_kit.py` (`Container`) -> exit `0` (`4,212` tris, `minY = 0.000`, all `39/39` prop kits `|minY| <= 0.02`)
- Blender 5.3.1 `tools/art/lod_budget.py --only Container,CrushedCube,Pallet,Barrel,TyreWall,TyrePile,TyreStack,FenceSection --sheet ...` -> exit `0`
- `python tools/art/lod_budget.py --report-only` -> exit `0` (`36 LOD(s)`, `Max |dMinY|: 0.00000`, `Max |dCenterX|: 0.00000`, `Max |dCenterZ|: 0.00000`, `0` missing, `0` orphans)
- Blender 5.3.1 `tools/art/render_previews.py -- --only Prop_Container` -> exit `0`
- `python tools/art/manifest.py` -> exit `0` (`10 groups, 613045 faces`)
- `stylua --check src` -> exit `0`
- `python tools/run_tests.py --require-types` -> exit `0` (`compile: 382 ok, 0 failed`, `require cycles: 0`, `types: 0 new`, `163/163 PASS`)

## Studio QA Needed

- Inspect `assets/previews/Prop_Container.png` and verify `Container` / `Container_LOD.obj` (`minY = 0.000`) plus `CrushedCube`, `Pallet`, `Barrel`, `TyreWall`, `TyrePile`, `TyreStack`, and `FenceSection` `_LOD.obj` files sit flush on ground when placed in Studio.
