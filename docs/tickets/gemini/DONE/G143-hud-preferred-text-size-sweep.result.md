# G143 — HudBar, HudDock, DailyChip & CosmeticNext PreferredTextSize (1.4x) & 360x640 Overlap Sweep

## Summary
Audited and hardened `src/client/HudBar.luau`, `src/client/HudDock.client.luau`, `src/client/DailyChip.client.luau`, and `src/client/CosmeticNext.client.luau` for `GuiService.PreferredTextSize` (`Largest` 1.4x scaling), truncation/wrapping bounds (`TextTruncate.AtEnd`, `>= 14 px` `UiKit.MIN_BODY_TEXT`), and `360x640` / `640x360` HUD non-overlap.

## Changes
- `src/client/UiKit.luau`: Fixed `UiKit.textScale()` substring order (`Larger`/`Largest` checked before `Large`) so `Enum.PreferredTextSize.Largest` returns `1.4x` instead of being shadowed at `1.2x`.
- `src/client/HudBar.luau`: Added dynamic `PreferredTextSize` resize listener (`applyTextScale`), scaled `floatDelta`, `TierProgress` height, and `Extra` automatic min/max size constraints cleanly with `>= 14 px` floor and `TextTruncate.AtEnd`.
- `src/client/HudDock.client.luau`: Applied `TextScaled`, `TextWrapped`, `TextTruncate.AtEnd`, `UIPadding`, and `UITextSizeConstraint` (`MinTextSize = UiKit.MIN_BODY_TEXT`, `MaxTextSize = UiKit.fontSize(16)`) across styled corner buttons and `ExploredLabel`, wired to `PreferredTextSize`.
- `src/client/DailyChip.client.luau`: Upgraded minimum text to `UiKit.MIN_BODY_TEXT` (`14 px`), added responsive `360x640` / `640x360` / desktop sizing + `PreferredTextSize` listener keeping clearance above `CosmeticNext` and `HudBar`.
- `src/client/CosmeticNext.client.luau`: Placed cleanly at `y = 258` on `360x640` portrait (`< DailyChip` at `205..255`) and `y = 50` on `640x360` landscape (`< LapTimer` at `104`), wired to `PreferredTextSize`, wrapped/truncated with `>= 14 px` constraint.
- `tests/test_hud_polish.luau`, `tests/test_ui_contrast.luau`: Updated `DailyChip` minimum text assertion (`MIN_BODY_TEXT`) and added `PreferredTextSize = "Largest"` (`1.4x`) non-overlap and truncation regression checks across `360x640` and `640x360`.

## Checks
- `stylua` + `selene src` + `python -u tools/run_tests.py --require-types`: verified after final edit.
