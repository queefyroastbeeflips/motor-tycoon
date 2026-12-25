# G179: AudioFx, SettingsUi & ReportMenu UiKit.MIN_BODY_TEXT (>= 14 px) & Colorblind UIStroke Audit

- **Ticket:** `G179`
- **Status:** Complete
- **Files Changed:**
  - `src/client/AudioFx.client.luau`
  - `src/client/SettingsUi.client.luau`
  - `src/client/ReportMenu.client.luau`
  - `tests/test_settings.luau`
  - `tests/test_ui_audio.luau`

## Summary of Fixes
1. **`AudioFx.client.luau`:** Replaced `UiKit.MIN_READABLE_TEXT` (11 px) with `UiKit.MIN_BODY_TEXT` (`14..22` px), scaled `SoundButton` width (`110..126` px) at `1.4x`, and added a live `UiKit.onPaletteChanged()`-synced `UIStroke` (`pal.GOLD`).
2. **`SettingsUi.client.luau`:** Removed all `UiKit.MIN_READABLE_TEXT` (11 px) floors across `constrainText`, `feedbackLabel`, and `CodeBox` in favor of `UiKit.MIN_BODY_TEXT` (14 px), added `Workspace:GetPropertyChangedSignal("CurrentCamera")` + `ViewportSize` rebind and `1.4x` width scaling (`110..126` px) on `SettingsButton`, and added a live `pal.GOLD` `UIStroke`.
3. **`ReportMenu.client.luau`:** Replaced `UiKit.MIN_READABLE_TEXT` on the opener button with `UiKit.MIN_BODY_TEXT` (`14..20` px).
4. **Tests:** Added G179 checks in `tests/test_settings.luau` and `tests/test_ui_audio.luau`.
