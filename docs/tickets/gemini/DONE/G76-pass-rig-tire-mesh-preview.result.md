# G76 Result — Blender `Part_PassRigTire` Season 1 Desert Tire Mesh & Preview

- **Status:** DONE
- **Changed files:**
  - `tools/art/part_kit.py`: added `pass_rig_tire()` (`1,188` tris, `832` verts, `[1.25 x 3.50 x 3.50]` studs centered at `(0,0,0)`, chunky staggered desert tread blocks, 6-lug beadlock ring + bolts, 6 spokes, stepped hub, valve stem) and CLI filter support in `main(out, only=None)`.
  - `tools/art/render_previews.py`: added `"PassRigTire"` material color and `-X` hero camera angle framing for `"Part_PassRigTire"`.
  - `assets/meshes/parts/part_PassRigTire.obj`: exported cleanly via Blender 5.3.1 headless without touching any other `part_*.obj`.
  - `assets/previews/Part_PassRigTire.png` & `assets/previews/manifest.json`: rendered `800x500` 3/4 preview.
  - `docs/CONTENT/MESH_MANIFEST.md`: updated via `manifest.py` (`10 groups, 608904 faces`).
- **Verification & Visual Inspection:**
  - `"C:\Program Files\Blender Foundation\Blender 5.3\blender.exe" --background --python tools/art/part_kit.py -- assets/meshes/parts PassRigTire` -> exit `0` (`1188` tris).
  - `python tools/art/lod_budget.py --report-only` -> exit `0` (`parts`: `9` files, `Over 0` above `1500` tri cap).
  - Visually inspected `assets/previews/Part_PassRigTire.png` via `read_file`: clean 3/4 `-X` hero angle, crisp desert tread lugs, beadlock bolts, 6 spokes, hub, and valve stem.
- **Studio Check Needed:**
  - Review `assets/previews/Part_PassRigTire.png` before Creator Hub import when wiring Season 1 Dustbowl Pass Rig tire (`C101`).
