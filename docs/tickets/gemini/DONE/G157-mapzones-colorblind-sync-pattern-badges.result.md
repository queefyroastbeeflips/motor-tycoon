# G157 Result: `MapZones` & `MapScreen` Colorblind-Safe Zone-Fill Sync & Non-Color Pattern Badges

## Summary
Synchronized `src/client/MapZones.luau` with `tools/art/make_map_art.py`'s colorblind-safe zone fills and non-color texture patterns, and updated `src/client/MapScreen.client.luau` to render synced `zone.fillColor` fills, clipped non-color `ZonePattern` hatches, and distinct `MapZones.patternSpec` badge shapes.

## Changes
- `src/client/MapZones.luau`: Added `pattern` (`fields`, `rivets`, `chevrons`, `terraces`, `basalt`, `dunes`, `marsh`) and `PatternSpec` / `MapZones.patternSpec(pattern)` helper; updated `PineRidge` (`[36, 82, 76]`), `Ironworks` (`[68, 82, 102]`), `Dustbowl` (`[202, 174, 118]`), `Westfield`, `CrusherQuarry`, `OldSmokey`, `Bogwater`, and `LOCKED_OVERLAY` colors to match regenerated map art (raising pairwise `fillRgb` RGB separation to `>= 29` units).
- `src/client/MapScreen.client.luau`: Rendered unlocked region tiles using `zone.fillColor` with clipped `ZonePattern` background stripes and `MapZones.patternSpec(zone.pattern)` geometric badge swatches (`square`, `diamond`, `capsule`, `pill`) alongside the `shortTag`.
- `tests/test_map_zones.luau` & `tests/test_ui_contrast.luau`: Raised `G157` pairwise `fillRgb` separation check to `>= 29` RGB units, verified unique non-empty zone patterns and `MapZones.patternSpec`, and verified `MapScreen.client.luau` wires `zone.fillColor`, `ZonePattern`, and `MapZones.patternSpec`.
