# G214 Result: `MapScreen` & `Minimap` Live Colorblind Tokens & `1.4x` Legend Scroll Headroom

## Changes
- `src/client/Minimap.client.luau`:
  - Replaced hardcoded `WILD_COLOR`, raw `ring.BackgroundColor3` (`Color3.fromRGB(28, 32, 42)`), and raw wreck dot fill (`Color3.fromRGB(170, 170, 175)`) with `UiKit.PALETTE.INK` / `UiKit.PALETTE.MUTED` and a live colorblind-aware `wildColor()` helper updated inside `applyPalette()` and `updateZoneAccent()`.
- `src/client/MapScreen.client.luau`:
  - Replaced raw `Color3.fromRGB` UI tokens (`shackleStroke`, landmark `pin`, `YouDot` red, `WreckMarker_*` dots, and `Open Region` legend swatch) with live `UiKit.PALETTE` tokens (`TEXT`, `INFO_TEXT`, `ERROR` + `INK` stroke, `MUTED`, `GREEN`) and updated `applyPalette()` so `YouDot`, `canvas`, and the `Open Region` legend swatch recolor live when toggling Colorblind Mode.
  - Added `legendScrollPad.PaddingBottom = UDim.new(0, 12)` + `12 px` `CanvasSize` bottom headroom on `LegendScroll`, widened `wideMode` legend row height (`rowH`) to `ceil(legendLblPx * 2.1 + 8)` when `textScale > 1.05` (`1.4x`), and reset `legendScroll.CanvasPosition = Vector2.zero` on open.
- `tests/test_minimap.luau` & `tests/test_map_zones.luau`:
  - Added G214 assertions verifying `Minimap` wreck-dot `MUTED` on `INK` `>= 4.5:1` contrast across both palettes, raw RGB removal, `MapScreen` live palette syncing (`YouDot` `pal.ERROR`, open-region legend `pal.GREEN`), and `12 px` `LegendScroll` headroom.

## Verification
- `stylua --check src tests`: exit `0`.
- `selene src`: exit `0` (`0 errors, 0 warnings, 0 parse errors`).
- `python -u tools/run_tests.py --require-types`: full suite `163/163 PASS` (`382 ok` compile, `0` require cycles, `0` new type errors).
