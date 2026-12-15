# G41 Result — Daily Jobs Board States

- **Status:** DONE
- **Changed files:**
  - `src/client/JobsHelper.luau` (pure state helper: `TIMEOUT_SECONDS = 4`, `isBoardActive` treating missing/`false` `DailyJobsActive` as OFF, `resolveBoardState` for `error | loading | empty | ready`, `buildRowState` with `P.GREEN` Claim only when complete & unclaimed and 2-step `Reroll` -> `Confirm?` only when `canReroll and not claimed and progress <= 0`, and `stepReroll`)
  - `src/client/JobsUi.client.luau` (wired `JobsHelper` for `JobsButton` visibility on `DailyJobsActive`, loading `"Loading..."`, `4 s` timeout Retry card, empty state, error Retry card, and 3-row progress/Claim/Reroll rendering)
  - `tests/test_jobs_ui.luau` (covers `DailyJobsActive` missing/`false`/`true`, loading, `4 s` timeout & Retry, empty state, 3 rows across progress/Claim/Reroll/Claimed states, and `JobsUi.client.luau` static checks)
- **Verification:**
  - `stylua --check src` -> exit `0`
  - `selene src` -> `0 errors, 0 warnings, 0 parse errors`
  - `python -u tools/run_tests.py --require-types` -> `compile: 291 ok, 0 failed`, `require cycles: 0`, `types: 0 new`, `PASS test_jobs_ui.luau`, `PASS test_ui_contracts.luau`, all tests passed.
