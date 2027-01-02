# G201 Result: `PassUi`, `SeasonPassUi`, `SkillsUi`, & `LegacyUi` Modal Backdrop, Focus Restoration & `360x640` Scroll Headroom

## Changes
- `src/client/PassUi.client.luau` & `src/client/SeasonPassUi.client.luau`:
  - Added `Enum.ZIndexBehavior.Sibling`, non-selectable `ModalBackdrop` (`ZIndex = 4`, `frame.ZIndex = 5`), live `applyPalette()` backdrop tinting, and `frame:GetPropertyChangedSignal("Visible")` sync.
  - Added `lastExternalFocus` capture on open and deferred `GuiService.SelectedObject` focus restoration when closed (via `close` button or `UiKit.closeOnB`).
  - Expanded 2-column row height (`bodyPx * 4 + 16`), added bottom `UIPadding` (`12 px`) on `list`, and reset `CanvasPosition = Vector2.zero` on open for `360x640` `PreferredTextSize = Largest` (`1.4x`) scroll headroom.
- `src/client/SkillsUi.client.luau` & `src/client/LegacyUi.client.luau`:
  - Added `lastExternalFocus` capture on open and deferred `GuiService.SelectedObject` focus restoration on close.
  - Added bottom `UIPadding` (`12 px`) on scroll containers (`list` / `bodyScroll`) and bound `Workspace.CurrentCamera` `"ViewportSize"` + `"CurrentCamera"` changes to `applyTextScale()`.
- `tests/test_pass_ui.luau`, `tests/test_skills_ui.luau`, & `tests/test_legacy_ui.luau`:
  - Added G201 assertions for `ModalBackdrop`, focus restoration, `PaddingBottom`, row scaling (`bodyPx * 4 + 16`), and `CurrentCamera` viewport tracking.

## Verification
- `stylua --check src tests`: 0 failures.
- `selene src`: 0 errors, 0 warnings.
- `luau-compile` + `luau` subset suite (`tests/test_pass_ui.luau`, `tests/test_skills_ui.luau`, `tests/test_legacy_ui.luau`, `tests/test_ui_contrast.luau`, `tests/test_ui_contracts.luau`): all 5 suites PASS.
