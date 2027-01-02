# G181 Result — AuctionUi, TradeUi & ConvoyUi `MIN_BODY_TEXT` & Sub-14 px Cleanup

- Status: DONE
- Files changed:
  - `src/client/AuctionUi.client.luau`
  - `src/client/TradeUi.client.luau`
  - `src/client/ConvoyUi.client.luau`
  - `tests/test_trade_auction_ui.luau`
  - `tests/test_convoy_ui.luau`
- Summary:
  - Replaced all remaining `UiKit.MIN_READABLE_TEXT` (11 px) and literal sub-14 `MinTextSize` / `MaxTextSize` constraints (`9`/`10`/`11`/`12`/`13`) with `UiKit.MIN_BODY_TEXT` (14 px) across `AuctionUi.client.luau` and `TradeUi.client.luau`, widening row/card scale padding and tag pills for 1.4x `PreferredTextSize`.
  - Updated `ConvoyUi.client.luau` (`chipBottom` HUD badge and `addReceiptHeader` column headers) from `11`/`12` px to `UiKit.MIN_BODY_TEXT` (14 px) with `TextScaled = true` and `UITextSizeConstraint` scaling.
  - Added `G181` regression checks in `tests/test_trade_auction_ui.luau` and `tests/test_convoy_ui.luau` enforcing zero `MIN_READABLE_TEXT`, `initPal`, or sub-14 text floors alongside `UiKit.onPaletteChanged` live refresh.
- Verification:
  - `stylua --check src/client/AuctionUi.client.luau src/client/TradeUi.client.luau src/client/ConvoyUi.client.luau tests/test_trade_auction_ui.luau tests/test_convoy_ui.luau`: exit 0.
  - `run_subset.py tests/test_trade_auction_ui.luau tests/test_convoy_ui.luau tests/test_ui_contracts.luau`: `compile: 7 ok`, all 3 suites PASS.
