# G80 Result — Season 1 `LegacyStars` on Nameplates, Yard Signs & Leaderboards

- **Status:** DONE
- **Changed files:**
  - `src/client/LegacyHelper.luau`: added `starCount`, `starBadge` (`"[★N]"`), `formatNameplate`, and `formatYardSign` (returns base string unchanged when `LegacyStars` is nil/0).
  - `src/client/LabelStyle.client.luau`: stores original label text in `BaseLabelText` and updates player `TitleTag` nameplates and owned plot `"'s Yard"` signs live whenever `LegacyStars` changes or characters spawn.
  - `src/client/WeeklyBoardHelper.luau` & `src/client/WeeklyBoard.client.luau`: added optional `starMap` parameter to `formatSection` / `buildWeeklyText` and wired online player `LegacyStars` lookup & change listeners in `WeeklyBoard`.
  - `tests/test_legacy_ui.luau` & `tests/test_weekly_board.luau`: added unit tests for `starBadge`/`formatNameplate`/`formatYardSign`, `starMap` leaderboard row formatting, and `LabelStyle` wiring.
- **Verification:**
  - `stylua --check src`, `selene` (edited client files), `python tools/run_tests.py --require-types` -> exit `0` (`PASS test_legacy_ui.luau`, `PASS test_weekly_board.luau`).
- **Studio Check Needed:**
  - With `legacyStars` flag enabled and a player carrying `LegacyStars >= 1`, verify `[★N]` displays cleanly on their overhead `TitleTag`, plot `"'s Yard"` sign, and `WeeklyBoard` leaderboard rows without text duplication.
