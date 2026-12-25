# G125 — `CarShowBoard`, `WeeklyBoard` & `EventResult` Phone `360x640` / `640x360` Stacking & `Strings.luau` Sweep

**Status:** Complete  
**Date:** 2026-12-25  
**Scope:** `src/client/Strings.luau`, `src/client/WeeklyBoardHelper.luau`, `src/client/CarShowBoard.client.luau`, `src/client/WeeklyBoard.client.luau`, `src/client/EventResult.client.luau`, `src/client/MapScreen.client.luau`, `tests/test_weekly_board.luau`, `tests/test_string_keys.luau`, `tests/test_minimap.luau`

## Summary
- **`src/client/Strings.luau` & `src/client/WeeklyBoardHelper.luau`**:
  - Localized `"kg"` (`WEEKLY_HAUL_UNIT`) and `"rescues"` (`WEEKLY_RESCUE_UNIT`) in `WeeklyBoardHelper.buildWeeklyText`.
  - Added `WeeklyBoardHelper.rightBoardWidth` (`172 px` at `360x640`, `184 px` at `640x360`, `200 px` on desktop) and `WeeklyBoardHelper.rightBoardPlacement` so stacked right-edge boards stay inside `640x360` landscape height (`<= 360 px`) by wrapping overflow boards into a clean second column immediately left of column 1 (`-(14 + width + 8)`), while keeping `360x640` portrait single-column clear of `MinimapRing`, `WeatherChip`, and `NightWreckMarker`.
- **`CarShowBoard.client.luau`, `WeeklyBoard.client.luau` & `EventResult.client.luau`**: Wired `Helper.rightBoardPlacement` so each board sizes width responsively and repositions without vertical clipping on `640x360` or `360x640`.
- **`MapScreen.client.luau`**: Adjusted `narrowPortrait` `MapButton` anchor/position from `(1, -14, 0, 166)` to `UDim2.new(0, 130, 1, -102)` (`AnchorPoint = (0, 1)`) so it stays clear of the right-column HUD board stack on `360x640`.
- **Tests**: Added `G125` assertions to `tests/test_weekly_board.luau` (`rightBoardWidth`, `640x360` 2-col wrap, `360x640` stacking), `tests/test_string_keys.luau`, and `tests/test_minimap.luau`.

## Verification
- `stylua --check src`: PASS (`exit 0`).
- `selene src`: PASS (`0 errors, 0 warnings, 0 parse errors`).
- `python tools/run_tests.py --require-types`: PASS (`compile: 382 ok, 0 failed`, `require cycles: 0`, `types: 0 new`, `163/163 PASS`).
