# Result: G16 - Model preview renders for the progress report

- Status: DONE
- Completed UTC: 2026-12-15 07:34 UTC

## Changes
- `tools/art/render_previews.py`:
  - Added an incremental, re-runnable Blender 5.3.1 Cycles headless preview renderer producing `800x500` 3/4-view studio stills with soft 3-point AREA lighting and plain light-grey studio backdrop across every unique model under `assets/meshes/` (`21` cars + `2` work vehicles + `6` part kits + `9` wrecks + `27` props = `65` previews).
  - Computes source OBJ SHA-256 hashes into `assets/previews/manifest.json` and skips unchanged models on subsequent runs unless `--force` is passed.
  - Auto-frames each model's world bounding box corners, rests the ground plane beneath `min Z`, adds semantic wheel geometry on cars, and flips the 3/4 view onto `-X` for `Part_Wheel` and `Part_Door` so wheel spokes/lug nuts and door handles face the camera cleanly.
- `assets/previews/*.png` & `assets/previews/manifest.json`:
  - Generated and committed all 65 `800x500` preview PNGs consumed automatically by `tools/report/make_report.py`.

## Verification
- `python -m py_compile tools/art/render_previews.py` -> exit 0
- `"C:\Program Files\Blender Foundation\Blender 5.3\blender.exe" --background --python tools/art/render_previews.py -- --samples 12` -> exit 0 (`Rendered 65 previews (0 skipped)`)
- Re-run `"C:\Program Files\Blender Foundation\Blender 5.3\blender.exe" --background --python tools/art/render_previews.py -- --samples 12` -> exit 0 (`All 65 previews up to date`, skipped all `65/65` unchanged models)
- `python tools/report/make_report.py --summary ... --out .../report.html` -> exit 0 (`259 KB` HTML embedded previews cleanly)
- Visually inspected `Coupe`, `Crawler`, `TowTruck`, `Forklift`, `UtilityTrailer`, `Part_Wheel`, `Part_Door`, `Wreck_Sedan`, `Prop_Crane`, `Prop_Container`, and `Prop_WaterTank` PNGs via `read_file` (crisp 3/4 framing, clean studio backdrop, zero clipped silhouettes).
