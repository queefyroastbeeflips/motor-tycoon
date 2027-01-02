# G230 Result — `init.client`, `GuideHelper`, `MapZones` & `UiSkin` Palette Token Migration

## Summary
Migrated the remaining raw UI `Color3.fromRGB` literals across `init.client.luau`, `GuideHelper.luau`, `MapZones.luau`, and `UiSkin.client.luau` to live `UiKit.PALETTE` tokens and `UiKit.onPaletteChanged` listeners while preserving world-VFX particle emitters and cartographic map swatch data.

## Changes
- `src/client/init.client.luau`:
  - Replaced Shop unpinned `Pin` button `Color3.fromRGB(70, 78, 96)` with `currentPal.TRACK`, `ObjectiveLine` with `pal.INK` / `pal.TEXT` / `pal.GOLD` (`applyObjectivePalette()`), `PlacementGhost` with colorblind-safe `pal.GREEN` / `pal.RED`, and `StepToast` with `pal.TRACK` / `pal.GOLD` (`applyStepToastPalette()`). Retained intentional 3D particle emitter colors (`dismantle` sparks, `rain` particles).
- `src/client/GuideHelper.luau`:
  - Replaced static `DEFAULT_HIGHLIGHT_COLOR` with live `UiKit.PALETTE.GOLD` fallback in `GuideHelper.highlightTarget`.
- `src/client/MapZones.luau`:
  - Wired `UiKit.onPaletteChanged(applyPalette)` refreshing UI-aligned tokens in place (`LOCKED_OVERLAY.tintColor = pal.INK`, `mystery` legend & `waypoint` pin `swatchColor = pal.GOLD`) while preserving region/road cartographic data (`ZONES` / `LEGEND` / `PIN_TYPES`), and added `MapZones.swatchContrast(swatch, surface?)`.
- `src/client/UiSkin.client.luau`:
  - Replaced `Color3.fromRGB(bottom, bottom, bottom)` in `sheen()` with `Color3.new(shade, shade, shade)` grayscale scaling.
- `tests/test_ui_contrast.luau`, `tests/test_map_zones.luau`, `tests/test_guide.luau`: Added `G230` checks verifying `init.client`, `GuideHelper`, `UiSkin`, and `MapZones` live palette tokens and contrast helper.

## Verification
- `stylua --check src tests`: exit `0`.
- `selene src`: `0 errors`, `0 warnings`, `0 parse errors`.
- `python -u tools/run_tests.py --require-types`: `compile: 382 ok, 0 failed`, `require cycles: 0`, `types: 0 new`, all tests passed (`PASS test_ui_contrast.luau`, `PASS test_map_zones.luau`, `PASS test_guide.luau`).
