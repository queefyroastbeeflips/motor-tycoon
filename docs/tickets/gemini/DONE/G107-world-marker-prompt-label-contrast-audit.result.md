# G107 — World Marker, Prompt & Label Live Palette / Contrast Audit Result

- **Backlog ID:** `G107`
- **Status:** DONE (`2026-12-25T01:24Z`)

## What Changed

1. **`src/client/Guide.client.luau`**
   - Removed static `P` capture and hardcoded `Color3.fromRGB(255, 205, 60)` on the overhead `pointer`.
   - Wired `overlayPaletteSync` + `applyPalette()` + `UiKit.onPaletteChanged` across off-screen `marker`, `markerStroke`, `TutorialOverlay` (`overlay`, `oStroke`, step/body labels, step dots, `NextStep`, `SkipGuide`), `ringPart`, and `pointer`.
   - Raised `markerLimit.MinTextSize` from `10` -> `UiKit.MIN_READABLE_TEXT`, `marker.TextSize` from `13/14` -> `UiKit.MIN_READABLE_TEXT` (`14`), and `bodyLabel` `MaxTextSize` from `13` -> `UiKit.MIN_READABLE_TEXT` (`14`).

2. **`src/client/GuideBeam.client.luau`**
   - Required `UiKit`, replaced hardcoded `ColorSequence.new(Color3.fromRGB(255, 200, 70))` with `UiKit.PALETTE.GOLD`, and wired `UiKit.onPaletteChanged` to update active `beam.Color`.

3. **`src/client/NightWreckMarker.client.luau`**
   - Removed static `P` capture and hardcoded cyan `Color3.fromRGB(95, 215, 240)` -> replaced with WCAG-AA `UiKit.PALETTE.INFO_TEXT` + `CARD`, raised `TextSize` from `13` -> `UiKit.fontSize(UiKit.MIN_READABLE_TEXT)` (`14`), and wired `applyPalette()` + `UiKit.onPaletteChanged`.

4. **`src/client/WeatherChip.client.luau`**
   - Removed static `P` capture, raised `TextSize` from `13` -> `UiKit.fontSize(UiKit.MIN_READABLE_TEXT)` (`14`), and wired `applyPalette()` + `UiKit.onPaletteChanged` across `CARD`, `TEXT`, and `GOLD` border stroke.

5. **`src/client/WinchMarkers.client.luau`**
   - Removed static `P` capture and hardcoded amber/gold `Color3.fromRGB(255, 190, 60)`, added a crisp `UIStroke` border on `StuckTag` (`pal.GOLD`), and wired `applyPalette()` + `UiKit.onPaletteChanged` across all tracked `Highlight` + `BillboardGui` markers.

6. **`src/client/LabelStyle.client.luau`**
   - Replaced hardcoded `INK = Color3.fromRGB(24, 28, 36)` with `UiKit.PALETTE.INK` (`UiKit.MIN_READABLE_TEXT`), tracked styled dark-ink billboards, and wired `UiKit.onPaletteChanged` to restyle their background live.
   - Inspected `src/client/YardPrompts.client.luau`: pure ProximityPrompt `UIOffset` pinning with zero `Color3`/font properties (left untouched).

7. **`tests/test_ui_contrast.luau`**
   - Added G107 assertions covering live `UiKit.PALETTE` + `UiKit.onPaletteChanged` across all 6 styled scripts, `>= 14 px` text in `NightWreckMarker` and `WeatherChip`, `INFO_TEXT` usage on `NightWreckMarker`, and `UIStroke` presence in `WinchMarkers`.

## Files Changed

- `src/client/Guide.client.luau`
- `src/client/GuideBeam.client.luau`
- `src/client/NightWreckMarker.client.luau`
- `src/client/WeatherChip.client.luau`
- `src/client/WinchMarkers.client.luau`
- `src/client/LabelStyle.client.luau`
- `tests/test_ui_contrast.luau`

## Checks Run

- `stylua` + `stylua --check src` -> exit `0`
- `selene` on all 6 modified client scripts -> exit `0` (`0 errors, 0 warnings, 0 parse errors`)
- `python tools/run_tests.py --require-types` -> exit `0` (`compile: 382 ok, 0 failed`, `require cycles: 0`, `types: 0 new`, `163/163 PASS`)

## Studio QA Needed

- With Guide active (`NewDriver = true`), `Night = true`, `WeatherChip` set, and `Stranded_*` trucks spawned, toggle Colorblind Safe -> verify `Guide` overlay/marker/beam, `NightWreckMarker`, `WeatherChip`, `WinchMarkers` (`StuckTag` `UIStroke` + `Highlight`), and world `BillboardGui` labels update live cleanly.
