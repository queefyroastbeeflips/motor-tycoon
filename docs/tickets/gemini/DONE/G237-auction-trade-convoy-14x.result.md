# G237 Result — `AuctionUi`, `TradeUi` & `ConvoyUi` `360x640`/`640x360` `1.4x` & Focus Wrap Audit

## Summary
Upgraded `src/client/AuctionUi.client.luau`, `src/client/TradeUi.client.luau`, and `src/client/ConvoyUi.client.luau` with `1.4x` text wrapping/truncation, scaled `Retry`/action buttons (`>= 44 px`), horizontal D-pad wrap-around, and ancestor-aware focus restoration checks.

## Changes
- `src/client/AuctionUi.client.luau`: Enabled `TextWrapped = true` / `AtEnd` truncation, expanded `1.4x` row/status-card/Sell-box dimensions, scaled `retry` (`math.round(140 * scale) x 48`), added `close`/`tabOrder` and `box`/`go` D-pad wrap links, and added `isObjectVisible()` focus restore guard.
- `src/client/TradeUi.client.luau`: Added `TextWrapped` / `AtEnd`, expanded `1.4x` `yours`/`theirs`/`inventory` card & `invite` modal dimensions, scaled `retryBtn`, cross-linked `yours`/`inv` + `lock`/`confirm` D-pad focus, and guarded invite/frame `priorFocus` with `isObjectVisible()`.
- `src/client/ConvoyUi.client.luau`: Wrapped/constrained `summaryCard`, `OrderLine` (`rowH` up to `80 px` at `1.4x`), and receipt columns (`48 px` rows at `1.4x`), and replaced single-level `Visible` check with `isObjectVisible()`.
- `tests/test_trade_auction_ui.luau`, `tests/test_convoy_ui.luau`: Added `G237` scaling, truncation, and focus visibility checks.

## Verification
- `stylua --check src tests`: exit `0`; `selene src`: `0 errors`; `luau-compile` & `luau-lsp analyze`: `0` errors.
- `python -u tools/run_tests.py --require-types`: `compile: 382 ok, 0 failed`, `require cycles: 0`, `types: 0 new`, all tests `PASS`.
