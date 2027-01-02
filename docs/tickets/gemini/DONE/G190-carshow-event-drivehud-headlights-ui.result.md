# G190 Result — CarShowBoard, EventResult, DriveHud & Headlights `MIN_BODY_TEXT` & Wrap Headroom

- Status: DONE
- Files changed:
  - `src/client/CarShowBoard.client.luau`
  - `src/client/EventResult.client.luau`
  - `src/client/DriveHud.client.luau`
  - `src/client/Headlights.client.luau`
  - `tests/test_ui_contrast.luau`
- Summary:
  - Replaced all remaining `UiKit.MIN_READABLE_TEXT` (11 px) minimums with `UiKit.MIN_BODY_TEXT` (14 px) across `CarShowBoard.client.luau`, `EventResult.client.luau`, `DriveHud.client.luau`, and `Headlights.client.luau`.
  - Expanded right-board `minH` scale headroom on `CarShowBoard` and `EventResult` for 1.4x `PreferredTextSize` multi-line wrapping.
  - Updated `DriveHud` and added `G190` assertions in `tests/test_ui_contrast.luau`.
- Verification:
  - `stylua --check src/client/CarShowBoard.client.luau src/client/EventResult.client.luau src/client/DriveHud.client.luau src/client/Headlights.client.luau tests/test_ui_contrast.luau`: exit 0.
  - `run_subset.py tests/test_ui_contrast.luau tests/test_weekly_board.luau tests/test_headlights.luau`: `compile: 7 ok`, all 3 suites PASS.
