# G154 Result: `JobsUi`, `RollUi`, `TrialUi`, and `TruckHelp` `PreferredTextSize` & `640x360` Safe-Area Audit

## Summary
Audited `JobsUi.client.luau`, `RollUi.client.luau`, `TrialUi.client.luau`, and `TruckHelp.client.luau` for live `GuiService.PreferredTextSize` (`Largest` 1.4x) scaling, `CurrentCamera` rebinding, and non-overlapping `640x360` landscape safe-area layout.

## Changes
- `src/client/JobsUi.client.luau`: Wired `ShopCardHelper.connectScrollIntoView(list, false, 8)`, updated `makeButton`/`makeLabel`/`addMessageCard`/`addJobRow` heights and `UITextSizeConstraint.MaxTextSize` values to scale dynamically via `UiKit.fontSize(...)`, scaled `openButton` width cleanly within `106 px`, and added live `GuiService:GetPropertyChangedSignal("PreferredTextSize")` re-layout and re-render.
- `src/client/RollUi.client.luau`: Added `Workspace:GetPropertyChangedSignal("CurrentCamera")` rebinding on both `layoutOpen()` and `layoutModal()`, connected `GuiService:GetPropertyChangedSignal("PreferredTextSize")` to rescale `openButton`, crate tabs, `close`, `bolts`, `odds`, `result`, `retryButton`, and `rollButton`, and added `AtEnd` truncation on buttons while keeping `UiKit.fit(frame, ...)` called once at init.
- `src/client/TrialUi.client.luau`: Added live `ViewportSize`, `CurrentCamera`, and `PreferredTextSize` layout (`applyLayout()`), lifted the button (`-172`) and result banner (`-226`) on compact `640x360` (`Y < 500`) viewports to clear `DriveHud` (`-168`) and the `JobsUi`/`AuctionUi` HUD row (`y >= 202`), clamped widths cleanly inside small screens, and added `AtEnd` truncation.
- `src/client/TruckHelp.client.luau`: Added live `CurrentCamera` rebinding and `PreferredTextSize` text/width scaling (`130..148 px`), `AtEnd` truncation, and deterministic `y = 100` (`640x360`) placement beside `Stats`.
- `tests/test_jobs_ui.luau` & `tests/test_ui_contracts.luau`: Added G154 assertions covering scroll-into-view, live `PreferredTextSize` + `CurrentCamera` listeners, and `640x360` clearance geometry.
