# G134 — PromptLabel & World BillboardGui Strings & Distance Scaling Audit

## Summary
Audited world `BillboardGui` / prompt scripts (`SeatPrompts.client.luau`, `TowPrompts.client.luau`, `YardPrompts.client.luau`, `WinchMarkers.client.luau`, `LabelStyle.client.luau`, `WorldArt.client.luau`, `FxPlayer.luau`) and `Strings.luau` for localization centralization, WCAG >= 14 px legibility, accessibility text scaling, live palette synchronization, and distance bounds.

## Changes
- `src/client/Strings.luau`: Added shared prompt/world sign string keys `CARGO_PICKUP_BED = "Pickup bed"` and `PLOT_YARD_SUFFIX = "'s Yard"`.
- `src/client/SeatPrompts.client.luau`: Replaced hardcoded `"Pickup bed"` prompt object match with `Strings.t("CARGO_PICKUP_BED")`.
- `src/client/WinchMarkers.client.luau`: Upgraded `StuckTag` label from sub-14px `UiKit.MIN_READABLE_TEXT` (11 px) to `UiKit.MIN_BODY_TEXT` (14 px) with `TextWrapped = true`, `TextScaled = true`, `UITextSizeConstraint`, `UIPadding`, `UiKit.textScale()` pixel sizing (`164x54` base), live `GuiService.PreferredTextSize` resizing, and non-negative clamped distance formatting (`MAX_DISTANCE = 400`).
- `src/client/LabelStyle.client.luau`: Upgraded plain world `BillboardGui` floor from `UiKit.MIN_READABLE_TEXT` (11 px) to `UiKit.MIN_BODY_TEXT` (14 px), enforced `UITextSizeConstraint` `MinTextSize = UiKit.MIN_BODY_TEXT` when `TextScaled = true`, clamped unbounded `BillboardGui.MaxDistance` (`<= 0` or `math.huge`) to `DEFAULT_MAX_DISTANCE = 120`, and replaced hardcoded `"'s Yard"` suffix checks with `Strings.t("PLOT_YARD_SUFFIX")`.
- `src/client/WorldArt.client.luau`: Migrated `styleGui` billboard border/fill from static RGB literals to live `UiKit.PALETTE` + `UiKit.onPaletteChanged`, added `MinTextSize = UiKit.MIN_BODY_TEXT`, and scaled `MaxTextSize = UiKit.fontSize(18)`.
- `src/client/FxPlayer.luau`: Added `gui.MaxDistance = 80` and scaled `MoneyPopGui` `Size` and `TextSize = UiKit.fontSize(20)` via `UiKit.textScale()`.
- `tests/test_string_keys.luau`: Added `CARGO_PICKUP_BED` and `PLOT_YARD_SUFFIX` assertions.
- `tests/test_ui_contrast.luau`: Added G134 regression checks covering `WinchMarkers`, `LabelStyle`, `WorldArt`, `FxPlayer`, and `SeatPrompts`.

## Checks
- `stylua` + `selene src` + `python tools/run_tests.py --require-types`: verified after final edit.
