# G103 Result — HUD Notification & Ambient Banner Live Palette / Reduced-Motion Audit

**Commit:** `<pending>`

## Changes
- `src/client/CosmeticNext.client.luau`: Replaced `local P = UiKit.PALETTE` with `initPal` + `applyPalette()` subscribed to `UiKit.onPaletteChanged` (`INK`, `INFO_TEXT`, `BLUE` stroke); bumped text size to `UiKit.fontSize(UiKit.TYPE_SCALE.BODY)` and height to `26 px`.
- `src/client/DailyChip.client.luau`: Removed `local P = UiKit.PALETTE`, added `applyPalette()` subscribed to `UiKit.onPaletteChanged` (`INK`, `GOLD`), and updated `textLimit.MinTextSize = UiKit.MIN_READABLE_TEXT`.
- `src/client/ExploreHud.client.luau`: Removed `local P = UiKit.PALETTE`; added `applyPalette()` subscribed to `UiKit.onPaletteChanged` (`INK`, `TEXT`).
- `src/client/GoalsBoard.client.luau`: Removed `local P = UiKit.PALETTE`; added `applyPalette()` subscribed to `UiKit.onPaletteChanged` updating `button`, `btnStroke`, `panel`, and `panelStroke` (`INK`, `GOLD`), preserving reduced-motion zero-tween design & `UiKit.closeOnB(panel)`.
- `src/client/HappeningBanner.client.luau`: Switched from hardcoded dark/grey `Color3` values to `UiKit` (`initPal` + `applyPalette()` subscribed to `UiKit.onPaletteChanged` for `INK` & `TEXT`, using `UiKit.FONTS.BODY`), preserving zero-tween design.
- `src/client/RegionWelcome.client.luau`: Switched from hardcoded `Color3` values to `UiKit` (`initPal` + `applyPalette()` registered with `UiKit.onPaletteChanged` prior to the `while true do` loop for `INK` & `GOLD`, using `UiKit.FONTS.BOLD`), preserving zero-tween design.
- `src/client/TownPerks.client.luau`: Removed `local P = UiKit.PALETTE`; added `applyPalette()` subscribed to `UiKit.onPaletteChanged` updating `button`, `btnStroke`, `panel`, and `panelStroke` (`INK`, `GOLD`), preserving zero-tween design & `UiKit.closeOnB(panel)`.
- `src/client/TrialUi.client.luau`: Removed `local P = UiKit.PALETTE`; added `applyPalette()` subscribed to `UiKit.onPaletteChanged` updating `button`, `btnStroke`, and `result` (`GREEN`, `TEXT`, `GOLD`, `CARD`), preserving zero-tween design.
- `tests/test_ui_contrast.luau`: Added G103 static assertions covering all 8 HUD/banner scripts (`UiKit.onPaletteChanged`, no static `local P = UiKit.PALETTE`, and `CosmeticNext` / `DailyChip` typography constraints).

## Checks
- `stylua` on all changed `.luau` files & `stylua --check src`: pending check run.
- `selene` on all 8 client scripts: pending check run.
- `python tools/run_tests.py --require-types`: pending check run.
