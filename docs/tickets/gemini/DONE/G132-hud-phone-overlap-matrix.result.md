# G132 — `HudBar`, `Guide`, `Celebrate`, `Combo`, `DailyChip` & `WeatherChip` Phone Safe-Area Matrix

**Status:** Complete  
**Date:** 2026-12-25  
**Scope:** `src/client/DailyChip.client.luau`, `src/client/Guide.client.luau`, `src/client/Celebrate.client.luau`, `tests/test_hud_polish.luau`

## Summary
- **`src/client/DailyChip.client.luau`**: Dynamically narrows chip width to `math.clamp(view.X - 200, 130, 230)` (`160 px` at `360x640`) when `view.X < 520` so `DailyChip` (`x = 12..172`) never overlaps right-column chips/boards (`x >= 174`).
- **`src/client/Guide.client.luau`**: Anchors the narrow-portrait (`view.X < 460`) tutorial overlay top-left (`AnchorPoint = (0, 0)`, `x = 10`, width `164..212 px`, `y = 100..200`) so it clears `MinimapRing` (`x = 226..346`), `ExploredLabel`, `DailyChip`, and `GoalsButton` on `360x640`.
- **`src/client/Celebrate.client.luau`**: Adapts banner height (`84 px` when `view.Y < 500`), max width (`view.X - 28` on `< 500 px`), and `goalY` (`58` on `640x360`, `140` on `360x640`, `170` on desktop) so unlock banners never collide with bottom HUD bars or landscape board stacks.
- **`Combo.client.luau`, `WeatherChip.client.luau` & `HudBar.luau`**: Audited `360x640` / `640x360` widths (`Combo <= 300 px`, `WeatherChip` via `rightChipOffset`, `HudBar` via `hudMetrics`) and added a Section 7 safe-area matrix in `tests/test_hud_polish.luau`.

## Verification
- `stylua --check src`: PASS (`exit 0`).
- `selene src`: PASS (`0 errors, 0 warnings, 0 parse errors`).
- `python tools/run_tests.py --require-types`: PASS (`compile: 382 ok, 0 failed`, `require cycles: 0`, `types: 0 new`, `163/163 PASS`).
