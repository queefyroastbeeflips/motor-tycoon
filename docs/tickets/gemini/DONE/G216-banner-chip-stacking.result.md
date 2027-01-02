# G216 Result: RegionWelcome, HappeningBanner, NightWreckMarker, and WeatherChip

## Changes
- **Tokens & Palette Sync:** Verified zero raw `Color3.fromRGB` literals across all four HUD components and called `applyPalette()` alongside `UiKit.onPaletteChanged(applyPalette)` in `src/client/RegionWelcome.client.luau` and `src/client/HappeningBanner.client.luau` (matching `NightWreckMarker.client.luau` and `WeatherChip.client.luau`).
- **Multi-Chip Slot Stacking & 1.4x Wrapping:**
  - Enabled `label.TextWrapped = true` and compact vertical padding (`1 px` when `UiKit.textScale() > 1`) in `src/client/WeatherChip.client.luau` and `src/client/NightWreckMarker.client.luau` so 14 px wrapped labels stay inside the 30 px chip height and `32 px` slot pitch on `360x640` and `640x360`.
  - Updated `src/client/HappeningBanner.client.luau` to reserve scaled chip width (`up to 204 px` at `1.4x`) across `view.X < 1220` and desktop (`view.X >= 1220`), docking left when centered placement would intersect `WeatherChip`/`NightWreckMarker` (e.g., `800x600`, `1280x720`).
  - Updated `src/client/RegionWelcome.client.luau` desktop vertical offset (`60 px` at `scale > 1`, `56 px` at `1x`) so it clears the 52 px `1.4x` `HappeningBanner`.
- **Tests Added:** Added `G216` assertions to `tests/test_region_welcome.luau`, `tests/test_happening_ui.luau`, and `tests/test_ui_contrast.luau`.

## Verification
- `stylua --check src tests` passed.
- `selene src` passed (`0 errors`, `0 warnings`).
- `python -u tools/run_tests.py --require-types` passed (`382 ok, 0 failed`, `0 new` type errors, all test files including `test_region_welcome.luau`, `test_happening_ui.luau`, and `test_ui_contrast.luau` passed).
