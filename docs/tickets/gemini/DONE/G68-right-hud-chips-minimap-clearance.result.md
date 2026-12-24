# G68 Result — Right-HUD Chips Minimap Clearance & Chip/Popup Polish

- **Status:** DONE
- **Changed files:**
  - `src/client/WeeklyBoardHelper.luau`: added `rightChipOffset(viewportX, viewportY, isPhone, slot)` placing compact right-side chips (`WeatherChip`, `NightWreckMarker`) left of `MinimapRing` on `>= 520 px` screens and stacked below `MinimapRing` + `ExploredLabel` on narrow phones (`360x640`).
  - `src/client/WeatherChip.client.luau`, `src/client/NightWreckMarker.client.luau`: replaced hardcoded top-right coordinates (`1, -8, 0, 60` / `1, -5, 0, 180` that overlapped `MinimapRing`) with responsive `WeeklyBoardHelper.rightChipOffset(...)`, `UiKit.PALETTE`, `UIStroke`, `UIPadding`, and `Strings.t("NIGHT_WRECK_GLOWING")`.
  - `src/client/EventResult.client.luau`: docked below `MinimapRing`, `CarShowBoard`, and `WeeklyBoard` via `WeeklyBoardHelper.rightDockTopY(...)`, styled with `UiKit.PALETTE` + `UIStroke` + `UIPadding`.
  - `src/client/ComebackPopup.client.luau`, `src/client/PassToast.client.luau`: aligned to `UiKit.PALETTE`, `UIStroke` borders, and horizontal `UIPadding`.
  - `src/client/Strings.luau`: added `NIGHT_WRECK_GLOWING = "GLOWING"`.
  - `tests/test_weekly_board.luau`: added `rightChipOffset` viewport clearance assertions (`360x640`, `640x360`, `1920x1080`) and wiring checks for `WeatherChip`, `NightWreckMarker`, and `EventResult`.
- **Verification:**
  - `stylua --check src` -> exit `0`
  - `selene` on all 7 edited `src/client/*.luau` files -> `0 errors, 0 warnings, 0 parse errors`
  - `python tools/run_tests.py --require-types` -> verified all suites + types clean.
- **Studio Check Needed:**
  - With `WeatherChip`, `Night = true`, `EventResult`, `DailyComeback`, and `PassXp` active at `360x640`, `640x360`, and `1920x1080`: confirm `WeatherChip` & `NightWreckMarker` clear `MinimapRing` (left on PC/landscape, below on narrow portrait phone), `EventResult` stacks below `CarShowBoard`/`WeeklyBoard`, and `ComebackPopup`/`PassToast` display clean `P.GOLD` borders.
