# G4 Result — Daily jobs board UI

- **Backlog item:** G4 (flag `dailyJobs` client board UI)
- **Status:** DONE (offline checks pass; Studio verification with `dailyJobs` on needed)

## Changes Made
- `src/client/JobsUi.client.luau`:
  - Built Mayor Cho's Daily Jobs board (`ScreenGui` `JobsUi`) driven by `JobState` and `JobAction` (`"open" | "claim" | "reroll"`).
  - Stays hidden while `dailyJobs` is off (reveals `JobsButton` when `JobState` arrives or `ReplicatedStorage:GetAttribute("DailyJobsActive") == true`).
  - Renders each daily job row with title, `+reward`, progress bar (`progress / target`), `Claim` button (green when ready, disabled `"Claimed"` / `"In Progress"` otherwise), and 2-step `"Reroll"` -> `"Confirm"` button (enabled when `canReroll` and `progress == 0` and not `claimed`), plus UTC reset countdown.
  - Implements loading (`"Loading daily jobs..."`), empty (`"No daily jobs available right now."` + `Refresh`), error/malformed payload, and 4s request-timeout (`Retry`) states.
  - Compliant with `UiKit.fit(frame, 480, 400)`, `44 px` touch targets (`UiKit.enforce`), `UiKit.focusOnOpen` (`SelectionGroup`), and `UiKit.closeOnB`.
- `docs/AI_LANES.md`:
  - Added request line from Gemini to Claude for replicating `DailyJobsActive` on `ReplicatedStorage` in `JobService.start()` and optional `open`/`error` fields on `JobState`.

## Checks
- `stylua src/client/JobsUi.client.luau` & `stylua --check src` -> exit `0`
- `luau-compile --null src/client/JobsUi.client.luau` -> exit `0` (`12 KB` bytecode)
- `python tools/run_tests.py --require-types` -> exit `0` (`compile: 270 ok, 0 failed`, `require cycles: 0`, `types: 0 new`, `63` tests `PASS`)

## Not Verified
- Live Studio playtest with `DevFlag:Fire("dailyJobs", true)` and `JobService.note` / `claim` / `reroll` at `360x640`, `640x360`, `1920x1080`.
