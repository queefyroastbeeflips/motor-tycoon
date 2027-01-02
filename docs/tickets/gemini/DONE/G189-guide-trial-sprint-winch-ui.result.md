# G189 Result — Guide, TrialUi, Sprint & WinchUi `MIN_BODY_TEXT` & `initPal` Cleanup

- Status: DONE
- Files changed:
  - `src/client/Guide.client.luau`
  - `src/client/TrialUi.client.luau`
  - `src/client/Sprint.client.luau`
  - `src/client/WinchUi.client.luau`
  - `tests/test_ui_contrast.luau`
- Summary:
  - Removed the load-time `initPal = UiKit.PALETTE` cache from `TrialUi.client.luau` and replaced all remaining `UiKit.MIN_READABLE_TEXT` (11 px) usages with `UiKit.MIN_BODY_TEXT` (14 px) across `Guide.client.luau`, `TrialUi.client.luau`, `Sprint.client.luau`, and `WinchUi.client.luau`.
  - Expanded off-screen `Guide` marker height slightly so 14 px+ wrapped text stays unclipped under 1.4x scaling.
  - Added `G189` assertions in `tests/test_ui_contrast.luau`.
- Verification:
  - `stylua --check src/client/Guide.client.luau src/client/TrialUi.client.luau src/client/Sprint.client.luau src/client/WinchUi.client.luau tests/test_ui_contrast.luau`: exit 0.
  - `run_subset.py tests/test_ui_contrast.luau tests/test_guide.luau tests/test_winch_ui.luau tests/test_sprint.luau`: `compile: 7 ok`, all 4 suites PASS.
