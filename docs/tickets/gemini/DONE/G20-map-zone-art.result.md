# Result: G20 — Map and Zone Art

- **Status:** DONE (art generated and visually inspected; Stylua, Selene, Luau compile, typecheck, and offline tests passed)
- **Changes:**
  - Created [tools/art/make_map_art.py](../../../tools/art/make_map_art.py) (`4x` supersampled Pillow script generating 7 region icons `region_*.png`, `zone_locked_overlay.png`, `zone_lock_badge.png`, 7 legend tiles `legend_*.png`, contact sheets `map_zones_sheet.png` and `map_legend_sheet.png`, plus `assets/ui/map/manifest.json`).
  - Created [src/client/MapZones.luau](../../../src/client/MapZones.luau) mapping all 7 non-secret regions from `Config/Regions` (`Westfield`, `Ironworks`, `PineRidge`, `CrusherQuarry`, `OldSmokey`, `Dustbowl`, `Bogwater`) with colour bands, tags, asset ID slots, locked overlay info, `regionState`, and `LEGEND`.
  - Updated [src/client/MapScreen.client.luau](../../../src/client/MapScreen.client.luau) with region accent bands, badge pills, locked-frontier shaded overlays + padlocks (while keeping `WhiteoutValley` hidden), and a responsive 7-tile legend drawer.
  - Updated [src/client/Minimap.client.luau](../../../src/client/Minimap.client.luau) with zone ring border accenting, `ZoneBadge`, and `FrontierAlertDot`.
  - Updated [docs/ICONS_STATUS.md](../../../docs/ICONS_STATUS.md) with generated map art inventory and Asset Manager upload notes.
  - Added [tests/test_map_zones.luau](../../../tests/test_map_zones.luau) covering all 7 regions, `WhiteoutValley` exclusion, locked frontier overlays, and legend items.
- **Checks:**
  - `python -u tools/art/make_map_art.py`: generated 7 region icons, 2 lock overlays, 7 legend tiles, and 2 contact sheets in `assets/ui/map/` (`read_file` visual check verified clean rendering).
  - `stylua --check src`, `selene src`, `python -u tools/run_tests.py --require-types`.
