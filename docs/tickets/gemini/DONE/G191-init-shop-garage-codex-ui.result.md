# G191 Result — `init.client.luau` `MIN_BODY_TEXT` & Stale Palette Cache Cleanup

- Status: DONE
- Files changed:
  - `src/client/init.client.luau`
  - `tests/test_ui_contracts.luau`
- Summary:
  - Replaced all 17 remaining `UiKit.MIN_READABLE_TEXT` (11 px) constraints across toast cards, `HudToggle`, `YardPanel`, `PlaceBar`, `CodexPanel`, and `GaragePanel`/`PaintButton` in `src/client/init.client.luau` with `UiKit.MIN_BODY_TEXT` (14 px).
  - Removed the stale top-level `local P = UiKit.PALETTE` cache and updated `toneFor`, `showToastItem`, and initial chrome setup to read live `UiKit.PALETTE` dynamically alongside existing `UiKit.onPaletteChanged` handlers.
  - Added `G191` contract checks in `tests/test_ui_contracts.luau`.
- Verification:
  - `stylua --check src/client/init.client.luau tests/test_ui_contracts.luau`: exit 0.
  - `run_subset.py tests/test_ui_contracts.luau tests/test_shop_ui.luau tests/test_garage_inspect.luau tests/test_skin_swatches.luau tests/test_ui_contrast.luau`: `compile: 7 ok`, all 5 suites PASS.
