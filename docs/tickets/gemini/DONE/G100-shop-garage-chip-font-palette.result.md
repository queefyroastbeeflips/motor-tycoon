# G100 Result — Shop & Garage Secondary Chip/Badge `>=14 px` Font & Live Palette Audit

**Commit:** `<pending>`

## Changes
- `src/client/init.client.luau`:
  - Raised Shop `ShopCount` (`12 -> 14`, resized `88x28` clearing `closeButton`), `Filter_*` `chipLimit` (`13 -> 14`, widened `"all"`/`"affordable"`/`other` chips to `64`/`104`/`88`), `RarityBadge` (`11 -> 14`, resized `88x22`), `KindTag` (`12 -> 14`, resized `20 px` tall), shop row `req`/`blurb` lines (`12`/`11` -> `14`, slightly taller row heights to avoid clipping), and contract row `sub` (`13 -> 14`).
  - Updated `panelLook` to return `UIStroke` and read live `UiKit.PALETTE`, and wired `UiKit.onPaletteChanged` for `shopFrame` (`shopStroke`, `title`, `shopCount`, `closeButton` + live `renderShop`) and `hudToggle`.
- `src/client/GarageInspect.luau`:
  - Raised all secondary text size constraints `< 14` up to `14 px` (`makeSectionHeader`, status card subtitle, turntable `angleLbl`, `TurnLeftBtn` / `TurnAutoBtn` / `TurnRightBtn`, stat bar labels/values & `towVal`, `ConditionHintCard` message, `partSummary`, `tierPill`, `Swatch*`, `Skin_*`, `skinPreviewBar` title/note, rename note, and `SeasonMenusSection` menu buttons).
  - Updated `UiKit.onPaletteChanged` in `mount` to refresh `panel.BackgroundColor3`, `title.TextColor3`, `close`, and `panel` `UIStroke.Color` alongside live `refresh()`.
- `tests/test_ui_contracts.luau` & `tests/test_garage_inspect.luau`:
  - Added Section 13 in `test_ui_contracts.luau` and `< 14 px` constraint check in `test_garage_inspect.luau`.

## Checks
- `stylua src/client/init.client.luau src/client/GarageInspect.luau tests/test_ui_contracts.luau tests/test_garage_inspect.luau` & `stylua --check src`: pending check run.
- `selene src/client/init.client.luau src/client/GarageInspect.luau`: pending check run.
- `python tools/run_tests.py --require-types`: pending check run.
