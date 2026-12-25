# G123 — `AuctionUi`, `TradeUi` & `ConvoyUi` Hardcoded Strings & SFX Feedback Sweep

**Status:** Complete  
**Date:** 2026-12-25  
**Scope:** `src/client/Strings.luau`, `src/client/AuctionUi.client.luau`, `src/client/TradeUi.client.luau`, `src/client/ConvoyUi.client.luau`, `tests/test_strings.luau`, `tests/test_string_keys.luau`, `tests/test_ui_audio.luau`

## Summary
- **`src/client/Strings.luau`**: Added `38` centralized keys across `AUCTION_*` (`AUCTION_FEE_HINT_FMT`, `AUCTION_BUY_HINT`, `AUCTION_MINE_HINT`, `AUCTION_LOADING_LISTINGS`, `AUCTION_PRICE_PLACEHOLDER`, `AUCTION_SELL_BTN`, `AUCTION_COLLECT_DUE_FMT`, `AUCTION_COLLECT_NONE`, `AUCTION_INVALID_DATA`, `AUCTION_INCOMPLETE_DATA`), `TRADE_*` (`TRADE_TITLE`, `TRADE_ERROR_TITLE`, `TRADE_WITH_FMT`, `TRADE_YOUR_OFFER`, `TRADE_YOUR_OFFER_LOCKED`, `TRADE_THEIR_OFFER_FMT`, `TRADE_THEIR_OFFER_LOCKED_FMT`, `TRADE_LOCK_OFFER`, `TRADE_UNLOCK_OFFER`, `TRADE_LOCK_FIRST`, `TRADE_WAIT`, `TRADE_REMOVE_BTN`, `TRADE_OFFER_BTN`, `TRADE_PARTNER_CHANGED`, `TRADE_HINT_SELECT`, `TRADE_INVITE_FMT`), and `CONVOY_*` (`CONVOY_DONE`, `CONVOY_ORDER_TITLE`, `CONVOY_COMPLETE_TITLE`, `CONVOY_EXPIRED_TITLE`, `CONVOY_BASE_FMT`, `CONVOY_TEAM_BONUS_FMT`, `CONVOY_TEAM_BONUS_CAP_FMT`, `CONVOY_YOUR_SHARE_FMT`, `CONVOY_NO_ITEMS`, `CONVOY_NO_DELIVERIES`, `CONVOY_TOTAL_PAYOUT_FMT`, `CONVOY_BONUS_FMT`, `CONVOY_BONUS_NONE`).
- **`src/client/AuctionUi.client.luau` & `src/client/TradeUi.client.luau`**: Replaced inline hints, button labels, headers, placeholders, and error/invite strings with `Strings.t` / `Strings.fmt`; verified existing `UiKit.wireFeedback` coverage across opener, close, tabs, collect/retry/row actions, lock/confirm, and trade invites.
- **`src/client/ConvoyUi.client.luau`**: Wired `UiKit.wireFeedback(..., "click")` onto `hudChip`, `closeButton`, and `doneButton`, and localized Convoy order/receipt titles, summary labels, empty states, and `Done` button text.
- **Tests**: Updated `tests/test_strings.luau` (`SENTENCE_KEYS` / `ELLIPSIS_OR_SPECIAL_END`), `tests/test_string_keys.luau` (G123 key assertions), and `tests/test_ui_audio.luau` (`AuctionUi`, `TradeUi`, `ConvoyUi` `wireFeedback` checks).

## Verification
- `stylua --check src`: PASS (`exit 0`).
- `selene src`: PASS (`0 errors, 0 warnings, 0 parse errors`).
- `python tools/run_tests.py --require-types`: PASS (`compile: 382 ok, 0 failed`, `require cycles: 0`, `types: 0 new`, `163/163 PASS`).
