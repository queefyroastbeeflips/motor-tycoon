# G178: Celebrate & Combo UiKit.MIN_BODY_TEXT (>= 14 px) & 360x640 / 640x360 Clearance Audit

- **Ticket:** `G178`
- **Status:** Complete
- **Files Changed:**
  - `src/client/Celebrate.client.luau`
  - `src/client/Combo.client.luau`
  - `tests/test_hud_polish.luau`
  - `tests/test_motion.luau`

## Summary of Fixes
1. **`Celebrate.client.luau`:**
   - Replaced `UiKit.MIN_READABLE_TEXT` (11 px) with `UiKit.MIN_BODY_TEXT` (14 px) on both `title` and `sub`, enabled `title.TextWrapped = true`, added `bannerMetrics()` to scale `titleH`, `subH`, `bannerH`, and `bannerMaxW` cleanly at `Largest` (`1.4x`), kept `640x360` centered width clear of `MinimapRing` (`view.X - 252`), and added `Workspace:GetPropertyChangedSignal("CurrentCamera")` + `ViewportSize` rebind to `applyBannerTextScale()`.
2. **`Combo.client.luau`:**
   - Reinforced `MinTextSize = UiKit.MIN_BODY_TEXT` inside `applyTextScale()`, clamped `scale` to `1..1.4`, and separated `stamp` (`0.34`) and `combo` (`0.68`) on short `640x360` viewports so both clear each other and `HudBar` (`y >= 262`) even at `Largest` `1.4x`.
3. **Tests:** Added G178 assertions in `tests/test_hud_polish.luau` and `tests/test_motion.luau`.
