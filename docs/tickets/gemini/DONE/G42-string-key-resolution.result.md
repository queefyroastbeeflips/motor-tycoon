# G42 Result — Strings Key Resolution Test

- **Status:** DONE
- **Changed files:**
  - `tests/test_string_keys.luau` (scans every `src/client/*.luau` module and `.client.luau` script via `ALL_CLIENT_SOURCES` for `Strings.t(...)` and `Strings.fmt(...)`, fails on missing keys, and validates `Strings.TEXT` and `Strings.settingLabel` against `Settings.DEFS`)
  - `src/client/Strings.luau` (added missing `SHOP_CONFIRM = "Confirm?"` referenced by `src/client/ShopCardHelper.luau`)
  - `tests/test_strings.luau` (added `SHOP_CONFIRM = true` to `ELLIPSIS_OR_SPECIAL_END` for trailing `?`)
- **Verification:**
  - `stylua --check src` -> exit `0`
  - `selene src` -> `0 errors, 0 warnings, 0 parse errors`
  - `python -u tools/run_tests.py --require-types` -> `compile: 290 ok, 0 failed`, `require cycles: 0`, `types: 0 new`, `PASS test_string_keys.luau`, `PASS test_strings.luau` (all 97 test files passed)
