# G63 Result — MapScreen & Minimap Rescue + BarnReady Pins

- **Status:** DONE
- **Changed files:**
  - `src/client/MapZones.luau`: added `"rescue"` (`Rescues`, amber-orange) to `MapZones.PIN_TYPES`, plus `MapZones.barnPinPosition(barnReady, barn)` and `MapZones.rescuePositions(winchingFolder, winchActive, maxCount)`.
  - `src/client/MapScreen.client.luau`: added pulsing `"BarnMarker"` (`"B"`, ZIndex 8) driven by `BarnReady` + `HiddenBarn` and `MAX_RESCUE_PINS = 8` `"RescuePin_"` (`"!"`, ZIndex 7) markers driven by `WinchActive` + `Workspace.Winching/Stranded_*` and filtered via `"rescue"`, plus legend height/scroll adjustments for 6 filter rows across 360x640, 640x360, and 1920x1080.
  - `src/client/Minimap.client.luau`: migrated `"Barn"` ping to `MapZones.barnPinPosition` and added `8` `"Rescue_"` (`"!"`, 13 px) markers via `MapZones.rescuePositions`.
  - `tests/test_map_zones.luau`, `tests/test_minimap.luau`: updated pin count (`6`) and added unit + wiring checks for `barnPinPosition` and `rescuePositions`.
- **Verification:**
  - `stylua --check src` -> exit `0`
  - `selene src/client/MapZones.luau src/client/MapScreen.client.luau src/client/Minimap.client.luau` -> `0 errors, 0 warnings, 0 parse errors`
  - `python tools/run_tests.py --require-types` -> `compile: 381 ok, 0 failed`, `require cycles: 0`, `types: 0 new`, `PASS test_map_zones.luau`, `PASS test_minimap.luau`, `PASS test_ui_contracts.luau`.
- **Studio Check Needed:**
  - Open `MapScreen` (`M`) and check `Minimap` at `360x640`, `640x360`, and `1920x1080`: verify 6 legend filter rows (`You`, `Regions`, `Wrecks`, `Landmarks`, `Waypoint`, `Rescues`) scroll/fit without overlap, `"!"` pins appear when `WinchActive = true` and `Stranded_*` trucks exist, and `"B"` pulses when `BarnReady = true` (steady under `Reduced Motion`).
