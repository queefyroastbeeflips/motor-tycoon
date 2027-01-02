# G215 Result: `DriveHud`, `WinchUi`, `Sprint`, & `Headlights` Touch-Zone Contrast & `1.4x` Meter Headroom

## Changes
- `src/client/WinchUi.client.luau`:
  - Switched `hook` (`HOOK (Z)`) button from `AMBER` to `UiKit.PALETTE.GOLD` + `UiKit.PALETTE.ON_GOLD` (`>= 10.9:1` WCAG contrast vs `~4.4:1` on `AMBER` in both Standard and Colorblind Safe palettes) with `UiKit.PALETTE.INK` stroke.
  - Added `barStroke` (`UiKit.PALETTE.MUTED` on `TRACK`) around the tension meter bar and raised `titleH` / `btnH` upper headroom clamps (`[22, 28]` / `[46, 52]`) for `1.4x` `Largest` scaling.
- `src/client/DriveHud.client.luau`:
  - Raised `panelH` upper clamp from `46` to `48 px` at `1.4x` text scale and kept `panelStroke.Color` synchronized frame-by-frame with `muddy` (`pal.AMBER` vs `pal.GOLD`) inside `RenderStepped`.
- `src/client/Sprint.client.luau` & `src/client/Headlights.client.luau`:
  - Raised touch button `UIStroke` thickness to `2 px` (`Transparency = 0.15`) for clear separation over bright/muddy backgrounds, and highlighted `Headlights` `LightsButton` (`pal.ROW_ACTIVE` vs `pal.INK`) when vehicle headlights are active.
- `tests/test_hud_polish.luau` & `tests/test_winch_ui.luau`:
  - Added G215 assertions verifying `DriveHud` live muddy border sync, `Sprint`/`Headlights` `2 px` touch strokes, and `WinchUi` button/meter `>= 4.5:1` text and `>= 3.0:1` chrome contrast across `STANDARD_PALETTE` and `COLORBLIND_PALETTE`.

## Verification
- `stylua --check src tests`: exit `0`.
- `selene src`: exit `0` (`0 errors, 0 warnings, 0 parse errors`).
- `python -u tools/run_tests.py --require-types`: full suite `163/163 PASS` (`382 ok` compile, `0` require cycles, `0` new type errors).
