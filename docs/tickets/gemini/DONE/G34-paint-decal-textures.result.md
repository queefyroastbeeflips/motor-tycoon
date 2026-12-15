# Result: G34 — Paint & Decal Texture Set

- **Status:** DONE (`make_skin_textures.py` idempotent generation, visual PNG check, `stylua`, `selene`, and `test_skin_swatches.luau` passed)
- **Changes:**
  - Extended [tools/art/make_skin_textures.py](../../../tools/art/make_skin_textures.py) to 8 decals (`+ decal_flames_side`, `decal_number_roundel`) alongside 32 body paint swatches (`>= 12`) and 5 plates, plus SHA-256 hash caching in `assets/ui/skins/manifest.json` so reruns skip unchanged files (`Rendered 0, skipped 47 unchanged files`).
  - Visually inspected `skins_sheet.png`, `decal_flames_side.png`, and `decal_number_roundel.png` via `read_file`.
  - Updated [src/client/SkinSwatches.luau](../../../src/client/SkinSwatches.luau) with `SkinSwatches.DECALS` (all 8 decals) and `SkinSwatches.createDecalPickerRow` (44 px client picker hook).
  - Extended [tests/test_skin_swatches.luau](../../../tests/test_skin_swatches.luau).
- **Checks:** `python -u tools/art/make_skin_textures.py` (twice -> idempotent skip verified), `stylua --check src`, `selene src`, `python -u tools/run_tests.py --require-types` (`PASS test_skin_swatches.luau`).
