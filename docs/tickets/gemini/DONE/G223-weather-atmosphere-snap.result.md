# G223 Result: DustStorm, RainStorm, and RegionAtmosphere

## Changes
- **Dust & Rain Particle Caps & Restrictive Snaps (`DustStorm.client.luau`, `RainStorm.client.luau`):**
  - Updated `lowGraphics()` in both scripts to honor the player's Settings attribute (`Settings.get(player, "lowGraphics") == true`) in addition to `SavedQualityLevel <= 4`.
  - Added immediate snap (`level = want` / `level = target`, suppressed lightning flashes, and zeroed dust rotation) whenever `Motion.isReduced(player)` is true or `ReducedMotionEnabled` / `Setting_reducedMotion` / `ReducedMotion` / `Setting_lowGraphics` toggles on mid-storm, alongside capped storm particle rates (`MAX_RATE` / `MAX_RAIN_RATE = 700`).
- **Atmosphere & ColorCorrection Instant Snap (`src/client/RegionAtmosphere.client.luau`):**
  - Extracted `snapLook(look)` cancelling active `Atmosphere` and `ColorCorrectionEffect` tweens (`Motion.cancel(atmo)` / `Motion.cancel(cc)`) and snapping visual properties immediately when `ReducedMotion` is active or toggled on mid-fade (`ReducedMotionEnabled`, `Setting_reducedMotion`, `ReducedMotion`).
- **Tests Added:** Added `G223` assertions to `tests/test_region_atmosphere.luau` and `tests/test_weather_config.luau`.

## Verification
- `stylua --check src tests` passed.
- `selene src` passed (`0 errors`, `0 warnings`).
- `python -u tools/run_tests.py --require-types` passed (`382 ok, 0 failed`, `0 new` type errors, all test suites passed).
