# G224 Result — Pillow 13.0.0 `-W error` & Blender 5.3.1 Headless Smoke Verification

## Summary
Upgraded the remaining Pillow art generators from deprecated resampling constants (`Image.LANCZOS` / `Image.NEAREST`) to `Image.Resampling.*`, added CLI sizing/sampling flags to the Blender 5.3.1 scene/swatch preview scripts (`skin_preview.py`, `make_yard_scene.py`), and verified clean execution under Python `-W error` (zero `DeprecationWarning`s), Blender `5.3.1` headless `--` CLI argument parsing, and all Luau offline checks.

## Changes
- `tools/art/make_badges.py`:
  - Replaced deprecated `Image.LANCZOS` with `Image.Resampling.LANCZOS` in `render_badge()`.
- `tools/art/make_icons.py`:
  - Replaced deprecated `Image.LANCZOS` and `Image.NEAREST` with `Image.Resampling.LANCZOS` / `Image.Resampling.NEAREST` across `outline_icon()`, `render_sheet()`, and `main()`.
- `tools/art/make_minimap_icons.py`:
  - Replaced deprecated `Image.LANCZOS` with `Image.Resampling.LANCZOS` in `render_icon()`.
- `tools/art/skin_preview.py`:
  - Added `parse_args(argv)` using `argparse` (`outdir`, optional `car`, `--width`, `--height`, `--samples`) with default `2000x1000 @ 40 samples` preserved and `--` CLI separator handling for Blender `5.3.1`.
- `tools/art/make_yard_scene.py`:
  - Added `parse_args(argv)` using `argparse` (`out_png`, `--width`, `--height`, `--samples`) with default `1800x1000 @ 48 samples` preserved and `--` CLI separator handling for Blender `5.3.1`.

## Verification
- `python -W error tools/art/make_badges.py <scratch>/g224_verify/badges`: exited `0` (33 badges + WCAG & 4x supersampled LANCZOS AA / straight-alpha audit OK, zero warnings).
- `python -W error tools/art/make_icons.py <scratch>/g224_verify/icons`: exited `0` (33 icons + WCAG & rim-edge audit OK, zero warnings).
- `python -W error tools/art/make_minimap_icons.py <scratch>/g224_verify/minimap`: exited `0` (8 minimap icons + WCAG & straight-alpha audit OK, zero warnings).
- `NARROW=1 LITE=1 "C:\Program Files\Blender Foundation\Blender 5.3\blender.exe" --background --python tools/art/skin_preview.py -- <scratch>/g224_verify/skin_preview.png Sedan --width 800 --height 400 --samples 8`: exited `0`, visually inspected `skin_preview.png` (clean 10-finish Sedan swatch grid).
- `NARROW=1 LITE=1 "C:\Program Files\Blender Foundation\Blender 5.3\blender.exe" --background --python tools/art/make_yard_scene.py -- <scratch>/g224_verify/yard_scene.png --width 800 --height 450 --samples 8`: exited `0`, visually inspected `yard_scene.png` (clean salvage yard diorama).
- `stylua --check src tests`: exit `0`.
- `selene src`: `0 errors`, `0 warnings`, `0 parse errors`.
- `python -u tools/run_tests.py --require-types`: `compile: 382 ok, 0 failed`, `require cycles: 0`, `types: 0 new`, all tests passed (`test_icon_sheet.luau`, `test_skin_swatches.luau`, full suite `PASS`).
