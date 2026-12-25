# G173: NightWreckMarker & WeatherChip PreferredTextSize (1.4x), CurrentCamera Rebind & Right-Dock Non-Overlap Audit

- **Ticket:** `G173`
- **Status:** Complete
- **Files Changed:**
  - `src/client/NightWreckMarker.client.luau`
  - `src/client/WeatherChip.client.luau`
  - `tests/test_weekly_board.luau`
  - `tests/test_ui_contrast.luau`

## Summary of Fixes
1. **`NightWreckMarker.client.luau` & `WeatherChip.client.luau`:**
   - Replaced `UiKit.MIN_READABLE_TEXT` (11 px) with `UiKit.MIN_BODY_TEXT` (14 px), enabled `TextScaled = true`, `TextTruncate = Enum.TextTruncate.AtEnd`, `Active = false`, `Selectable = false`, `UIPadding`, and `UITextSizeConstraint` (`MinTextSize = 14`, `MaxTextSize = UiKit.fontSize(15)`).
   - Replaced static `updatePosition` with `updateLayout()`, scaling chip height (`28..30` px) within `WeeklyBoardHelper.rightChipOffset` `32` px slot spacing and desktop width (`146..204` px) while keeping `146` px on `360x640` / `640x360` (`640 - 124 - 146 = 370 > 362`) to clear `CosmeticNext` & `LegendGoal`.
   - Fixed leaked `ViewportSize` listener on `Workspace.CurrentCamera` switch by disconnecting `sizeConn`, connected `GuiService:GetPropertyChangedSignal("PreferredTextSize")`, tightened border `UIStroke`, and called `applyPalette()` at startup.
2. **Tests:** Added G173 assertions to `tests/test_weekly_board.luau` and `tests/test_ui_contrast.luau`.
