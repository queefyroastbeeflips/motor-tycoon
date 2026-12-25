# G147 Result: Store Art Pack Season 1 Dustbowl / Legend Wreck Composition & AA Verification

## Summary
- Audited `tools/art/make_store_pack.py`, checked Season 1 studio preview currency via Blender (`tools/art/render_previews.py`), replaced the remaining non-supersampled rounded bar draw in `build_banner_1920`, added Season 1 Dustbowl / Legend Wreck store key art (`frame_7_season1_dustbowl.png`) and banner badge, and regenerated `assets/store/`.

## Changes
- **Blender Previews (`tools/art/render_previews.py`)**: Verified Season 1 Dustbowl & Legend Wreck previews (`Prop_DustBeacon.png`, `Wreck_Trail.png`..`Wreck_TrailD3.png` up to date; `Prop_CrewTrophy.png` re-rendered cleanly in Blender 5.3.1).
- **`tools/art/make_store_pack.py`**:
  - Replaced the un-antialiased `ImageDraw.rounded_rectangle` accent underline in `build_banner_1920` with 4x supersampled `aa_rounded_rectangle(...)` and added the `SEASON 1  •  DUSTBOWL` pill alongside `SCRAPYARD SALVAGE TYCOON`.
  - Added `build_frame_7_season1_dustbowl` generating `assets/store/frame_7_season1_dustbowl.png` (1920x1080) featuring `Wreck_Trail.png` (`DUSTBOWL SALVAGE EXPEDITION`), `Prop_DustBeacon.png` (`DUSTBEACON RELAY`), `Prop_CrewTrophy.png` (`LEGEND OF THE YARD`), and Season 1 highlight cards (`SUN-BAKED SALVAGE (+30%)`, `WIDOWMAKER PASS ACCESS`, `LEGEND CONTRACT & TROPHY`).
  - Regenerated all 9 store pack PNGs into `assets/store/` so every icon, badge, and minimap marker reflects G144's crisp edges and colorblind palette.

## Verification
- `python -m py_compile tools/art/make_store_pack.py tools/art/render_previews.py` -> exit `0`
- `"C:\Program Files\Blender Foundation\Blender 5.3\blender.exe" --background --python tools/art/render_previews.py -- --only Prop_DustBeacon,Prop_CrewTrophy,Wreck_Trail` -> rendered 1 (`Prop_CrewTrophy.png`), skipped 5 up-to-date previews, exit `0`
- `python tools/art/make_store_pack.py` -> generated all 9 PNGs cleanly (`icon_512.png`, `banner_1920x1080.png`, `frame_1_haul.png`..`frame_7_season1_dustbowl.png`)
- Visually inspected regenerated `banner_1920x1080.png`, `frame_5_rare_finds.png`, `frame_7_season1_dustbowl.png`, and `assets/previews/Prop_CrewTrophy.png` via `read_file`
