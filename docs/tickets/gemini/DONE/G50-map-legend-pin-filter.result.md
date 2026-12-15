# G50 Result — Map Legend & Pin Filter UI

- **Status:** DONE
- **Changed files:**
  - `src/client/MapZones.luau` (added `PIN_TYPES`, `defaultPinFilters`, `getSessionFilters`, `setSessionFilter`, `togglePinFilter`, `resetPinFilters`, `isPinVisible`, and `Client_MapPinFilters` session persistence)
  - `src/client/MapScreen.client.luau` (added `>= 44 px` pin filter toggle controls & `ResetFilters` inside `MapLegend`, wreck/landmark pins, live filtering, and session filter restore on reopen)
  - `tests/test_map_zones.luau` (added filter toggle, visibility, reset, session persistence, and `MapScreen.client.luau` wiring tests)
- **Verification:**
  - `stylua --check src` -> exit `0`
  - `selene src` -> `0 errors, 0 warnings, 0 parse errors`
  - `python -u tools/run_tests.py --require-types` -> `compile: 294 ok, 0 failed`, `require cycles: 0`, `types: 0 new`, `PASS test_map_zones.luau`, `PASS test_ui_contracts.luau`, `PASS test_motion.luau`
