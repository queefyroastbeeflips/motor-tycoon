# Result: G21 - Paint, decal and skin textures

- Status: DONE
- Completed UTC: 2026-12-15 07:37 UTC

## Changes
- `tools/art/make_skin_textures.py`:
  - Created Pillow asset generator producing `32` `256x256` paint & finish swatches (`gloss`, `matte`, `metallic`, `chrome`, `shift`, `glow`, `glass` across `VehicleSkins.SKINS` + `founder`), `6` `256x256` decal overlays (`decal_*`), `5` `512x256` region/milestone number plates (`plate_*`), labeled contact sheets (`skins_sheet.png`, `skins_sheet.jpg`), and `assets/ui/skins/manifest.json` matching `docs/DESIGN/VEHICLE_SKINS.md` & `src/shared/Config/VehicleSkins.luau`.
- `src/client/SkinSwatches.luau`:
  - Created UI skin helper encoding rarity borders, rarity names, finish tags, `Paint.COLORS -> VehicleSkins` finish matching, swatch accent decoration (`decorateSwatch`), and the 5 plate presets.
- `src/client/GarageInspect.luau`:
  - Enriched the 15 `Paint.COLORS` swatches with matching `VehicleSkins` finish badges, rarity borders, and stripe accents; added a `Skin Finishes & Plates` preview section displaying all `VehicleSkins.SKINS` swatches and a clickable plate preset switcher (`WF-0100`..`LNCH-1`) without adding any server remote.
- `tests/test_skin_swatches.luau`:
  - Verified all 5 plate presets, all `VehicleSkins.SKINS` rarity/finish attributes, and `Paint.COLORS` swatch mapping.

## Verification
- `python -m py_compile tools/art/make_skin_textures.py` & `python tools/art/make_skin_textures.py` -> exit 0 (`32 swatches, 6 decals, 5 plates`)
- Visually inspected `assets/ui/skins/skins_sheet.png` and `plate_gold.png` via `read_file`.
- `stylua --check src/client/SkinSwatches.luau src/client/GarageInspect.luau` -> exit 0
- `selene src/client/SkinSwatches.luau src/client/GarageInspect.luau` -> `0 errors, 0 warnings, 0 parse errors` (exit 0)
- `python -u tools/run_tests.py --require-types` -> exit 0 (`compile: 278 ok, 0 failed`, `require cycles: 0`, `types: 0 new`, all `72` suites `PASS` including `test_skin_swatches.luau`)
