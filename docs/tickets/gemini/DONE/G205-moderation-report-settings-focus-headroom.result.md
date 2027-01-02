# G205 Result: `ReportMenu`, & `SettingsUi` Modal Backdrop, Focus Restoration & `1.4x` Scroll Headroom

## Changes
- `src/client/ReportMenu.client.luau`:
  - Added `Enum.ZIndexBehavior.Sibling`, non-selectable `ModalBackdrop` (`ZIndex = 4`, `card.ZIndex = 5`), live `applyPalette()` backdrop tinting, and `card:GetPropertyChangedSignal("Visible")` sync.
  - Added `lastExternalFocus` capture on open and deferred `GuiService.SelectedObject` focus restoration on close (falling back to `open` when `openGui.Enabled`).
  - Bumped `listPad.PaddingBottom` to `UDim.new(0, 12)` and reset `list.CanvasPosition = Vector2.zero` on open.
- `src/client/SettingsUi.client.luau`:
  - Added `Enum.ZIndexBehavior.Sibling`, non-selectable `ModalBackdrop` (`ZIndex = 4`, `panel.ZIndex = 5`), live `applyPalette()` backdrop tinting, `lastExternalFocus` capture & deferred focus restoration (falling back to `button`), `list.CanvasPosition = Vector2.zero` reset on open, and `12 px` bottom `UIPadding` on `SettingsList`.
- `tests/test_moderation_ui.luau` & `tests/test_settings.luau`:
  - Added G205 assertions for `ModalBackdrop`, `lastExternalFocus`, and `12 px` bottom scroll padding.

## Verification
- `stylua --check src tests`: 0 failures.
- `selene src`: 0 errors, 0 warnings.
- `luau-compile` + `luau` subset suite (`tests/test_moderation_ui.luau`, `tests/test_moderation.luau`, `tests/test_settings.luau`, `tests/test_ui_contrast.luau`, `tests/test_ui_contracts.luau`): all 5 suites PASS.
