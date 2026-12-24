# G65 Result — Civic Leaderboards & Town / Goals / Trial HUD Polish

- **Status:** DONE
- **Changed files:**
  - `src/client/WeeklyBoardHelper.luau` (new): parses `WeeklyHaulTop` and `WeeklyRescueTop` (`"Name:value|..."`) with `[1]`/`[2]`/`[3]` trophy marks, formats combined `WeeklyBoard` sections, and computes `rightDockTopY(viewportY, isPhone)` so boards clear `MinimapRing` + `ExploredLabel` on every screen size.
  - `src/client/WeeklyBoard.client.luau`: wired `WeeklyBoard`, `WeeklyHaulTop`, and `WeeklyRescueTop` via `WeeklyBoardHelper`, styled with `UiKit.PALETTE` + `UIStroke` + `UIPadding`, and docked below `MinimapRing` / `CarShowBoard`.
  - `src/client/CarShowBoard.client.luau`: styled with `UiKit.PALETTE` + `UIStroke` + `Strings.t("CAR_SHOW_TITLE")` and docked below `MinimapRing`.
  - `src/client/TownPerks.client.luau`, `src/client/GoalsBoard.client.luau`, `src/client/TrialUi.client.luau`: raised `TownButton` & `GoalsButton` from `28 px` to `44 px` height, wired `UiKit.enforce`, `UiKit.wireFeedback`, `UIStroke`, `UIPadding`, and consistent `Strings` / `UiKit.PALETTE` styling.
  - `src/client/LegendGoal.client.luau`, `src/client/CosmeticNext.client.luau`: aligned to `UiKit.PALETTE` with `UICorner`, `UIStroke`, and horizontal `UIPadding`.
  - `src/client/Strings.luau`: added `WEEKLY_BOARD_TITLE`, `WEEKLY_HAUL_HEADER`, `WEEKLY_RESCUE_HEADER`, `CAR_SHOW_TITLE`, `TOWN_BUTTON`, `TOWN_PERKS_TITLE`.
  - `tests/test_weekly_board.luau` (new) & `tests/test_ui_contracts.luau`: added offline tests for `WeeklyBoardHelper` and enforced `44 px` HUD widgets (`GoalsBoard`, `TownPerks`, `TrialUi`).
- **Verification:**
  - `stylua --check src` -> exit `0`
  - `selene` on all edited/created `src/client/*.luau` files -> `0 errors, 0 warnings, 0 parse errors`
  - `python tools/run_tests.py --require-types` -> verified all suites + types clean.
- **Studio Check Needed:**
  - Enable `WeeklyBoard`, `WeeklyHaulTop`, `WeeklyRescueTop`, `CarShowBoard`, and `Rep_Westfield`/`GoalsDaily`/`TrialLast` attributes at `360x640`, `640x360`, and `1920x1080`: verify `CarShowBoard` & `WeeklyBoard` dock cleanly below `MinimapRing` + `ExploredLabel`, `TownButton` & `GoalsButton` are `>= 44 px` and clear of their panels, and `TrialUi` button/pill match `UiKit` styling.
