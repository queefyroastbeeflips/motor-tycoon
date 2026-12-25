# G137 — Starter, MenuToggle & BuildUi Gamepad Focus Restore & 360x640 Thumb-Zone Clearance Audit

## Summary
Audited `src/client/Starter.client.luau`, `src/client/MenuToggle.client.luau`, and `src/client/BuildUi.client.luau` for gamepad D-pad navigation, focus restoration on close, `360x640` / `640x360` phone thumb-zone clearance, and `>= 14 px` text compliance.

## Changes
- `src/client/Starter.client.luau`:
  - Saved `priorFocus = GuiService.SelectedObject` when `Welcome` opens and restored focus (`priorFocus` or `HelpButton`) on close when using gamepad or keyboard; locked `Go` D-pad navigation (`NextSelectionUp/Down/Left/Right = go`) and `HelpButton.NextSelectionUp = help`.
  - Updated compact phone detection (`isCompactViewport`) to include `360x640` portrait (`ViewportSize.X < 500 or ViewportSize.Y < 500`) so `Codex`/`Paint`/`Map` stay clear of opening prompts on narrow phones.
  - Raised `pop` cash popup offset on compact touch screens (`-156` to `-226`) clear of the bottom thumbstick/jump zone and scaled popup / `?` button font sizes with `UiKit.fontSize`.
- `src/client/MenuToggle.client.luau`:
  - Added sorted D-pad navigation (`UiKit.wireFocusOrder`) across visible `MenuGrid` tiles (`menu.NextSelectionDown` wired to first tile), saved `priorFocus`, and restored `GuiService.SelectedObject` back to `menu` (or `priorFocus`) when collapsing via `Menu`, tile click, or `ButtonB`.
  - Adapted `MenuGrid` column count and width for `640x360` landscape (`5` columns above bottom thumb zone) vs `360x640` portrait (`3` columns inside viewport width).
  - Upgraded tile `UITextSizeConstraint.MinTextSize` from `11` to `UiKit.MIN_BODY_TEXT` (`14 px`) and scaled `menu.TextSize` with `UiKit.fontSize(18)`.
- `src/client/BuildUi.client.luau`:
  - Wired `UiKit.focusOnOpen(bar, ...)` and deterministic `UiKit.wireFocusOrder` links across both `pieceRow` (`pieceButtons`, `More`, `Remove`) and `actionRow` (`Turn`, `Level`, `Place`, `Done`), saved `priorFocus` in `start()`, and restored `GuiService.SelectedObject` (`priorFocus` or `Build` button `open`) in `stop()`.
  - Fixed `compact` check to include `size.X < 500` so `360x640` portrait places `Build` (`92x44` at `(160, 56)`) clear of the bottom-left touch thumbstick, clamped `barLimit.MaxSize` to viewport width, lifted compact touch `bar` offset, connected `CurrentCamera` swap handling, and raised `MinTextSize` from `UiKit.MIN_READABLE_TEXT` (11 px) to `UiKit.MIN_BODY_TEXT` (14 px).
- `tests/test_ui_contracts.luau`: Added G137 assertions covering focus restore, D-pad wiring, `>= 14 px` text, and `360x640` / `640x360` thumb-zone clearance across all three scripts.

## Checks
- `stylua` + `selene` + `luau-compile` + `python tools/run_tests.py --require-types` (run cleanly once parallel G138/G139 batch converges).
