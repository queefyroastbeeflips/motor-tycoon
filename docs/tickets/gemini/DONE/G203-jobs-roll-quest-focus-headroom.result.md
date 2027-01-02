# G203 Result: `JobsUi`, `RollUi`, & `QuestUi` Modal Backdrop, Focus Restoration & `360x640` Scroll Headroom

## Changes
- `src/client/JobsUi.client.luau`, `src/client/RollUi.client.luau`, & `src/client/QuestUi.client.luau`:
  - Added `Enum.ZIndexBehavior.Sibling` (for `RollUi` & `QuestUi`, matching `JobsUi`) and non-selectable `ModalBackdrop` (`ZIndex = 4`, `frame.ZIndex = 5`), live `applyPalette()` backdrop tinting, and `frame:GetPropertyChangedSignal("Visible")` sync.
  - Added `lastExternalFocus` capture on open and deferred `GuiService.SelectedObject` focus restoration on close.
  - Added `listPad.PaddingBottom = UDim.new(0, 12)` (`RollUi` bumped from `8`, `JobsUi` & `QuestUi` newly added) plus `list.CanvasPosition = Vector2.zero` on open (`QuestUi`).
- `tests/test_jobs_ui.luau` & `tests/test_quest_ui.luau`:
  - Added G203 checks asserting `ModalBackdrop`, `lastExternalFocus` / `SelectedObject` restore, and `PaddingBottom` scroll headroom across `JobsUi`, `RollUi`, and `QuestUi`.

## Verification
- `stylua --check src tests`: 0 failures.
- `selene src`: 0 errors, 0 warnings.
- `luau-compile` + `luau` subset suite (`tests/test_jobs_ui.luau`, `tests/test_quest_ui.luau`, `tests/test_ui_contrast.luau`, `tests/test_ui_contracts.luau`): all 4 suites PASS.
