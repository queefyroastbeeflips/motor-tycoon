# G212 Result: `make_illustration`, `make_promo`, `make_roster`, & `render_previews` Pillow `-W error` & Blender 5.3 Verification

## Changes
- `tools/art/make_illustration.py`:
  - Replaced legacy `Image.LANCZOS` with `Image.Resampling.LANCZOS` for Pillow 13+ deprecation-free `-W error` execution and ensured parent output directory creation before saving.
- `tools/art/make_promo.py`:
  - Replaced legacy `Image.LANCZOS` with `Image.Resampling.LANCZOS` in `_composite_item()`.
  - Fixed Blender-to-Python compositing fallback (`subprocess.run`) to resolve `shutil.which("python")` / `shutil.which("python3")` instead of Blender's bundled `python.exe` (which lacks `PIL`), so `blender --background --python tools/art/make_promo.py` completes both 3D rendering and Pillow title compositing cleanly in one run.
- `tools/art/make_roster.py`:
  - Added optional `--cars`, `--samples`, `--width`, and `--height` CLI flags (preserving default `2000x1200`, `48 samples`, full 19-car roster behavior).
- `assets/previews/Forklift.png`, `assets/previews/UtilityTrailer.png`, & `assets/previews/manifest.json`:
  - Refreshed `Forklift` & `UtilityTrailer` studio previews under Blender 5.3.1 after G211's cleaned `assets/meshes/work/*.obj` re-export.

## Verification
- `python -W error tools/art/make_illustration.py <scratch>\g212_illustration.png`: exit `0`, zero warnings.
- `DRAFT=1 blender --background --python tools/art/make_promo.py -- <scratch>\g212_promo main icon`: exit `0`, rendered `main_raw.png`, `icon_raw.png`, and composited `thumb_main.png` + `icon_512.png` cleanly.
- `python -W error tools/art/make_promo.py --composite <scratch>\g212_promo main icon`: exit `0`, zero warnings.
- `NARROW=1 blender --background --python tools/art/make_roster.py -- <scratch>\g212_roster.png --cars Hatchback,Coupe,Pickup --samples 12 --width 960 --height 540`: exit `0`.
- `blender --background --python tools/art/render_previews.py -- --sheet <scratch>\g212_clearance_sheet.png --only RecoveryBuggy,HeavyWrecker,Pickup,TowTruck --samples 12`: exit `0`.
- `blender --background --python tools/art/render_previews.py -- --only Forklift,UtilityTrailer`: exit `0` (`Rendered 2 previews`).
- Visually inspected `g212_illustration.png`, `g212_promo/thumb_main.png`, `g212_promo/icon_512.png`, `g212_roster.png`, `g212_clearance_sheet.png`, `assets/previews/Forklift.png`, and `assets/previews/UtilityTrailer.png` via `read_file`.
