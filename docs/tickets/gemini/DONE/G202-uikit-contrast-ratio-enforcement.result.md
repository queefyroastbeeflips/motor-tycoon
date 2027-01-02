# G202 Result: Global `UiKit.contrastRatioColor3` (`>= 4.5:1` / `>= 3.0:1`) Enforcement

## Changes
- `src/client/UiKit.luau`:
  - Added `UiKit.MIN_TEXT_CONTRAST = 4.5` and `UiKit.MIN_CHROME_CONTRAST = 3.0`.
  - Registered `buildPalette` `Color3` tokens in weak lookup table `color3ToRgb` so `UiKit.contrastRatioColor3(a, b)` works cleanly on both Roblox `Color3` `.R/.G/.B` properties and offline test palette objects.
  - Added `UiKit.meetsTextContrast(fg, bg)`, `UiKit.meetsChromeContrast(fg, bg)`, and `UiKit.auditPaletteContrast(palette?)` auditing all surface/foreground, button/text, `ON_GOLD/GOLD`, and UI chrome pairs (`INK`/`TRACK`).
- `tests/test_ui_contrast.luau`:
  - Added G202 runtime contrast enforcement calling `UiKit.auditPaletteContrast`, `UiKit.contrastRatioColor3`, `UiKit.meetsTextContrast`, and `UiKit.meetsChromeContrast` across both `STANDARD_PALETTE` and `COLORBLIND_PALETTE` (including live `UiKit.setColorblindSafe` toggles).

## Verification
- `stylua --check src tests`: 0 failures.
- `selene src`: 0 errors, 0 warnings.
- `luau-compile` + `luau` subset suite (`tests/test_ui_contrast.luau`, `tests/test_ui_contracts.luau`): PASS.
