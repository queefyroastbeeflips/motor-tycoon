# G145 Result: Shop, GarageInspect, YardPanel, CodexPanel & PaintPanel PreferredTextSize Live Resize & Gamepad Scroll-Into-View Audit

## Summary
- Implemented live `GuiService.PreferredTextSize` text/container scaling and D-pad/gamepad `SelectionGained` scroll-into-view across Shop, Garage/Paint (`GarageInspect`), `YardPanel`, `CodexPanel`, and `ContractList`.
- Extracted shared helpers in `ShopCardHelper` so card height scaling and `ScrollingFrame` focus-scrolling share one tested path without duplicating offset math.

## Changes
- **`src/client/ShopCardHelper.luau`**:
  - Extended `ShopCardHelper.mobileMetrics(viewportW?, viewportH?, textScaleOverride?)` to compute `textScale`, `minTextSize`, scaled `filterBarHeight`, `filterChipHeight`, `resetButtonHeight`, `buyButtonHeight`, `emptyCardHeight`, `rowHeight`, and `compactRowHeight` while keeping `>= 44 px` touch targets.
  - Added `ShopCardHelper.scaledRowHeight(...)`, pure numeric `ShopCardHelper.scrollIntoViewOffset(...)`, and `ShopCardHelper.connectScrollIntoView(scrollFrame, horizontal?, padding?)` wiring `SelectionGained` on existing and dynamically added descendants.
- **`src/client/GarageInspect.luau`**:
  - Scaled `makeText`, `makeActionButton`, and `RenameBox` `UITextSizeConstraint.MaxTextSize` values plus `makeSectionHeader`, `renameCard`, and `SeasonMenusSection` cell heights via `UiKit.fontSize(...)`.
  - Connected `ShopCardHelper.connectScrollIntoView(body, false, 8)` and a live `GuiService:GetPropertyChangedSignal("PreferredTextSize")` handler in `GarageInspect.mount(...)` to rescale header/close constraints and rebuild `body` live when visible.
- **`src/client/init.client.luau`**:
  - Updated `renderShop` to use `ShopCardHelper.mobileMetrics(...)` and `ShopCardHelper.scaledRowHeight(...)`, resizing `filterBar`, `list`, filter chips, card lines, rarity/kind badges, buy buttons, and empty-shop cards for `PreferredTextSize`.
  - Scaled `refreshYardList` row heights/labels (`YardPanel`), `renderCodex` section headers and grid tile heights (`CodexPanel`), connected `ShopCardHelper.connectScrollIntoView` across `filterBar`, `list`, `yardList`, `contractList`, `codexTabRow`, and `codexScroll`, and wired `GuiService:GetPropertyChangedSignal("PreferredTextSize")` to `applyPanelTextScale()`.
- **`tests/test_shop_ui.luau` & `tests/test_garage_inspect.luau`**: Added unit and source-contract coverage for `mobileMetrics(..., 1.4)`, `scaledRowHeight`, `scrollIntoViewOffset`, `connectScrollIntoView` wiring, and `PreferredTextSize = Largest` header/constraint scaling in `GarageInspect.refreshBody`.

## Verification
- `stylua` formatted all modified `.luau` files cleanly (`stylua --check src tests` exit `0`).
- `selene src` -> `0 errors, 0 warnings`.
- `python -u tools/run_tests.py --require-types` -> `compile: 382 ok, 0 failed`, `require cycles: 0`, `types: 0 new`, `163/163 PASS`.
