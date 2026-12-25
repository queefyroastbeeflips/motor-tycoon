# G127 — UI Art Safe-Margin Audit (`badges`, `minimap`, `map`)

**Status:** Complete  
**Date:** 2026-12-25  
**Scope:** `tools/art/make_map_art.py`, `assets/ui/map/*.png`, `docs/ICONS_STATUS.md`, `docs/tickets/gemini/DONE/G127-ui-art-safe-margin-audit.result.md` (audited `tools/art/make_badges.py`, `tools/art/make_minimap_icons.py`, `assets/ui/badges/*.png`, `assets/ui/minimap/*.png` — no edits required there)

## 1. Audit Findings (Pillow `Image.getbbox()` + Script Inspection)

### `assets/ui/badges/` (`tools/art/make_badges.py`)
- **Count:** 34 PNGs total = 33 individual `badge_*.png` (`512x512`) + `badges_sheet.png` (`1792x1280`, 7x5 grid). `BADGES` defines 33 entries matching `src/shared/Config/Badges.luau` (28 core `IDS` + 5 Season 1 `FEATURE_IDS`: `rescuer`, `good_neighbour`, `story_start`, `skilled`, `crew_boss`), even though line 2 of `make_badges.py` still mentions "28 badges".
- **Padding / Symmetry:** Every one of the 33 `badge_*.png` files has `bbox=(9,9,503,503)`, `margins=(L=9,T=9,R=9,B=9)`, `asym_x=0`, `asym_y=0`. `finish()` masks at `[10, 10, 502, 502]` around the inward-drawn outer ring (`r=244`, `w=10`), and all 33 inner emblems sit cleanly inside the inner circle with `0` clipping. No changes needed.

### `assets/ui/minimap/` (`tools/art/make_minimap_icons.py`)
- **Count:** 9 PNGs total = 8 individual `minimap_*.png` (`128x128`) + `minimap_sheet.png` (`1024x128`, 8x1 strip).
- **Padding / Symmetry:**
  - `minimap_dealer.png`: `bbox=(15,15,113,113)` `margins=(15,15,15,15)` `asym_x=0 asym_y=0`
  - `minimap_gold_wreck_dot.png`: `bbox=(17,17,111,111)` `margins=(17,17,17,17)` `asym_x=0 asym_y=0`
  - `minimap_truck.png`: `bbox=(21,33,107,95)` `margins=(21,33,21,33)` `asym_x=0 asym_y=0`
  - `minimap_unknown.png`: `bbox=(17,17,111,111)` `margins=(17,17,17,17)` `asym_x=0 asym_y=0`
  - `minimap_wreck_dot.png`: `bbox=(25,25,103,103)` `margins=(25,25,25,25)` `asym_x=0 asym_y=0`
  - `minimap_yard.png`: `bbox=(15,18,113,109)` `margins=(15,18,15,19)` `asym_x=0 asym_y=1`
  - `minimap_you.png`: `bbox=(22,14,107,107)` `margins=(22,14,21,21)` `asym_x=1 asym_y=7` (arrowhead centered on rotation pivot `(64, 64)`)
  - `minimap_goal_star.png`: `bbox=(14,12,114,107)` `margins=(14,12,14,21)` `asym_x=0 asym_y=9` (5-point star vertices on `r=50` around `(64, 64)`)
- **Result:** Minimum margin is `12 px` (`0` clipping, `0` rim/shadow defects). No changes needed.

### `assets/ui/map/` (`tools/art/make_map_art.py`) — Issues Found Before Fix
- **Count:** 18 PNGs total = 7 `region_*.png` (`256x256`), `zone_locked_overlay.png` (`256x256`), `zone_lock_badge.png` (`128x128`), 7 `legend_*.png` (`128x128`), plus `map_zones_sheet.png` (`1024x512`) and `map_legend_sheet.png` (`896x128`).
- **Pre-fix defects:**
  1. All 7 `region_*.png` (`256x256`) clipped their bottom drop shadow at `y=256`: `bbox=(5,11,251,256)` `margins=(5,11,5,0)`, because `finish_icon()` composited `MaxFilter` rim (`3 px`) + `GaussianBlur(8 * S)` shifted `(0, 6 * S)` directly onto the unpadded `N256` canvas, pushing the shadow past `y=256` and leaving only `5 px` left/right margins.
  2. `zone_lock_badge.png` (`128x128`) had an asymmetrically tight bottom shadow margin: `bbox=(5,8,123,126)` `margins=(5,8,5,2)` (`asym_y=6`).
  3. `legend_dirt_road.png` (`128x128`) had tight `4 px` left/right margins (`bbox=(4,28,124,106)` `margins=(4,28,4,22)`) and `legend_highway.png` had `7 px` left/right margins (`bbox=(7,37,121,97)`).
  4. `legend_region_hub.png` (`128x128`) was drawn `7` units low in 256-space (`y: 52..218`, midpoint `135` vs `128`), giving `margins=(24,20,23,9)` (`asym_y=11`).
  5. `zone_locked_overlay.png` (`256x256`, `bbox=(0,0,256,256)`) is intentionally full-bleed (semi-transparent hazard overlay tile with inset `8 px` amber frame and centered lock medallion) — left full-bleed as designed.

## 2. Fixes Applied (`tools/art/make_map_art.py`) & Post-Fix Measurements
- Added `clamp_offset()` and updated `finish_icon()` to composite rim + blurred drop shadow onto a padded working canvas (`pad = 24 * S`) so nothing clips during filtering, then fit/clamp every icon cleanly inside a safe margin (`>= 10 px` on `256x256`, `>= 8 px` on `128x128`, with a `+1 px` Lanczos bleed guard).
- Shifted `draw_legend_region_hub()` up `7` units in 256-space (`y: 45..211`) to align its vertical midpoint (`128`) with the other 6 legend icons.
- Regenerated `assets/ui/map/` (`Generated 7 region icons, 2 lock overlays, 7 legend tiles, and 2 contact sheets in assets/ui/map`):
  - All 7 `region_*.png` (`256x256`): `bbox=(11,11,245,245)` `margins=(11,11,11,11)` `asym_x=0 asym_y=0`
  - `zone_lock_badge.png` (`128x128`): `bbox=(9,9,119,119)` `margins=(9,9,9,9)` `asym_x=0 asym_y=0`
  - `legend_dirt_road.png` (`128x128`): `bbox=(9,31,119,103)` `margins=(9,31,9,25)` `asym_x=0 asym_y=6`
  - `legend_highway.png` (`128x128`): `bbox=(9,38,119,96)` `margins=(9,38,9,32)` `asym_x=0 asym_y=6`
  - `legend_locked_zone.png` (`128x128`): `bbox=(9,18,119,116)` `margins=(9,18,9,12)` `asym_x=0 asym_y=6`
  - `legend_open_zone.png` (`128x128`): `bbox=(9,18,119,116)` `margins=(9,18,9,12)` `asym_x=0 asym_y=6`
  - `legend_mystery.png` (`128x128`): `bbox=(13,16,115,118)` `margins=(13,16,13,10)` `asym_x=0 asym_y=6`
  - `legend_region_hub.png` (`128x128`): `bbox=(24,16,105,116)` `margins=(24,16,23,12)` `asym_x=1 asym_y=4`
  - `legend_you.png` (`128x128`): `bbox=(14,17,114,117)` `margins=(14,17,14,11)` `asym_x=0 asym_y=6`
  - `zone_locked_overlay.png` (`256x256`): `bbox=(0,0,256,256)` (intentional full-bleed overlay)

## 3. Visual Inspection Notes (`read_file`)
- [badges_sheet.png](file:///C:/Users/Parker/Documents/MotorTycoon/assets/ui/badges/badges_sheet.png): All 33 badges render cleanly inside circular frames with crisp outlines and zero edge clipping.
- [minimap_sheet.png](file:///C:/Users/Parker/Documents/MotorTycoon/assets/ui/minimap/minimap_sheet.png): All 8 markers (`you`, `truck`, `dealer`, `yard`, `goal_star`, `wreck_dot`, `gold_wreck_dot`, `unknown`) are sharp, centered, and cleanly padded.
- [map_zones_sheet.png](file:///C:/Users/Parker/Documents/MotorTycoon/assets/ui/map/map_zones_sheet.png) & [zone_lock_badge.png](file:///C:/Users/Parker/Documents/MotorTycoon/assets/ui/map/zone_lock_badge.png): All 7 region medallions now have intact white rims and soft bottom drop shadows with symmetric `11 px` margins; `zone_locked_overlay.png` renders cleanly full-bleed; `zone_lock_badge.png` is centered with `9 px` margins.
- [map_legend_sheet.png](file:///C:/Users/Parker/Documents/MotorTycoon/assets/ui/map/map_legend_sheet.png): All 7 legend icons have clean white rims, intact drop shadows, `>= 9 px` margins, and `legend_region_hub` now aligns vertically with the rest of the strip.

## 4. Verification & Changed Files
- `python -m py_compile tools/art/make_badges.py tools/art/make_minimap_icons.py tools/art/make_map_art.py`: `exit 0`
- `python tools/art/make_map_art.py assets/ui/map`: `Generated 7 region icons, 2 lock overlays, 7 legend tiles, and 2 contact sheets in assets/ui/map` (`exit 0`)
- Pillow `Image.getbbox()` margin check across `assets/ui/badges` (33/33 `badge_*.png`), `assets/ui/minimap` (8/8 `minimap_*.png`), and `assets/ui/map` (15/15 padded icons + 1 intentional full-bleed overlay): `0` clipped borders, `0` margin violations.
- **Changed files (18):**
  - `tools/art/make_map_art.py`
  - `assets/ui/map/region_Westfield.png`
  - `assets/ui/map/region_Ironworks.png`
  - `assets/ui/map/region_PineRidge.png`
  - `assets/ui/map/region_CrusherQuarry.png`
  - `assets/ui/map/region_OldSmokey.png`
  - `assets/ui/map/region_Dustbowl.png`
  - `assets/ui/map/region_Bogwater.png`
  - `assets/ui/map/zone_lock_badge.png`
  - `assets/ui/map/legend_dirt_road.png`
  - `assets/ui/map/legend_highway.png`
  - `assets/ui/map/legend_open_zone.png`
  - `assets/ui/map/legend_locked_zone.png`
  - `assets/ui/map/legend_region_hub.png`
  - `assets/ui/map/map_zones_sheet.png`
  - `assets/ui/map/map_legend_sheet.png`
  - `docs/ICONS_STATUS.md`
  - `docs/tickets/gemini/DONE/G127-ui-art-safe-margin-audit.result.md`
