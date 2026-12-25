# G165: DriveHud, LapTimer, Sprint, and Headlights PreferredTextSize (1.4x) Live Resize, CurrentCamera Rebind & Compact-Phone Clearance Audit

- **Ticket:** `G165`
- **Status:** Complete
- **Files Changed:**
  - `src/client/DriveHud.client.luau`
  - `src/client/LapTimer.client.luau`
  - `src/client/Sprint.client.luau`
  - `src/client/Headlights.client.luau`
  - `tests/test_hud_polish.luau`
  - `tests/test_ui_contracts.luau`

## Summary of Fixes
1. **`DriveHud.client.luau`:** Fixed `applyTextScale()` computing `UiKit.fontSize(UiKit.MIN_READABLE_TEXT)` (11 px floor!) instead of `UiKit.MIN_BODY_TEXT` (14 px), scaled `panel`, `number`, `unit`, `state`, and `track` dimensions dynamically for `Largest` (`1.4x`) text without clipping (`panelW` 150..180, `panelH` 42..46), widened `centered` cutoff to `size.X < 680` so `640x360` clears the left edge safely, and added `Workspace:GetPropertyChangedSignal("CurrentCamera")` + `ViewportSize` rebind listeners.
2. **`LapTimer.client.luau`:** Scaled `timerH` (`36..42` px) and non-portrait widths (`220..264` px compact, `260..364` px desktop) inside `layoutTimer()` for `Largest` (`1.4x`) while keeping narrow `360x640` width `< 226` px (`MinimapRing` clearance) and `640x360` bottom `146` px (`< 190` px `DriveHud` top).
3. **`Sprint.client.luau`:** Fixed `layoutSprint()` positioning `bar` on portrait narrow screens (`360x640`, `viewport.X < 1530`) at `-134` instead of `-90` so the stamina bar clears lifted `HudBar`, and scaled `RunButton` (`64..70` px on portrait/tablet) and `TextSize` (`14..22` px) smoothly under `1.4x`.
4. **`Headlights.client.luau`:** Scaled `LightsButton` / `HornButton` widths (`64..74` px), heights (`44..48` px), and `TextSize` (`14..21` px) in `layoutTouchButtons()`, computing horizontal (`-(16 + btnW + 8)`) and vertical (`-(170 + runPx + 8)`) offsets dynamically so `Horn`, `Lights`, and `RunButton` maintain `>= 8` px separation at `Largest` (`1.4x`).
5. **Tests:** Added G165 assertions to `tests/test_hud_polish.luau` and `tests/test_ui_contracts.luau`.

## Verification
- Formatted all changed Luau files with `stylua`.
- `selene` clean on all 4 client scripts; full `stylua --check src tests`, `selene src`, and `python -u tools/run_tests.py --require-types` run after parallel subagents settle.
