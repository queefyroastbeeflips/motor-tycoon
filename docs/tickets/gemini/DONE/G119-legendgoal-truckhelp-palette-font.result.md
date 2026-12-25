# G119 — `Customizations`, `LegendGoal`, `SeatPrompts`, `TowPrompts`, `YardPrompts`, and `TruckHelp` Live Palette & `>= 14 px` Audit

**Status:** Complete  
**Date:** 2026-12-25  
**Scope:** `src/client/LegendGoal.client.luau`, `src/client/TruckHelp.client.luau`, `tests/test_ui_contrast.luau`, `tests/test_ui_audio.luau`

## Summary
- Audited `LegendGoal.client.luau`, `TruckHelp.client.luau`, `SeatPrompts.client.luau`, `TowPrompts.client.luau`, and `YardPrompts.client.luau` (`SeatPrompts`, `TowPrompts`, and `YardPrompts` are controller scripts with no UI frames or labels; stale patch `Customizations.client.luau.patch` left untouched).
- **`LegendGoal.client.luau`:** Converted static `local P = UiKit.PALETTE` to live `UiKit.onPaletteChanged`, raised `label.TextSize` from `13` to `UiKit.MIN_READABLE_TEXT` (`14 px`, height `26 px`), and called `UiKit.enforce(gui)`.
- **`TruckHelp.client.luau`:** Replaced hardcoded RGB colors and `Enum.Font.GothamBold` on `TruckHelpButton` and its `UIStroke` with live `UiKit.PALETTE` + `UiKit.onPaletteChanged` + `UiKit.FONTS`, added `UiKit.wireFeedback(button, "click")`, and called `UiKit.enforce(gui)`.
- Extended `tests/test_ui_contrast.luau` and `tests/test_ui_audio.luau` to assert live palette switching, `>= 14 px` text, and `UiKit.wireFeedback` on `LegendGoal` / `TruckHelp`.

## Verification
- `stylua --check src`: PASS (exit `0`).
- `selene src/client/LegendGoal.client.luau src/client/TruckHelp.client.luau`: PASS (`0 errors, 0 warnings, 0 parse errors`).
- `python tools/run_tests.py --require-types`: PASS (`compile: 382 ok, 0 failed`, `require cycles: 0`, `types: 0 new`, `163/163 PASS`).
