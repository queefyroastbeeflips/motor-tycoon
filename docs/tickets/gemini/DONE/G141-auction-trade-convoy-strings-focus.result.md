# G141 — AuctionUi, TradeUi & ConvoyUi Strings.t Completeness & Error/Retry Focus Recovery

## Summary
Centralized remaining user-facing UI, validation, status, error, and empty-state copy in `TradeAuctionHelper.luau`, `AuctionUi.client.luau`, `TradeUi.client.luau`, and `ConvoyUi.client.luau` through `Strings.luau`, and fixed gamepad focus recovery on error/empty `Retry` states and modal close across all three screens.

## Changes
- `src/client/Strings.luau`: Added 77 `TRADE_*`, `AUCTION_*`, `CONVOY_*`, and `ERROR_*` localization keys covering `TradeAuctionHelper`, loading/timeout/error banners, receipt headers/tags, and convoy order timer/footer text.
- `src/client/TradeAuctionHelper.luau`: Switched `confirmState`, `cancelPromptState`, `validateSellPrice`, `formatAuctionRow`, `formatErrorBanner`, and `emptyStateText` to `Strings.t` / `Strings.fmt`.
- `src/client/AuctionUi.client.luau`: Replaced remaining hardcoded status/error text (`AUCTION_SENDING`, `AUCTION_LOAD_ERROR_TITLE`, `AUCTION_FETCHING`, `AUCTION_NOTHING_TO_COLLECT`), generalized `isGamepadActive()`, preserved `retryBtn` / tab / row focus recovery across re-renders, and restored `priorFocus` (or `openButton`) on close.
- `src/client/TradeUi.client.luau`: Replaced remaining hardcoded error/loading/timeout copy (`TRADE_OFFER_UNAVAILABLE`, `TRADE_SESSION_LOAD_FAIL`, `TRADE_WAIT_SESSION`, `TRADE_WAIT_PARTNER_DATA`, `TRADE_FETCHING_ITEMS`, `TRADE_UPDATING_LOCK`, `TRADE_LOCK_TIMEOUT`, `TRADE_CONFIRMING`, `TRADE_CONFIRM_TIMEOUT`, `TRADE_INVALID_DATA`), generalized `isGamepadActive()`, and restored `priorFocus` on close.
- `src/client/ConvoyUi.client.luau`: Localized receipt headers/tags/settled labels and open-order timer/footer via `Strings.t` / `Strings.fmt`, and restored gamepad focus back to `hudChip` on panel close.
- `tests/test_trade_auction_ui.luau`, `tests/test_convoy_ui.luau`, `tests/test_string_keys.luau`: Added G141 key resolution, helper string coverage, and focus recovery contract assertions.

## Checks
- `stylua` + `selene` on changed files + `python -u tools/run_tests.py --require-types` (full post-batch run once G142/G143/G144 finish).
