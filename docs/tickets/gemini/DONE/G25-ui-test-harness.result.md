# Result: G25 — UI Test Harness & Contract Fixes

- **Status:** DONE (Stylua, Selene, Luau compile, typecheck, and all 76 offline test suites passed)
- **Changes:**
  - Updated [tools/run_tests.py](../../../tools/run_tests.py) to expose `CLIENT_UI_SOURCES` (`src/client/*.client.luau`) read-only to offline Luau contract tests.
  - Created [tests/test_ui_contracts.luau](../../../tests/test_ui_contracts.luau) auditing all 15 interactive modal panels (`UiKit.fit`, `UiKit.enforce` >= 44 px targets, `Strings`, close path) and checking all HUD widgets (`ScreenGui` registration coverage + `UiKit.enforce` on interactive HUD widgets).
  - Fixed violations reported by the contract check:
    - Added `MAP_*`, `DECOR_*`, `ROUTES_*`, `CONVOY_*`, and `STARTER_*` keys to [src/client/Strings.luau](../../../src/client/Strings.luau).
    - Wired `UiKit.fit` + `Strings` into [src/client/MapScreen.client.luau](../../../src/client/MapScreen.client.luau).
    - Wired `Strings` into [src/client/ConvoyUi.client.luau](../../../src/client/ConvoyUi.client.luau), [src/client/DecorUi.client.luau](../../../src/client/DecorUi.client.luau), [src/client/RouteUi.client.luau](../../../src/client/RouteUi.client.luau), and [src/client/Starter.client.luau](../../../src/client/Starter.client.luau).
  - Updated [docs/UI_AUDIT_RESULT.md](../../../docs/UI_AUDIT_RESULT.md) with the offline contract audit findings and repairs.
- **Checks:**
  - `stylua --check src`, `selene src` (`0 errors`, `0 warnings`, `0 parse errors`), `python -u tools/run_tests.py --require-types` (`compile: 284 ok, 0 failed`, `require cycles: 0`, `types: 0 new`, 76/76 `PASS` including `PASS test_ui_contracts.luau`).
