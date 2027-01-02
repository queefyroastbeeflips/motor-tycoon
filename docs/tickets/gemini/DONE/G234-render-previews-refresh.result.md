# G234 Result — Incremental Refresh of 34 Stale Previews & Strict Manifest Audit

## Summary
Refreshed the `34` stale preview PNGs (`22` cars, `2` parts, `10` props; `75` unchanged skipped) in Blender `5.3.1` headless (`tools/art/render_previews.py`), synced `assets/previews/manifest.json`, verified `python -W error tools/art/render_previews.py --audit-manifest` exits `0` with `0` stale hashes, visually inspected representative PNGs, and documented the refresh in `docs/CONTENT/CAR_MESHES.md`.

## Changes
- `assets/previews/manifest.json` & `34` refreshed `assets/previews/*.png` files (`22` cars + `Part_PassRigTire.png`, `Part_Wheel.png` + `Prop_Crate.png`, `Prop_EngineHoist.png`, `Prop_Forklift.png`, `Prop_PressWreck.png`, `Prop_ScrapBin.png`, `Prop_Shack.png`, `Prop_SignPost.png`, `Prop_TyreStack.png`, `Prop_WaterTank.png`, `Prop_Wreck.png`).
- `docs/CONTENT/CAR_MESHES.md`: Recorded `G234` refresh and strict `--audit-manifest` `0`-error parity.

## Verification
- `"C:\Program Files\Blender Foundation\Blender 5.3\blender.exe" --background --python tools/art/render_previews.py --`: exited `0` (`Rendered 34 previews (75 skipped)` at `samples=12`).
- `python -W error tools/art/render_previews.py --audit-manifest`: exited `0` (`109` entries, `109` PNGs, `109` targets, `0` stale hashes, `109/109` `800x500` `RGBA`, `0.000%` border clip, `L mean=181.8..224.2`, `p50=212..233`, `0` errors).
- Visually inspected `Part_Wheel.png`, `Part_PassRigTire.png`, `Prop_Crate.png`, and `Pickup.png` via `read_file`.
