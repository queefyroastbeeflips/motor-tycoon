# G70 Result — Right-HUD Narrow-Phone Clearance (`360x640`)

- **Status:** DONE
- **Changed files:**
  - `src/client/WeeklyBoardHelper.luau`: added `WeeklyBoardHelper.rightBoardOffsetY(viewportX, viewportY, isPhone, hasWeatherChip, hasNightChip)` so narrow viewports (`viewportX < 520`) shift right-docked boards below any visible stacked `WeatherChip` / `NightWreckMarker` chips (`+32 px` per chip plus `4 px` gap), while keeping `>= 520 px` unchanged.
  - `src/client/CarShowBoard.client.luau`: uses `Helper.rightBoardOffsetY(...)` and listens to `Workspace:GetAttributeChangedSignal("WeatherChip")` & `"Night"`.
  - `src/client/WeeklyBoard.client.luau`: uses `Helper.rightBoardOffsetY(...)` and listens to `Workspace:GetAttributeChangedSignal("WeatherChip")` & `"Night"`.
  - `src/client/EventResult.client.luau`: uses `Helper.rightBoardOffsetY(...)` and listens to `Workspace` (`WeatherChip`, `Night`) and `ReplicatedStorage` (`CarShowBoard`, `WeeklyBoard`, `WeeklyHaulTop`, `WeeklyRescueTop`) updates.
  - `tests/test_weekly_board.luau`: verified `rightBoardOffsetY` across `360x640` (0, 1, 2 chips), `640x360`, and `1920x1080`, plus script wiring assertions.
- **Verification:**
  - `stylua --check src`, `selene`, `python tools/run_tests.py --require-types` -> exit `0` (`PASS test_weekly_board.luau`).
- **Studio Check Needed:**
  - At `360x640` with `WeatherChip`, `Night = true`, `CarShowBoard`, `WeeklyBoard`, and `EventResult` visible simultaneously, verify `CarShowBoard` and `WeeklyBoard` stack below `WeatherChip` and `NightWreckMarker` without overlapping.
