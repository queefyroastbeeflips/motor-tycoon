# G151 Result: SettingsUi, ReportMenu & ModerationUiHelper PreferredTextSize (1.4x), Wrapping, Scroll-Into-View & 360x640 Audit

## Summary
- Audited `SettingsUi.client.luau`, `ReportMenu.client.luau`, and `ModerationUiHelper.luau` for live `PreferredTextSize` (`1.4x`) text/row resizing, `ScrollingFrame` gamepad scroll-into-view, and `360x640` button-row headroom.

## Changes
- **`src/client/SettingsUi.client.luau`**:
  - Connected `ShopCardHelper.connectScrollIntoView(list, false, 8)` on `SettingsList` so gamepad traversal keeps focused toggle/cycle/redeem rows visible.
  - Tracked all `UITextSizeConstraint` instances (`scaledConstraints`) and added `applyTextScale()` bound to `GuiService:GetPropertyChangedSignal("PreferredTextSize")` updating constraints, `FeedbackLabel.TextSize`, section headers, setting rows, and `resetRow` height (`>= ROW_HEIGHT`).
- **`src/client/ModerationUiHelper.luau`**:
  - Extended `rowLayout(rowWidth, textScale?)` so `1.4x` text scales `nameHeight`, `buttonHeight` (`>= 44 px`), `report`/`mute`/`block` Y offsets, and stacked/inline `rowHeight` while preserving exact `1.0x` geometry.
- **`src/client/ReportMenu.client.luau`**:
  - Connected `ShopCardHelper.connectScrollIntoView(list, false, 6)` on `PlayerList`, passed `UiKit.textScale()` into `ModerationUiHelper.rowLayout`, added `AutomaticSize.Y` wrapping & scaled confirm button heights, and connected `GuiService:GetPropertyChangedSignal("PreferredTextSize")` to `applyTextScale()`.
- **`tests/test_settings.luau` & `tests/test_moderation_ui.luau`**: Added G151 contract and `1.4x` stacked/inline `rowLayout` geometry checks.

## Verification
- `stylua` formatted all 5 modified `.luau` files (`stylua --check src tests` exit `0`).
- `selene src` -> `0 errors, 0 warnings`.
- `python -u tools/run_tests.py --require-types` -> `compile: 382 ok, 0 failed`, `require cycles: 0`, `types: 0 new`, `163/163 PASS`.
