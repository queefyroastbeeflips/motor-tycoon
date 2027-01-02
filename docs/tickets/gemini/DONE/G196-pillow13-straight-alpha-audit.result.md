# G196 Result: Pillow 13+ `get_flattened_data()` Zero-Warning Execution & Straight-Alpha Edge Audit

## Audit Summary
- Audited `tools/art/make_badges.py`, `tools/art/make_icons.py`, and `tools/art/make_minimap_icons.py` under Pillow `13.0.0` with `python -W error` (treating `DeprecationWarning`, `ResourceWarning`, and all other warnings as fatal errors).
- Confirmed all three generators use `img.get_flattened_data()` (no deprecated `getdata()`) and `with Image.open(...)` context managers, cleanly avoiding resource or deprecation warnings.
- Confirmed transparent edge straight-alpha behavior:
  - `make_badges.py` (`audit_badges`): `33` badges pass `aa_edges`, `black_bleed == 0`, `bad_zero == 0` (`a == 0` pixels carry `DARK` RGB), and `>= 4.0:1` WCAG luminance contrast across `10` accents.
  - `make_icons.py` (`audit_icons`): `33` icons pass `aa_edges`, `blown_white == 0`, `>= 10 px` border margin, `clean_fg_edges` foreground straight-alpha `RIM_RGB` preservation, and `>= 4.0:1` WCAG contrast across `10` accents.
  - `make_minimap_icons.py` (`audit_minimap_icons`): `8` minimap icons pass `aa_edges`, `black_bleed == 0`, `bad_zero == 0`, `>= 8 px` border margin, and `>= 4.0:1` WCAG contrast across `6` accents.

## Verification
- `python -W error tools/art/make_badges.py <scratch>\g196_badges`: `33` badges generated + `Audit OK`, 0 warnings.
- `python -W error tools/art/make_icons.py <scratch>\g196_icons`: `33` icons generated + `Audit OK`, 0 warnings.
- `python -W error tools/art/make_minimap_icons.py <scratch>\g196_minimap`: `8` minimap icons generated + `Audit OK`, 0 warnings.
- Pixel-for-pixel comparison against committed PNGs: `badges` (`34 PNGs, pixel_diffs=0`), `icons` (`34 PNGs, pixel_diffs=0`), `minimap` (`9 PNGs, pixel_diffs=0`).
- Visually inspected `badges_sheet.png`, `icons_sheet.png`, and `minimap_sheet.png` via `read_file`.
