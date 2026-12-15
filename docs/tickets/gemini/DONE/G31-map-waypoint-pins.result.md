# Result: G31 — Map Waypoint Pins & Distance Readout

- **Status:** DONE (`stylua`, `selene src`, `luau-compile`, and offline `test_map_zones.luau` passed)
- **Changes:**
  - Extended [src/client/MapZones.luau](../../../src/client/MapZones.luau) with `distanceMeters`, `formatPinDistance`, `clampToWorld`, and `pinPulseScale` honoring `reducedMotion`.
  - Updated [src/client/MapScreen.client.luau](../../../src/client/MapScreen.client.luau) with `PinTapSurface`, pulsing gold `WaypointPin`, `PinReadout` distance chip, and 44 px `ClearPin` button backed by client `MapPinPos`/`MapPinName` attributes.
  - Updated [src/client/Minimap.client.luau](../../../src/client/Minimap.client.luau) with rim-clamped `WaypointPin` using `Minimap.place` and `PinDistanceBadge` readout.
  - Extended [tests/test_map_zones.luau](../../../tests/test_map_zones.luau) for distance math, clamping, formatting, and reduced-motion pulse freeze.
- **Checks:** `stylua --check src`, `selene src` (0 errors/warnings), `python -u tools/run_tests.py --require-types` (`PASS test_map_zones.luau`).
