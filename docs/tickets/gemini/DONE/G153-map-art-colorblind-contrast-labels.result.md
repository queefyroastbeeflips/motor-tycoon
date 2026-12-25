# G153 Result: Map Art Colorblind Zone-Fill Contrast & `>= 14 px` Label Legibility

## Summary
Upgraded `tools/art/make_map_art.py`, regenerated all map UI assets under `assets/ui/map/`, visually verified both contact sheets, and added G153 coverage to `tests/test_map_zones.luau`.

## Changes
- `tools/art/make_map_art.py`:
  - Added colorblind-differentiated interior ground fills and non-color geometric texture patterns (`fields`, `rivets`, `chevrons`, `terraces`, `basalt`, `dunes`, `marsh`) in `draw_badge_base(...)` so every region remains distinguishable without relying on hue alone.
  - Raised symbol/background separation on `OldSmokey`, `Ironworks`, `PineRidge`, `Bogwater`, `zone_locked_overlay.png`, `legend_dirt_road.png`, and `legend_locked_zone.png`.
  - Added `>= 14 px` (`16 px` bold on `map_zones_sheet.png`, `15 px` bold on `map_legend_sheet.png`) high-contrast (`15.35:1` WCAG AAA) caption pills via `load_font(...)` plus WCAG contrast ratio and pattern metadata in `assets/ui/map/manifest.json`.
- `assets/ui/map/`: Regenerated all 7 `region_<id>.png` icons (256x256, outer margin `11 px`), `zone_locked_overlay.png` (256x256), `zone_lock_badge.png` (128x128), 7 `legend_<key>.png` tiles (128x128, outer margin `>= 9 px`), `map_zones_sheet.png` (1024x600), `map_legend_sheet.png` (1036x172), and `manifest.json`.
- `tests/test_map_zones.luau`: Added G153 checks verifying pairwise RGB distance `>= 24` across all 7 visible region `fillRgb` entries and non-overlapping `>= 14 px` `MapZones.layoutPlaceLabels` placement.
