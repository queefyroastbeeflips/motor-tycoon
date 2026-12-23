# G62 Result — Garage Turntable Preview, Wear Hint & Shop Filters

- **Status:** DONE
- **Changed files:**
  - `src/client/ShopCardHelper.luau`: added `FILTERS`, `availableFilters`, `matchesFilter`, and `summarizeVisible` for Shop category & affordability filtering (`All`, `Vehicles`, `Tools`, `Machines`, `Affordable`) plus empty/filtered result summaries.
  - `src/client/init.client.luau`: mounted horizontal `ShopFilterBar` (`>=44 px` touch chips), `ShopCount` pill, `EmptyShopCard` with `Show All` reset action, and non-destructive `ShopScale` (`UIScale`) `Motion.tween` reveal in `openShop`.
  - `src/client/GarageInspect.luau`: added interactive 3D `TurntableViewport` (`ViewportFrame` + `WorldModel` cloning the player's truck with `< Turn`, `Spin: On/Off`, `Turn >` `>=44 px` controls and Reduced Motion support), `turntableAngle` / `turntableCameraCFrame` / `wearSummary` helpers, `ConditionHintCard` (`VehicleWear` estimate), and `PanelScale` `Motion.tween` open reveal.
  - `src/client/Strings.luau`: added `SHOP_FILTER_*`, `SHOP_COUNT_FMT`, `GARAGE_PREVIEW_HEADER`, `GARAGE_TURN_*`, and `GARAGE_WEAR_*` entries.
  - `tests/test_shop_ui.luau`, `tests/test_garage_inspect.luau`: added offline unit tests covering shop filters, empty states, turntable wrap/reduced-motion rules, and `wearSummary` calculations.
- **Verification:**
  - `stylua --check src/client/Strings.luau src/client/ShopCardHelper.luau src/client/init.client.luau src/client/GarageInspect.luau` -> exit `0`.
  - `selene src/client/Strings.luau src/client/ShopCardHelper.luau src/client/init.client.luau src/client/GarageInspect.luau` -> `0 errors, 0 warnings, 0 parse errors`.
  - `python tools/run_tests.py --require-types` -> `compile: 381 ok, 0 failed`, `require cycles: 0`, `types: 0 new`, `PASS test_shop_ui.luau`, `PASS test_garage_inspect.luau`, `PASS test_strings.luau`, `PASS test_string_keys.luau`, `PASS test_ui_contracts.luau`, `PASS test_motion.luau`.
- **Studio Check Needed:**
  - Open Westfield Motors and verify the `All / Vehicles / Affordable` filter chips and `Show All` empty-filter card on PC & phone; open Garage with a spawned truck and verify the 3D `TurntableViewport` spins cleanly, responds to `< Turn` / `Turn >` / `Spin: On/Off`, and respects `Reduced Motion`.
