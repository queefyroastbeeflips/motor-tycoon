# G150 Result: StatsUi & Badges/Titles PreferredTextSize & Gamepad Scroll-Into-View Audit

## Summary
- Audited `src/client/StatsUi.client.luau` for live `PreferredTextSize` (`Largest` 1.4x) scaling and gamepad D-pad `scrollIntoView` across Stats summary cards, Titles list, and Badges grid.

## Changes
- **`src/client/StatsUi.client.luau`**:
  - Connected `ShopCardHelper.connectScrollIntoView` on `bodyScroll` and `badgeScroll` so gamepad navigation through `TitleRows`, Season quick buttons, and Retry cards keeps focused rows in view while keeping ScrollingFrames and Badge cards non-selectable.
  - Scaled `applyBadgeGridMetrics()` `cellHeight`, badge card text constraints (`embLim`, `lockLim`, `nameLim`, `descLim`, `progLim`), and title row heights (`math.max(44, UiKit.fontSize(26) + 16)`) with `UiKit.textScale()` / `UiKit.fontSize(...)`.
  - Added `applyTextScale()` bound to `GuiService:GetPropertyChangedSignal("PreferredTextSize")` updating tabs, header counters, stat cards, quick buttons, and re-rendering open lists live.
- **`tests/test_badges_ui.luau` & `tests/test_ui_contracts.luau`**: Added G150 contract checks verifying `PreferredTextSize` rescaling and `connectScrollIntoView` wiring on `bodyScroll` & `badgeScroll`.

## Verification
- `stylua` formatted all 3 modified `.luau` files (`stylua --check src tests` exit `0`).
- `selene src` -> `0 errors, 0 warnings`.
- `python -u tools/run_tests.py --require-types` -> `compile: 382 ok, 0 failed`, `require cycles: 0`, `types: 0 new`, `163/163 PASS`.
