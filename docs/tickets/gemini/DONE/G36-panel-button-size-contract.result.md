# G36 Result — Panel Button Size Contract

- **Status:** DONE
- **Changed files:**
  - `tools/run_tests.py` (added `ALL_CLIENT_SOURCES` map for all `src/client/*.luau` files alongside `CLIENT_UI_SOURCES`)
  - `tests/test_ui_contracts.luau` (added section `5`: asserts all 19 interactive `RunUiAudit` UI scripts use `UiKit.enforce`, statically checks `TextButton`/`ImageButton`/`makeButton(` literal `fromOffset` sizes >= `44x44`, verifies all 3 `RUN_UI_AUDIT_HUD_DISPLAY` scripts exist, and tests `UiKit.enforce` runtime clamping from `24x28` to `44x44`)
- **Verification:**
  - `stylua --check src` -> exit `0`
  - `selene src` -> `0 errors, 0 warnings, 0 parse errors`
  - `python -u tools/run_tests.py --require-types` -> `compile: 290 ok, 0 failed`, `require cycles: 0`, `types: 0 new`, `PASS test_ui_contracts.luau` (all 97 test files passed)
