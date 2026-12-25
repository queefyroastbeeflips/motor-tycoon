# G159 Result — Crew, Convoy, Trade & Auction `PreferredTextSize` & `connectScrollIntoView` Audit

- **CrewUi** ([CrewUi.client.luau](file:///C:/Users/Parker/Documents/MotorTycoon/src/client/CrewUi.client.luau)):
  - Added `GuiService` service reference and `applyTextScale()` scaling `title`, `summary`, `wages`, `store`, `hint`, `close`, and `hireTextConstraint.MaxTextSize` dynamically via `UiKit.fontSize(...)`, plus dynamic modal height expansion (`280 + math.round((UiKit.textScale() - 1) * 44)`) while keeping the G90 `hireTextConstraint.MaxTextSize = 16` literal check intact.
  - Connected `GuiService:GetPropertyChangedSignal("PreferredTextSize"):Connect(applyTextScale)`.
- **ConvoyUi** ([ConvoyUi.client.luau](file:///C:/Users/Parker/Documents/MotorTycoon/src/client/ConvoyUi.client.luau)):
  - Wired `ShopCardHelper.connectScrollIntoView(scrollList, false, 8)`.
  - Added `applyTextScale()` updating `chipTop`, `chipBottom`, `titleLabel`, `closeButton`, summary labels, `footerLabel`, `doneButton`, `updateHudChip()`, and re-rendering visible panels on `PreferredTextSize` changes.
- **TradeUi** ([TradeUi.client.luau](file:///C:/Users/Parker/Documents/MotorTycoon/src/client/TradeUi.client.luau)):
  - Wired `ShopCardHelper.connectScrollIntoView(scroller, false, 8)` across `yours`, `theirs`, and `inventory`.
  - Added `applyTextScale()` connected to `PreferredTextSize`, scaling static label/button text sizes and `UITextSizeConstraint.MaxTextSize` values, plus dynamic status/item card height padding (`UiKit.textScale() > 1`) while keeping G92/G141 literal checks intact.
- **AuctionUi** ([AuctionUi.client.luau](file:///C:/Users/Parker/Documents/MotorTycoon/src/client/AuctionUi.client.luau)):
  - Wired `ShopCardHelper.connectScrollIntoView(list, false, 8)`.
  - Added `applyTextScale()` connected to `PreferredTextSize`, scaling `openButton`, `close`, `title`, tabs, `note`, `collect`, dynamic row/status card constraints, and adding `UiKit.textScale()` height padding for 1.4x rows.
- **Tests** ([test_crew_ui.luau](file:///C:/Users/Parker/Documents/MotorTycoon/tests/test_crew_ui.luau), [test_convoy_ui.luau](file:///C:/Users/Parker/Documents/MotorTycoon/tests/test_convoy_ui.luau), [test_trade_auction_ui.luau](file:///C:/Users/Parker/Documents/MotorTycoon/tests/test_trade_auction_ui.luau)):
  - Added G159 contract checks for `PreferredTextSize` live resize, `ShopCardHelper.connectScrollIntoView`, and `UiKit.textScale()` row/panel scaling.
