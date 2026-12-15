# G53 Result — Empty & Error State Wording Pass

- **Status:** DONE
- **Changed files:**
  - `src/client/Strings.luau` (added & standardized friendly empty and error copy across all panels: `GARAGE_EMPTY`/`GARAGE_LOAD_ERROR`, `JOBS_EMPTY`/`JOBS_LOAD_ERROR`, `CONVOY_EMPTY`/`CONVOY_LOAD_ERROR`, `PASS_EMPTY`/`PASS_LOAD_ERROR`, `AUCTION_EMPTY`/`AUCTION_LOAD_ERROR`/`AUCTION_TIMEOUT_ERROR`, `TRADE_EMPTY`/`TRADE_LOAD_ERROR`, `PARTS_EMPTY`/`PARTS_LOAD_ERROR`, `SHOP_EMPTY`/`SHOP_LOAD_ERROR`, `CONTRACT_EMPTY`/`CONTRACT_LOAD_ERROR`, `DECOR_EMPTY`/`DECOR_LOAD_ERROR`, `PLOT_EMPTY`/`PLOT_LOAD_ERROR`, `STATS_EMPTY`/`STATS_LOAD_ERROR`, `BADGES_EMPTY`/`BADGES_LOAD_ERROR`, `TITLES_EMPTY`, `ROLL_EMPTY`/`ROLL_LOAD_ERROR`/`ROLL_TIMEOUT`, `ROUTES_EMPTY`/`ROUTES_LOAD_ERROR`)
  - `tests/test_strings.luau` (registered new sentence keys in `SENTENCE_KEYS` and verified short `<= 80` char wording and punctuation rules)
  - `tests/test_string_keys.luau` (verified full client `Strings.t` / `Strings.fmt` key resolution and canonical panel empty/error keys)
- **Verification:**
  - `stylua --check src` -> exit `0`
  - `selene src` -> `0 errors, 0 warnings, 0 parse errors`
  - `python -u tools/run_tests.py --require-types` -> `PASS test_strings.luau`, `PASS test_string_keys.luau`, `PASS test_ui_contracts.luau`, `types: 0 new`
