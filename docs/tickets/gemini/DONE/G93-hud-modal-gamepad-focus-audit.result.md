# Result: G93 — HUD Modal Backdrop & Gamepad Focus-Trap Audit

- **Status:** DONE
- **Changes:**
  - [src/client/ConvoyUi.client.luau](../../../src/client/ConvoyUi.client.luau):
    - Added a non-selectable full-screen `ModalBackdrop` (`Active = true`, `Selectable = false`, `ZIndex = 4`) behind `ConvoyPanel` (`ZIndex = 5`), synced with `panel.Visible` so background HUD controls (including `ConvoyChip`) cannot be clicked through the open modal.
    - Explicitly set `scrollList.Selectable = false` and wired deterministic `NextSelectionUp/Down/Left/Right` links via `updateModalFocusLinks()` between `closeButton` and `doneButton` (when in `"receipt"` mode), falling back to `closeButton` if `doneButton` hides while selected.
    - Preserved `UiKit.closeOnB(panel)`, `UiKit.focusOnOpen(panel, ...)` (`SelectionGroup = true`, `SelectionBehavior* = Stop`, and clearing `GuiService.SelectedObject` on close), `--!strict`, `>= 44 px` buttons, and `>= 14 px` primary/button text.
  - [src/client/StatsUi.client.luau](../../../src/client/StatsUi.client.luau):
    - Added a non-selectable full-screen `ModalBackdrop` (`Active = true`, `Selectable = false`, `ZIndex = 4`) behind `frame` (`ZIndex = 5`), synced with `frame.Visible` (while keeping `BadgeEarnedToast` at `ZIndex = 20`).
    - Completed D-pad `NextSelection*` trapping across `statsTabBtn`, `badgesTabBtn`, `close`, `skillsQuickBtn`, `legacyQuickBtn`, every dynamic title row (`titleRows`), and `retryControl` across both `Stats` and `Badges` tabs (including empty/loading/error/loaded states), with `card.Selectable = false` on non-interactive badge cards.
    - Preserved `TitleId` selection across `TitleState` list re-renders, preserved `UiKit.closeOnB(frame)` / `UiKit.focusOnOpen(frame, ...)` focus cleanup on close, and kept all G71 & G82 assertions intact (`skillsQuickBtn.NextSelectionDown`, `legacyQuickBtn.NextSelectionUp`, `ToggleSkills`, `ToggleLegacy`, `LegacyStars`, `SkillRank_`, `TITLES_EMPTY`).
  - [src/client/WeeklyBoard.client.luau](../../../src/client/WeeklyBoard.client.luau):
    - Confirmed non-modal display-only HUD role: explicitly set `label.Active = false` and `label.Selectable = false` (no modal `SelectionGroup` or focus steal) and raised `label.TextSize = 14` while keeping `--!strict`.
  - [tests/test_ui_contracts.luau](../../../tests/test_ui_contracts.luau):
    - Added Section 11 asserting G93 modal backdrop, non-selectable `ScrollingFrame` / badge cards, deterministic `NextSelection*` trapping, `UiKit.closeOnB` / `UiKit.focusOnOpen` wiring on `ConvoyUi` and `StatsUi`, and non-modal `Selectable = false` / `Active = false` / `>= 14 px` invariants on `WeeklyBoard`.
- **Checks:**
  - `stylua --check src` and `stylua --check tests/test_ui_contracts.luau`: exit 0
  - `selene src/client/ConvoyUi.client.luau src/client/StatsUi.client.luau src/client/WeeklyBoard.client.luau`: 0 errors, 0 warnings, 0 parse errors
  - `python -u tools/run_tests.py --require-types`: `compile: 382 ok, 0 failed`, `require cycles: 0`, `types: 0 new`, 163/163 `PASS` (including `test_ui_contracts.luau`, `test_convoy_ui.luau`, `test_pass_ui.luau`, `test_weekly_board.luau`)
