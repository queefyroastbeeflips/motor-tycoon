# Result: G22 — Effects Presets

- **Status:** DONE (Stylua, Selene, Luau compile, typecheck, and all 74 offline test suites passed)
- **Changes:**
  - Created [src/shared/Config/Fx.luau](../../../src/shared/Config/Fx.luau) defining `Fx.PRESETS` (`dust`, `sparks`, `smoke`, `moneyPop`, `towBeam`, `levelUp`) plus `qualityMultiplier`, `emitCount`, and `towBeamColor` helpers.
  - Created [src/client/FxPlayer.luau](../../../src/client/FxPlayer.luau) rendering particle bursts, rising `+$` money pop billboards, and glowing `Beam` winch cables with `Debris` cleanup and automatic `Settings` (`lowGraphics`, `reducedMotion`) + `GuiService.ReducedMotionEnabled` scaling (`dust` zeroes out when `lowGraphics = true`, other presets scale down cleanly).
  - Created [src/client/Fx.client.luau](../../../src/client/Fx.client.luau) wired to existing events (`DismantleStep`, `Celebrate`, `WinchState`, `leaderstats.Money`, local driven vehicle velocity/`InMud`/`Condition`); added zero new remotes.
  - Created [tests/test_fx_presets.luau](../../../tests/test_fx_presets.luau) verifying all 6 presets, low-end device scaling, `towBeamColor`, `FxPlayer.play` safety, and zero new remotes.
- **Checks:**
  - `stylua --check src/shared/Config/Fx.luau src/client/FxPlayer.luau src/client/Fx.client.luau`: clean.
  - `selene`: `0 errors`, `0 warnings`, `0 parse errors`.
  - `python -u tools/run_tests.py --require-types`: `compile: 284 ok, 0 failed`, `require cycles: 0`, `types: 0 new`, 74/74 `PASS` (including `PASS test_fx_presets.luau`).
