# G210 Result: `WorldArt` & `init.client.luau` (`YardPanel`, `CodexPanel`, `GaragePanel`, `ShopPanel`, `ContractPanel`) `ModalBackdrop`, Focus Restore, & Scroll Headroom

## Changes
- `src/client/init.client.luau`:
  - Added shared `ModalBackdrop` (`Name = "ModalBackdrop"`, `ZIndex = 1`, `BackgroundTransparency = 0.45`, click-to-dismiss, live `UiKit.onPaletteChanged` `INK` sync) across `shopFrame`, `contractFrame`, `codexFrame`, `yardPanel`, and `paintFrame` (`ZIndex = 2`).
  - Added `lastExternalFocus` capture and guarded deferred `GuiService.SelectedObject` restoration (`GuiService.SelectedObject == nil or GuiService.SelectedObject:IsDescendantOf(panel)`) when the last active panel closes, falling back to `panelTriggers[panel]` (`yardButton`, `codexButton`, `paintButton`) cleanly without stealing focus when switching panels.
  - Added `PaddingBottom = UDim.new(0, 12)` (`UIPadding`) on `list` (`ShopPanel`), `yardList` (`YardPanel`), `contractList` (`ContractPanel`), and `codexScroll` (`CodexPanel`), and reset each panel's `ScrollingFrame` `CanvasPosition = Vector2.zero` on open.
- `src/client/WorldArt.client.luau`:
  - Clamped `UiKit.textScale()` safely inside `[1, 1.4]` across `styleGui()` and `applyTextScale()`, and extracted `applyPalette()` cleanly for `UiKit.onPaletteChanged`.
- `tests/test_ui_contracts.luau`:
  - Added G210 assertions verifying `ModalBackdrop`, `lastExternalFocus`, `12 px` `PaddingBottom`, `CanvasPosition = Vector2.zero` reset, and `WorldArt` `[1, 1.4]` text-scale clamp + `applyPalette()`.

## Verification
- `stylua --check src tests`: exit `0`.
- `selene src`: exit `0` (`0 errors, 0 warnings, 0 parse errors`).
- `python -u tools/run_tests.py --require-types`: full suite `163/163 PASS` (`382 ok` compile, `0` require cycles, `0` new type errors).
