# G176: WorldArt & FxPlayer Live PreferredTextSize (1.4x), UiKit.MIN_BODY_TEXT Floor & ReducedMotion Safety Audit

- **Ticket:** `G176`
- **Status:** Complete
- **Files Changed:**
  - `src/client/WorldArt.client.luau`
  - `src/client/FxPlayer.luau`
  - `tests/test_ui_contracts.luau`

## Summary of Fixes
1. **`WorldArt.client.luau`:** Added `GuiService:GetPropertyChangedSignal("PreferredTextSize")` live scaling (`applyTextScale` / `applyEntryTextScale`) across tracked `BillboardGui` station signs so both `BillboardGui.Size` and `UITextSizeConstraint` (`MinTextSize = UiKit.MIN_BODY_TEXT` 14 px, `MaxTextSize = UiKit.fontSize(20)`) resize smoothly when `PreferredTextSize` changes, while pruning destroyed labels cleanly alongside `UiKit.onPaletteChanged()`.
2. **`FxPlayer.luau`:** Added tracked `activePopups` with `UITextSizeConstraint` (`MinTextSize = UiKit.MIN_BODY_TEXT`, `MaxTextSize = UiKit.fontSize(22)`), live `PreferredTextSize` resizing (`POPUP_BASE_WIDTH`/`HEIGHT`), live `UiKit.onPaletteChanged()` updates for non-overridden `MoneyPopGui` labels/strokes, `AncestryChanged` cleanup, and `ReducedMotionEnabled` active-anchor purge + tween suppression via `Motion.tween`.
3. **Tests:** Added G176 source and runtime `PreferredTextSize` (`1x -> 1.4x`), live palette, and `ReducedMotionEnabled` assertions in `tests/test_ui_contracts.luau`.
