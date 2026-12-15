# G40 Result — Loading, 4 s Timeout Retry & Empty States

- **Status:** DONE
- **Changed files:**
  - `src/client/Strings.luau` (added `ROLL_EMPTY`, `AUCTION_TIMEOUT_ERROR`, `TRADE_LOAD_ERROR`)
  - `src/client/AuctionUi.client.luau` (uses `Strings.t("LOADING")` on open, `Strings.t("AUCTION_TIMEOUT_ERROR")` after `4 s` timeout, `Strings.t("RETRY")`, and `TradeAuctionHelper.emptyStateText`)
  - `src/client/TradeUi.client.luau` (added `isLoading`, `openTradePending()` 4 s timeout retry state using `Strings.t("TRADE_LOAD_ERROR")`, `Strings.t("LOADING")` status cards, and optional `Retry` card button via `Strings.t("RETRY")` while keeping `TradeAuctionHelper.emptyStateText`)
  - `src/client/RollUi.client.luau` (uses `Strings.t("LOADING")` while loading, `Strings.t("RETRY")` on retry button after `4 s` timeout, and `Strings.t("ROLL_EMPTY")` when no crates are available)
  - `src/client/StatsUi.client.luau` (verified loading `"Loading..."`, `4 s` timeout retry card, `STATS_EMPTY`, and `BadgeHelper.emptyState("empty")`)
  - `tests/test_strings.luau` (registered `ROLL_EMPTY`, `AUCTION_TIMEOUT_ERROR`, `TRADE_LOAD_ERROR` in `SENTENCE_KEYS`)
  - `tests/test_ui_contracts.luau` (added section `6` verifying loading, `4 s` timeout + Retry, and empty-state contracts across `AuctionUi`, `TradeUi`, `RollUi`, `JobsUi`, and `StatsUi`)
- **Verification:**
  - `stylua --check src` -> exit `0`
  - `selene src` -> `0 errors, 0 warnings, 0 parse errors`
  - `python -u tools/run_tests.py --require-types` -> `compile: 291 ok, 0 failed`, `require cycles: 0`, `types: 0 new`, `PASS test_ui_contracts.luau`, `PASS test_strings.luau`, `PASS test_string_keys.luau`, all tests passed.
