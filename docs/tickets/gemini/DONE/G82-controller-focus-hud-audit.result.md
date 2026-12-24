# G82 Result — Controller Focus & `ButtonB` Dismiss Audit

- **Status:** DONE
- **Changed files:**
  - `src/client/StatsUi.client.luau`: wired `skillsQuickBtn` / `legacyQuickBtn` vertical & horizontal `NextSelection*` chain (`statsTabBtn` / `badgesTabBtn` -> `skillsQuickBtn` / `legacyQuickBtn` -> `primaryControl`) and included `skillsQuickBtn` in the `Gamepad` initial-selection fallback.
  - `src/client/TownPerks.client.luau`: added `UiKit.closeOnB(panel)` so gamepad `B` / `Escape` closes the reputation perks popup cleanly.
  - `src/client/GoalsBoard.client.luau`: added `UiKit.closeOnB(panel)` so gamepad `B` / `Escape` closes the daily/weekly goals popup cleanly.
  - `tests/test_ui_contracts.luau`: added static assertions checking `StatsUi` `NextSelection*` wiring and `TownPerks`/`GoalsBoard` `UiKit.closeOnB(panel)` bindings.
- **Verification:**
  - `stylua` + `stylua --check src`, `selene` (edited client files), and `python tools/run_tests.py --require-types` -> exit `0` (`PASS test_ui_contracts.luau`).
- **Studio Check Needed:**
  - With a gamepad, open `Stats` (`StatsUi`) with Season 1 attributes active to verify D-pad Up/Down steps through tabs -> `Skills`/`Legacy` quick buttons -> title rows, and verify `B` dismisses open `TownPerks` and `GoalsBoard` panels.
