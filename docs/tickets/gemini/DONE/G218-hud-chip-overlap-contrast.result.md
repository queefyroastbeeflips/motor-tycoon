# G218 Result: LegendGoal, ExploreHud, DailyChip, and CosmeticNext

## Changes
- **Overlap & Multi-Viewport Clearance (`1.4x` `PreferredTextSize = Largest`):**
  - Updated `src/client/LegendGoal.client.luau` desktop layout (`>= 500x500`) to reserve right-side `MinimapRing` + expanded `WeatherChip` width (`up to 204 px`) and dock left if centered width would overlap on medium viewports.
  - Updated `src/client/CosmeticNext.client.luau` to lower desktop `y` (`70 px` at `scale > 1`, `64 px` at `1x`) clear of `LegendGoal` (`36 + 30 = 66`), reserve scaled `NightWreckMarker` width (`up to 204 px`) across `500..1220` and `>= 1220`, and dock left when centered placement would intersect `NightWreckMarker`.
  - Updated `src/client/ExploreHud.client.luau` to enable `TextWrapped = true`, tighten vertical padding at `scale > 1`, and refresh `label.TextSize` live inside `layoutChip()` while keeping bottom `<= 174 < rightDockTopY`.
  - Updated `src/client/DailyChip.client.luau` to refresh `label.TextSize` live and clamp width clear of right boards on narrow `520..700 px` windows.
- **Live Palette & Contrast:** Invoked `applyPalette()` directly after defining it in `ExploreHud.client.luau` and `CosmeticNext.client.luau` alongside `UiKit.onPaletteChanged`, verified zero raw `Color3.fromRGB` literals, and added `G218` clearance and WCAG contrast checks (`>= 4.5:1` text / `>= 3.0:1` stroke across Standard and Colorblind Safe palettes) in `tests/test_legend_contract.luau` and `tests/test_ui_contrast.luau`.

## Verification
- `stylua --check src tests` passed.
- `selene src` passed (`0 errors`, `0 warnings`).
- `python -u tools/run_tests.py --require-types` passed (`382 ok, 0 failed`, `0 new` type errors, all test suites passed).
