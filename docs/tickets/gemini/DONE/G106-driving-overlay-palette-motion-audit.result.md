# G106 — Driving & Overlay HUD Live Palette + Reduced-Motion Audit Result

- **Backlog ID:** `G106`
- **Status:** DONE (`2026-12-25T01:23Z`)

## What Changed

1. **`src/client/DriveHud.client.luau`**
   - Removed static `P`/`INK`/`GOLD`/`GO`/`MUD` captures and hardcoded `Color3.fromRGB(48, 54, 68)` track fill (`pal.TRACK`).
   - Wired `applyPalette()` + `UiKit.onPaletteChanged` and read `UiKit.PALETTE` dynamically inside `RenderStepped` (`pal.AMBER` in mud, `pal.GREEN` otherwise).

2. **`src/client/Loading.client.luau`**
   - Removed static `P` capture and wired `applyPalette()` + `UiKit.onPaletteChanged` ahead of the preload loop so both `LoadingScreen` (`gui.Parent`) and `RespawnFade` (`Curtain`, `Status`) update live under Colorblind Safe.

3. **`src/client/MenuToggle.client.luau`**
   - Removed static `P` capture and hardcoded `Menu` button colors (`pal.BLUE` / `pal.TEXT`), tracking all `SEASON_TILES` buttons and strokes in `applyPalette()` + `UiKit.onPaletteChanged`.

4. **`src/client/Celebrate.client.luau`**
   - Removed static `P` and `COLORS` startup table; built confetti colors from `UiKit.PALETTE` on burst, tracked active banner chrome/glow/title/subtitle for `applyPalette()` + `UiKit.onPaletteChanged`, and passed `{ player = player }` to confetti `Motion.tween`.

5. **`src/client/Combo.client.luau`**
   - Required `UiKit`, replaced hardcoded combo ladder (`GOLD`, `WARN_TEXT`, `INFO_TEXT`, `TEXT`) and `FULL LOAD!` stamp (`ERROR`, `INK`) colors with `UiKit.PALETTE` tokens, and added `applyPalette()` + `UiKit.onPaletteChanged`.
   - Passed `{ player = player }` to `Motion.tween` calls and skipped post-window fade waits when `Motion.isReduced(player)` is true.

6. **`src/client/LapTimer.client.luau`**
   - Removed static `P` capture and wired `applyPalette()` + `UiKit.onPaletteChanged` for `INK` / `GOLD` updates.

7. **`src/client/Sprint.client.luau`**
   - Required `UiKit`, replaced hardcoded stamina/button `Color3.fromRGB(...)` values with `UiKit.PALETTE` (`INK`, `TEXT`, `GREEN`, `AMBER`), and wired `syncColors()` + `UiKit.onPaletteChanged`.

8. **`tests/test_ui_contrast.luau`**
   - Added G106 checks verifying live `UiKit.PALETTE` + `UiKit.onPaletteChanged` across all 7 scripts and `Motion.isReduced(player)` coverage in `Combo.client.luau`.

## Files Changed

- `src/client/DriveHud.client.luau`
- `src/client/Loading.client.luau`
- `src/client/MenuToggle.client.luau`
- `src/client/Celebrate.client.luau`
- `src/client/Combo.client.luau`
- `src/client/LapTimer.client.luau`
- `src/client/Sprint.client.luau`
- `tests/test_ui_contrast.luau`

## Checks Run

- `stylua` + `stylua --check src` -> exit `0`
- `selene` on all 7 G106 client scripts -> exit `0` (`0 errors, 0 warnings, 0 parse errors`)
- `python tools/run_tests.py --require-types` -> exit `0` (`compile: 382 ok, 0 failed`, `require cycles: 0`, `types: 0 new`, `163/163 PASS`)

## Studio QA Needed

- While driving (`DriveHud`, `LapTimer`, `Sprint`) and triggering `Celebrate`, `Combo`, and `MenuToggle` (with `ForceCompact = true`), toggle Colorblind Safe and Reduced Motion -> verify instant palette swaps across speedometer/stamina/timer/banner/stamp colors and instant reduced-motion hides without fades.
