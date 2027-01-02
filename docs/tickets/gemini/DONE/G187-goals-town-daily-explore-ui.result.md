# G187 Result — GoalsBoard, TownPerks, DailyChip & ExploreHud `initPal` Cleanup

- Status: DONE
- Files changed:
  - `src/client/GoalsBoard.client.luau`
  - `src/client/TownPerks.client.luau`
  - `src/client/DailyChip.client.luau`
  - `src/client/ExploreHud.client.luau`
  - `tests/test_ui_contrast.luau`
- Summary:
  - Removed load-time `initPal = UiKit.PALETTE` caches from `GoalsBoard.client.luau`, `TownPerks.client.luau`, `DailyChip.client.luau`, and `ExploreHud.client.luau`, reading `UiKit.PALETTE` directly while retaining live `UiKit.onPaletteChanged` refresh listeners and `UiKit.MIN_BODY_TEXT` constraints.
  - Added `G187` regression assertions in `tests/test_ui_contrast.luau`.
- Verification:
  - `stylua --check src/client/GoalsBoard.client.luau src/client/TownPerks.client.luau src/client/DailyChip.client.luau src/client/ExploreHud.client.luau tests/test_ui_contrast.luau`: exit 0.
  - `run_subset.py tests/test_ui_contrast.luau`: `compile: 7 ok`, `PASS tests/test_ui_contrast.luau`.
