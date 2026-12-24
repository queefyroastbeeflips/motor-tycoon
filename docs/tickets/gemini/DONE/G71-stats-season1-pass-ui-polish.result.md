# G71 Result — Season 1 `StatsUi` Progress & `PassUi` Polish

- **Status:** DONE
- **Changed files:**
  - `src/client/StatsUi.client.luau`: added `LegacyStars` + `SkillRank_*` / `SkillCount_*` Season 1 progress section inside `bodyScroll` (auto-hidden when Season 1 attributes are absent; includes `72x44` quick-open `Skills` & `Legacy` buttons firing `ToggleSkills` / `ToggleLegacy`), styled `close` with `P.RED` + rounded corners + `UiKit.wireFeedback`, added `P.GOLD` frame stroke, and switched empty titles text to `Strings.t("TITLES_EMPTY")`.
  - `src/client/PassUi.client.luau`: aligned with `SeasonPassUi` polish (`P.GOLD` border, `P.RED` close button, `P.TRACK` pill bar, `P.CARD` row containers with `UIStroke` highlights, `UiKit.wireFeedback`, `PanelScale` `Motion.tween` reveal honoring `Motion.isReduced`, and `PassWeekEnds` listener).
  - `tests/test_pass_ui.luau`: added static wiring assertions for `PassUi` polish and `StatsUi` Season 1 progress/quick-open hooks.
- **Verification:**
  - `stylua --check src`, `selene`, `python tools/run_tests.py --require-types` -> exit `0` (`PASS test_pass_ui.luau`, `PASS test_ui_contracts.luau`).
- **Studio Check Needed:**
  - Open `Stats` (`StatsUi`) with Season 1 attributes active to confirm `LegacyStars` + 4 skill rank progress bars and `Skills` / `Legacy` quick-open buttons (`>= 44 px`), and toggle `PassUi` (`P`) to verify row styling and reduced-motion reveal.
