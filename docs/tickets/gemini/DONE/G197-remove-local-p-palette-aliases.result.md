# G197 Result: Eliminate Remaining Top-Level `local P = UiKit.PALETTE` Aliases

## Changes
- Eliminated top-level `local P = UiKit.PALETTE` (and `applyPalette()` reassignments to `P`) across all 4 remaining modules under `src/client/`, migrating all palette token reads directly to live `UiKit.PALETTE.<TOKEN>`:
  - `src/client/AuctionUi.client.luau`
  - `src/client/TradeUi.client.luau`
  - `src/client/ConvoyUi.client.luau`
  - `src/client/ShopCardHelper.luau`
- Updated source-token assertions in `tests/test_trade_auction_ui.luau`, `tests/test_convoy_ui.luau`, and `tests/test_shop_ui.luau` to assert `UiKit.PALETTE.*` tokens and enforce `local P = UiKit.PALETTE == nil`.

## Verification
- Confirmed zero occurrences of `local P = UiKit.PALETTE` across `src/client/*.luau`.
- `stylua --check src tests`: 0 failures.
- `selene src`: 0 errors, 0 warnings.
- `luau-compile` + `luau` subset suite (`tests/test_trade_auction_ui.luau`, `tests/test_convoy_ui.luau`, `tests/test_shop_ui.luau`, `tests/test_ui_contrast.luau`, `tests/test_ui_contracts.luau`): all 5 suites PASS.
