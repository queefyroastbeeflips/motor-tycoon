# G162 Result — MenuToggle, Starter, Guide & YardPrompts `PreferredTextSize`, Camera Rebind & Phone Clearance Audit

- **MenuToggle** ([MenuToggle.client.luau](file:///C:/Users/Parker/Documents/MotorTycoon/src/client/MenuToggle.client.luau)):
  - Added `menu.TextWrapped = true`, live `PreferredTextSize` listener (`applyTextScale`) resizing `menu.TextSize`, `menu.Size`, `gridLayout.CellSize` height (`44..50px`), and tile `UITextSizeConstraint.MaxTextSize` (`UiKit.fontSize(15)`), plus `Workspace:GetPropertyChangedSignal("CurrentCamera")` + `ViewportSize` rebind calling `apply()` immediately on screen switches while keeping G74/G137 literal contracts intact.
- **Starter** ([Starter.client.luau](file:///C:/Users/Parker/Documents/MotorTycoon/src/client/Starter.client.luau)):
  - Scaled `pop()` `+$` height (`math.max(36, math.round(popTextSize * 1.25))`), hooked live `PreferredTextSize` + `CurrentCamera`/`ViewportSize` updates (`syncHintMetrics`) on `driveHint` with clamped max wrap width (`math.min(440, vw - 24)`), and scaled `HelpButton.TextSize` on `PreferredTextSize`.
- **Guide** ([Guide.client.luau](file:///C:/Users/Parker/Documents/MotorTycoon/src/client/Guide.client.luau)):
  - Added `GuiService:GetPropertyChangedSignal("PreferredTextSize")` (`applyTextScale`), raised `bodyLabel` `MaxTextSize` to `UiKit.fontSize(14)` while keeping `MIN_READABLE_TEXT` floor, added `TextWrapped = true` on `marker`, `nextBtn`, and `skipBtn`, expanded `TutorialOverlay` and off-screen `marker` heights proportionally via `UiKit.textScale()`, and added proper `Workspace:GetPropertyChangedSignal("CurrentCamera")` rebind for `layoutOverlay`.
- **YardPrompts** ([YardPrompts.client.luau](file:///C:/Users/Parker/Documents/MotorTycoon/src/client/YardPrompts.client.luau)):
  - Replaced the single startup `Workspace.CurrentCamera` capture with live `currentCamera()` + `Workspace:GetPropertyChangedSignal("CurrentCamera")` / `ViewportSize` rebind + `PreferredTextSize` row spacing scale.
  - Included `< 500px` portrait phones in `compact()` and clamped narrow `< 520px` X/Y prompt coordinates (`leftX..rightX`, `110..size.Y - 64`) so prompts no longer go off-screen at negative X on `360x640` portrait screens.
- **Tests** ([test_guide.luau](file:///C:/Users/Parker/Documents/MotorTycoon/tests/test_guide.luau), [test_ui_contracts.luau](file:///C:/Users/Parker/Documents/MotorTycoon/tests/test_ui_contracts.luau)):
  - Added G162 assertions verifying live `PreferredTextSize`, `CurrentCamera` rebind, wrapping, and compact-phone clamping across all four scripts.
