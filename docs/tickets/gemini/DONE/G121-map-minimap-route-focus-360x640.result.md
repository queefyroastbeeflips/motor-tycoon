# G121 — `MapScreen` / `Minimap` / `RouteUi` Empty State, Gamepad D-Pad Focus & `360x640` Safe Area

**Status:** Complete  
**Date:** 2026-12-25  
**Scope:** `src/client/MapScreen.client.luau`, `src/client/Minimap.client.luau`, `src/client/RouteUi.client.luau`, `tests/test_minimap.luau`, `tests/test_ui_contracts.luau`

## Summary
- **`MapScreen.client.luau`**:
  - Fixed `layoutButton()` for narrow portrait viewports (`viewX < 500`, such as `360x640`): previously placed `MapButton` off-screen at `x = 370`; now docks `76x44` cleanly at `UDim2.new(1, -14, 0, 166)` beneath `MinimapRing` + `ExploredLabel` and clear of bottom HUD controls.
  - Added `updateHeaderMetrics()` so `HeaderTitle` and `PinReadout` dynamically resize around `ClearPin` (`rightReserved = 218` vs `132`) with zero overlap on `360x640` (`331 px` panel width).
  - Wired deterministic D-pad `NextSelection*` links across active header controls (`ClearPin`, `LegendToggle`, `Close`), `ResetFilters`, and the 6 `Filter_*` legend toggles (`UiKit.wireFocusOrder` in 1-col wide or 2-col narrow grid), set `PinTapSurface.Selectable = false`, wired `UiKit.wireFeedback(..., "click")` across `MapButton`, `LegendToggle`, `ClearPin`, and `Close`, and restored `GuiService.SelectedObject = button` on panel close when `GamepadEnabled`.
- **`Minimap.client.luau`**:
  - Wired `UiKit.wireFeedback(ring, "click")` on `MinimapRing`.
- **`RouteUi.client.luau`**:
  - Added `EmptyRoutesCard` displaying localized `Strings.t("ROUTES_EMPTY")` when `#rows == 0`.
  - Wired `UiKit.wireFeedback(openButton, "click")`, deterministic `close.NextSelection*` trap, and `GuiService.SelectedObject = openButton` focus restoration when `RoutePanel` closes on gamepad.
- **Tests**: Extended `tests/test_minimap.luau` (G121 section) and `tests/test_ui_contracts.luau` (Section 17).

## Verification
- `stylua --check src`: PASS (`exit 0`).
- `selene src`: PASS (`0 errors, 0 warnings, 0 parse errors`).
- `python tools/run_tests.py --require-types`: PASS (`compile: 382 ok, 0 failed`, `require cycles: 0`, `types: 0 new`, `163/163 PASS`).
