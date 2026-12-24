# G75 Result — Client Colorblind Live-Restyle Audit

- **Status:** DONE
- **Changed files:**
  - `src/client/UiSkin.client.luau`: replaced `< 0.05` first-match threshold with closest-key matching (`< 0.03`, keeping `ROW` vs `ROW_ALT` distinct), expanded `retintGui` across `BG_KEYS`, `FG_KEYS` (`TEXT`, `MUTED`, `GOLD`, `ERROR`, `SUCCESS_TEXT`, `INFO_TEXT`, `WARN_TEXT`), and `STROKE_KEYS` (`GOLD`, `GREEN`, `RED`, `BLUE`, `AMBER`, `SUCCESS_TEXT`, `INFO_TEXT`, `WARN_TEXT`, `ROW`, `ROW_ACTIVE`), added duplicate-call guard `lastColorblind`, and hooked `UiKit.onPaletteChanged(retintGui)`.
  - `tests/test_ui_contrast.luau`: added wiring assertions for `UiSkin.client.luau` (`UiKit.onPaletteChanged`, semantic foreground + `UIStroke` tokens) plus palette pairwise non-overlap and `ROW` vs `ROW_ALT` distinguishability checks.
- **Verification:**
  - `stylua --check src`, `selene src/client/UiSkin.client.luau`, `python tools/run_tests.py --require-types` -> exit `0` (`PASS test_ui_contrast.luau`).
- **Studio Check Needed:**
  - Toggle Settings -> Colorblind Mode while multiple HUD chips/panels (`CosmeticNext`, `StatsUi`, `PassUi`, `QuestUi`) are already open and verify backgrounds, semantic status labels, and `UIStroke` borders recolor immediately without reopening panels.
