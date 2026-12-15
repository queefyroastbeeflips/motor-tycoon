# G5 Result — Icon set

- **Backlog item:** G5 (make_icons, make_badges, make_minimap_icons, contact sheets, manifest, docs/ICONS_STATUS.md)
- **Status:** DONE (all three Pillow scripts ran exit 0; PNG contact sheets inspected)

## Changes Made
- `tools/art/make_icons.py`:
  - Extended from 12 to 28 icons (`MixedScrap`, `Aluminium`, `CopperBundle`, `AluminiumBundle`, `ChromeTrim`, `GoldWire`, `VintageBadge`, `SpectralChrome`, `Bed`, `Bumper`, `Rack`, `Frame`, `Electrical`, `Torch`, `Winch`, `Bolts`), defaulted output directory to `assets/ui/icons`, and wrote `icons_sheet.png` + `icons_sheet.jpg`.
- `tools/art/make_badges.py`:
  - Gave `rush_hour` a distinct stopwatch motif (`draw_rush`) so all 28 badges in `Config/Badges.luau` are unique, and added `badges_sheet.png` output.
- `tools/art/make_minimap_icons.py`:
  - Added `unknown` (`?`) marker (8 markers total), refined `dealer` to a crisp `$` emblem, and added `minimap_sheet.png` output.
- Generated assets:
  - `assets/ui/icons/` (28 `256x256` PNGs, `icons_sheet.png`, `icons_sheet.jpg`, `manifest.json`)
  - `assets/ui/badges/` (28 `512x512` PNGs, `badges_sheet.png`, `badges_sheet.jpg`)
  - `assets/ui/minimap/` (8 `128x128` PNGs, `minimap_sheet.png`, `minimap_sheet.jpg`)
- `docs/ICONS_STATUS.md`:
  - Documented real Meshy assets vs Pillow vector placeholders, contact sheet inspection notes, and owner upload steps.

## Checks
- `python tools/art/make_icons.py` -> exit `0` (`Generated 28 icons in assets\ui\icons`)
- `python tools/art/make_badges.py` -> exit `0` (`Generated 28 badges in assets\ui\badges`)
- `python tools/art/make_minimap_icons.py` -> exit `0` (`Generated 8 minimap icons in assets\ui\minimap`)
- Visually inspected `icons_sheet.png`, `badges_sheet.png`, and `minimap_sheet.png` via `read_file`: all icons crisp, transparent-background PNGs with distinct silhouettes and no overlapping tiles.

## Not Verified
- Roblox Creator Hub / Studio Asset Manager upload (`rbxassetid://` IDs and badge creation belong to Parker only).
