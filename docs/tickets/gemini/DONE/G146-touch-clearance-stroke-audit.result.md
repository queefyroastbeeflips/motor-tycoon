# G146 Result: DriveHud, WinchUi, Headlights & Sprint Compact Touch Clearance & High-Contrast Stroke Audit

## Summary
- Audited `DriveHud.client.luau`, `WinchUi.client.luau`, `Headlights.client.luau`, and `Sprint.client.luau` for bottom-right jump/gas touch clearance (`360x640` / `640x360`), live `PreferredTextSize` scaling, `>= 14 px` minimum readable text, and high-contrast `UIStroke` borders synchronized with `UiKit.onPaletteChanged`.

## Changes
- **`src/client/DriveHud.client.luau`**: Added bordered `panelStroke` (`UIStroke`, `1.5 px`) tinted via `applyPalette()`, raised `unit` (`MPH`) and `state` (`MUD`/`REV`) text size from `12 px` to `>= UiKit.MIN_READABLE_TEXT` (`14 px`), added `applyTextScale()` on `PreferredTextSize`, and invoked `applyPalette()` at startup while keeping `-124` narrow/compact vertical clearance below `LapTimer`/`RegionWelcome`.
- **`src/client/WinchUi.client.luau`**: Added `addStroke(...)` (`1.5 px` border `UIStroke`) on `panel`, `hook`, `reel`, and `drop` updated in `applyPalette()` / `syncMeters()`, added live `PreferredTextSize` scaling (`applyTextScale`), and sized `panel` (`248x106` centered on compact touch) clear of bottom-right touch controls.
- **`src/client/Headlights.client.luau`**: Added border `UIStroke`s on `LightsButton` and `HornButton` tinted in `applyPalette()`, added `layoutTouchButtons()` bound to `ViewportSize` (`CurrentCamera` rebind) and `PreferredTextSize` (`>= 14 px`), placing `LightsButton` at `(1, -16, 1, -160)` and `HornButton` at `(1, -88, 1, -160)` on compact touch landscape (clear of `-148` gas/jump and top-right HUD boards with an `8 px` horizontal gap) and `(-24, -242)`/`(-96, -242)` on taller viewports.
- **`src/client/Sprint.client.luau`**: Added high-contrast border `UIStroke`s on `bar` and `RunButton` updated in `syncColors()` / `applyPalette()`, added `layoutSprint()` bound to `ViewportSize` and `PreferredTextSize` (`>= 14 px`), clearing bottom-right jump (`-158` compact touch, `-170` portrait/standard) and compact narrow `HudBar` (`bar` `-134` compact touch).
- **`tests/test_ui_contrast.luau` & `tests/test_winch_ui.luau`**: Added G146 contract and viewport clearance assertions across all four HUD scripts.

## Verification
- `stylua` formatted all 6 modified `.luau` files cleanly (`stylua --check src tests` exit `0`).
- `selene src` -> `0 errors, 0 warnings`.
- `python -u tools/run_tests.py --require-types` -> `compile: 382 ok, 0 failed`, `require cycles: 0`, `types: 0 new`, `163/163 PASS`.
