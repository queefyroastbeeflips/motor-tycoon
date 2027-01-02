# G204 Result: `AuctionUi`, `TradeUi`, `ConvoyUi`, & `CrewUi` Modal Focus Restoration & `360x640` `1.4x` Scroll Headroom

## Changes
- `src/client/CrewUi.client.luau`:
  - Added `Enum.ZIndexBehavior.Sibling`, non-selectable `ModalBackdrop` (`ZIndex = 4`, `frame.ZIndex = 5`), `applyPalette()` backdrop tinting, and `frame:GetPropertyChangedSignal("Visible")` sync.
  - Added `lastExternalFocus` capture on open and deferred `GuiService.SelectedObject` focus restoration on close.
  - Replaced static Y offsets inside `applyTextScale()` with dynamic `1.4x` vertical layout stacking and `UiKit.fit()` height expansion.
- `src/client/AuctionUi.client.luau` & `src/client/TradeUi.client.luau`:
  - Bumped scrolling list `PaddingBottom` from `4 px` to `12 px` for `1.4x` scroll headroom alongside existing `priorFocus` restoration.
- `src/client/ConvoyUi.client.luau`:
  - Added `lastExternalFocus` capture on open and fallback focus restoration before `hudChip`, plus `scrollPad.PaddingBottom = UDim.new(0, 12)` on `scrollList`.
- `tests/test_crew_ui.luau`, `tests/test_trade_auction_ui.luau`, & `tests/test_convoy_ui.luau`:
  - Added G204 checks asserting `ModalBackdrop`, focus restoration, dynamic vertical layout, and `12 px` bottom scroll padding.

## Verification
- `stylua --check src tests`: 0 failures.
- `selene src`: 0 errors, 0 warnings.
- `luau-compile` + `luau` subset suite (`tests/test_trade_auction_ui.luau`, `tests/test_convoy_ui.luau`, `tests/test_crew_ui.luau`, `tests/test_ui_contrast.luau`, `tests/test_ui_contracts.luau`): all 5 suites PASS.
