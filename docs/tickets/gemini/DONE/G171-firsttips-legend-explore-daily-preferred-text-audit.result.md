# G171: FirstTips, LegendGoal, ExploreHud, and DailyChip PreferredTextSize (1.4x) & Compact Clearance Audit

- **Ticket:** `G171`
- **Status:** Complete
- **Files Changed:**
  - `src/client/LegendGoal.client.luau`
  - `src/client/ExploreHud.client.luau`
  - `src/client/DailyChip.client.luau`
  - `tests/test_first_tips.luau`
  - `tests/test_ui_contrast.luau`

## Summary of Fixes
1. **`FirstTips` note:** `src/client/FirstTips.client.luau` does not exist; first-time tips are emitted server-side by `src/server/Services/FirstTipService.luau` using `src/shared/Config/FirstTips.luau` through `NotifyService` -> `HudBar` toast cards. Added compact toast width (`336` px on `360` px viewport) and `1.4x` wrapping validation to `tests/test_first_tips.luau`.
2. **`LegendGoal.client.luau`:** Replaced `UiKit.MIN_READABLE_TEXT` (11 px) with `UiKit.MIN_BODY_TEXT` (14 px), enabled `TextScaled = true`, `TextWrapped = true`, `UIPadding`, and `UITextSizeConstraint`, wired `applyPalette()` + `UiKit.onPaletteChanged()`, and added `Workspace.CurrentCamera` / `ViewportSize` / `PreferredTextSize` layout so `360x640` stacks cleanly below `CosmeticNext` (`y = 326..386 < 522` `HudBar`) and `640x360` sits clear of `MenuToggle`, `MinimapRing`, and `CosmeticNext` (`x = 162..362, y = 6..44 < 50`).
3. **`ExploreHud.client.luau`:** Scaled `chipH` (`28..34` px) and landscape/desktop widths dynamically with `UiKit.textScale()` (`1.4x`) while keeping `14 + minimapSize + 6 + chipH < WeeklyBoardHelper.rightDockTopY(...)` on both `360x640` and `640x360`.
4. **`DailyChip.client.luau`:** Tightened `640x360` width bound (`view.X - leftMargin - 418`) so `DailyChip` clears centered `DriveHud` even when `DriveHud` widens to `180` px at `Largest` (`1.4x`), and called `applyPalette()` at startup.
5. **Tests:** Added G171 assertions in `tests/test_first_tips.luau` and `tests/test_ui_contrast.luau`.
