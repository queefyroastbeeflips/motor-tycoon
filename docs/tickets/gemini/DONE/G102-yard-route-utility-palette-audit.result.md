# G102 Result — Yard & Route Utility Screen Accessibility & Live Palette Audit

**Commit:** `<pending>`

## Changes
- `src/client/BuildUi.client.luau`: Removed stale `local P = UiKit.PALETTE`, `GREY`, and `GREEN` caches; switched `button()`, `refresh()`, and `applyPalette()` (subscribed via `UiKit.onPaletteChanged`) to live `UiKit.PALETTE` tokens (`AMBER`, `BLUE`, `GREEN`, `RED`, `ROW`, `INK`, `TEXT`); added `UITextSizeConstraint` (`MinTextSize = UiKit.MIN_READABLE_TEXT`) to `button()` and `hint`.
- `src/client/DecorUi.client.luau`: Removed `local P = UiKit.PALETTE` and hardcoded colors; wired `applyPalette()` + `UiKit.onPaletteChanged` updating `frame`, `frameStroke`, `titleLabel`, `status`, `close`, and live-re-rendering slot chips & decor rows using `UiKit.PALETTE`; added `UITextSizeConstraint` (`MinTextSize = UiKit.MIN_READABLE_TEXT`) and `TextTruncate.AtEnd`.
- `src/client/PlotAccessUi.client.luau`: Removed `local P = UiKit.PALETTE`; cached `lastRows`, switched rows/buttons to dynamic `UiKit.PALETTE` tokens (`INK`, `GOLD`, `MUTED`, `RED`, `ROW`, `GREEN`, `DISABLED`, `TEXT`), added `applyPalette()` + `UiKit.onPaletteChanged`, and added `UITextSizeConstraint` (`MinTextSize = UiKit.MIN_READABLE_TEXT`) to `text()` and `button()`.
- `src/client/RouteUi.client.luau`: Removed `local P = UiKit.PALETTE`; replaced static `RARITY_COLORS` and hardcoded card colors with `rarityColors()` + live `UiKit.PALETTE` (`BLUE`, `INK`, `GOLD`, `MUTED`, `RED`, `ROW`, `TEXT`), tracked `lastRows`, added `applyPalette()` + `UiKit.onPaletteChanged`, and added `MinTextSize = UiKit.MIN_READABLE_TEXT` constraints.
- `src/client/PartsUi.client.luau`: Removed `local P = UiKit.PALETTE` and hardcoded row colors; added `frameStroke` (`GOLD`), bumped `BarnKeys` hint and recipe/part secondary text max size (`13`/`12` -> `14`) with taller row heights, and wired `applyPalette()` + `UiKit.onPaletteChanged`.
- `tests/test_ui_contrast.luau`: Added G102 static contract checks for `BuildUi`, `DecorUi`, `PlotAccessUi`, `RouteUi`, and `PartsUi` (`UiKit.onPaletteChanged`, no static `local P = UiKit.PALETTE`, and `PartsUi` `MaxTextSize >= 14`).

## Checks
- `stylua` on changed `.luau` files & `stylua --check src`: pending check run.
- `selene` on all 5 client utility scripts: pending check run.
- `python tools/run_tests.py --require-types`: pending check run.
