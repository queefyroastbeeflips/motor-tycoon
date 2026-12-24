# G84 Result — Auction & Trade Empty/Loading/Error Card & Row Polish

- **Status:** DONE
- **Changed files:**
  - `src/client/TradeAuctionHelper.luau`: added `statusCardIcon(tone)` (`error` -> `Electrical`, `loading` -> `Gear`, `empty` -> `Bundle`) and `rowStrokeWidth(armed)`.
  - `src/client/AuctionUi.client.luau`: migrated `openButton` and banner/armed row states from raw RGB literals to `UiKit.PALETTE` (`P.CARD`, `P.GOLD`, `P.ROW_ACTIVE`, `P.ERROR`, `P.WARN_TEXT`), added `36x36` `IconSheet.createIconBadge` thumbnails on status cards, added rarity `UIStroke` borders + compact phone height adjustments (`112`/`108` px), and wired `UiKit.wireFeedback(..., "click")`.
  - `src/client/TradeUi.client.luau`: migrated raw RGB banner/flash/success colors to `P.CARD`, `P.ROW_ACTIVE`, `P.ERROR`, `P.WARN_TEXT`, `P.SUCCESS_TEXT`, added `IconSheet.createIconBadge` status card thumbnails (compact-width safe), applied rarity `UIStroke` borders (`rowStrokeWidth`), and wired `UiKit.wireFeedback(..., "click")`.
  - `tests/test_trade_auction_ui.luau`: added unit & wiring assertions for `statusCardIcon`, `rowStrokeWidth`, palette tokens, and zero raw RGB / `TweenService` references.
- **Verification:**
  - `stylua --check src`, `selene` (edited files), `python tools/run_tests.py --require-types` -> exit `0` (`PASS test_trade_auction_ui.luau`).
- **Studio Check Needed:**
  - Open `AuctionUi` and `TradeUi` in empty/loading/error and populated states at `360x640` and `1920x1080` to verify `IconSheet` status card badges, rarity `UIStroke` row borders, and crisp legibility.
