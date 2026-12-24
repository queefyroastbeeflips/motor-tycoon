# G85 Result — Minimap & `MapScreen` Mobile Pin/Label Clutter Pass

- **Status:** DONE
- **Changed files:**
  - `src/client/MapZones.luau`: added `layoutPlaceLabels` (deterministic priority-sorted place label placement/nudging/culling around badge & bar obstacles) and `minimapClearance` / `clampedMinimapOffset` (keeping minimap markers clear of `ZoneBadge` and `FrontierAlertDot` across `100` / `120` / `170` sizes).
  - `src/client/MapScreen.client.luau`: wired `MapZones.layoutPlaceLabels` around `ZoneBadge`/`LockBadge` + top controls, enforced `>= 10 px` minimum text size on map labels/badges, scaled mobile pins (`Barn`, `Waypoint`, `Rescue_*`, `You`), and re-laid out dynamically on `ViewportSize` changes.
  - `src/client/Minimap.client.luau`: added live `ViewportSize` resize listener (`updateRingSize()`), handled narrow `< 500 px` widths (`120 px` minimap), routed markers through `MapZones.clampedMinimapOffset`, and kept `PinDistanceBadge` `>= 10 px` with `UIPadding`.
  - `tests/test_map_zones.luau` & `tests/test_minimap.luau`: tested compact `307 px` (`360x640`) vs `560 px` (`1920x1080`) label layout, minimap marker clearance, and script wiring.
- **Verification:**
  - `stylua --check src`, `selene` (edited files), `python tools/run_tests.py --require-types` -> exit `0` (`PASS test_map_zones.luau`, `PASS test_minimap.luau`).
- **Studio Check Needed:**
  - Open `MapScreen` (`M`) and inspect `Minimap` at `360x640` and `1920x1080` with `BarnReady` and `WinchActive` active to verify non-overlapping labels, readable `>= 10 px` map tags, and pin separation around `ZoneBadge`.
