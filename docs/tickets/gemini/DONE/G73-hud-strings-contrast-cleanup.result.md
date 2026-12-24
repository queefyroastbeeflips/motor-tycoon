# G73 Result — HUD Strings Localization & WCAG AA Contrast Cleanup

- **Status:** DONE
- **Changed files:**
  - `src/client/Strings.luau`: added `EXPLORED_HUD_FMT`, `DAILY_CHIP_FMT`, `TRIAL_FINISH`, `TRIAL_START_FMT`, `GOALS_BUTTON`, `GOALS_DAILY_HEADER_FMT`, and `GOALS_WEEKLY_HEADER`.
  - `src/client/CosmeticNext.client.luau`: replaced `P.BLUE` foreground text with WCAG AA compliant `P.INFO_TEXT` on `P.INK` and normalized `TextSize` via `UiKit.fontSize(13)`.
  - `src/client/ExploreHud.client.luau`: replaced raw `Color3.fromRGB` & `Enum.Font.GothamBold` with `UiKit.PALETTE` / `UiKit.FONTS` and localized `"Explored %d/%d"` via `Strings.fmt("EXPLORED_HUD_FMT", ...)`.
  - `src/client/DailyChip.client.luau`: localized streak chip text via `Strings.fmt("DAILY_CHIP_FMT", ...)`.
  - `src/client/TrialUi.client.luau`: localized `"Finish trial"` / `"Start: %s"` via `Strings.t("TRIAL_FINISH")` / `Strings.fmt("TRIAL_START_FMT", ...)`.
  - `src/client/GoalsBoard.client.luau`: localized `"Goals"` and section headers via `Strings.t("GOALS_BUTTON")`, `Strings.fmt("GOALS_DAILY_HEADER_FMT", ...)`, and `Strings.t("GOALS_WEEKLY_HEADER")`.
  - `tests/test_ui_contrast.luau` & `tests/test_string_keys.luau`: added regression assertions for `CosmeticNext`, `ExploreHud`, and all 7 new `Strings.TEXT` keys.
- **Verification:**
  - `stylua --check src`, `selene`, `python tools/run_tests.py --require-types` -> exit `0` (`PASS test_ui_contrast.luau`, `PASS test_string_keys.luau`, `PASS test_strings.luau`).
- **Studio Check Needed:**
  - Verify `CosmeticNext` chip readability (`P.INFO_TEXT` on `P.INK`), `ExploreHud` (`Explored x/y`), `DailyChip`, `TrialUi`, and `GoalsBoard` strings under both standard and `ColorblindSafe` themes.
