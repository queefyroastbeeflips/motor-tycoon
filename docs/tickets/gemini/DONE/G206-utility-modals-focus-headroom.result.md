# G206 Result: `DecorUi`, `PartsUi`, `PlotAccessUi`, & `RouteUi` Modal Backdrop, Focus Restoration & `1.4x` Scroll Headroom

## Changes
- `src/client/DecorUi.client.luau`, `src/client/PartsUi.client.luau`, `src/client/PlotAccessUi.client.luau`, & `src/client/RouteUi.client.luau`:
  - Added `Enum.ZIndexBehavior.Sibling`, non-selectable `ModalBackdrop` (`ZIndex = 4`, `frame.ZIndex = 5`), live `applyPalette()` backdrop tinting, and `frame:GetPropertyChangedSignal("Visible")` sync.
  - Added `lastExternalFocus` capture on open and deferred `GuiService.SelectedObject` focus restoration on close (`RouteUi` falls back to `openButton` when gamepad is enabled and no prior external target exists).
  - Added `PaddingBottom = UDim.new(0, 12)` on each modal `ScrollingFrame` and expanded `PartsUi`/`PlotAccessUi` `applyTextScale()` vertical list offsets for `1.4x` `PreferredTextSize` headroom.
  - Audited `BuildUi.client.luau` (`bar` is intentionally non-modal world placement HUD and already wires `priorFocus` + `applyTextScale`).
- `tests/test_ui_contracts.luau`:
  - Added G206 assertions covering `ModalBackdrop`, `lastExternalFocus`, and `12 px` bottom scroll padding across all 4 modal scripts.

## Verification
- `stylua --check src tests`: 0 failures.
- `selene src`: 0 errors, 0 warnings.
- `luau-compile` + `luau` subset suite (`tests/test_ui_contracts.luau`, `tests/test_ui_contrast.luau`, `tests/test_recipes.luau`): all 3 suites PASS.
