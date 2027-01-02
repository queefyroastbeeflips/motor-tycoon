# G186 Result — HudBar, Minimap, MapScreen & CrewUi Palette & `MIN_BODY_TEXT` Audit

- Status: DONE
- Files changed:
  - `src/client/MapScreen.client.luau`
  - `src/client/Minimap.client.luau`
  - `src/client/CrewUi.client.luau`
  - `tests/test_minimap.luau`
  - `tests/test_crew_ui.luau`
- Summary:
  - Replaced all 11 remaining `UiKit.MIN_READABLE_TEXT` (11 px) clamps in `MapScreen.client.luau` legend/filter/button/story labels with `UiKit.MIN_BODY_TEXT` (14 px).
  - Replaced static RGB initialization on `zoneBadge` and `zoneLabel` in `Minimap.client.luau` with `UiKit.PALETTE.INK` / `UiKit.PALETTE.TEXT` alongside existing `applyPalette()` / `UiKit.onPaletteChanged`.
  - Updated `CrewUi.client.luau` `hireTextConstraint.MinTextSize` from `12` to `UiKit.MIN_BODY_TEXT` (14 px).
  - Audited `HudBar.luau` (`UiKit.MIN_BODY_TEXT`, live `UiKit.PALETTE`, and `UiKit.onPaletteChanged` already present) and added `G186` assertions to `tests/test_minimap.luau` and `tests/test_crew_ui.luau`.
- Verification:
  - `stylua --check src/client/MapScreen.client.luau src/client/Minimap.client.luau src/client/CrewUi.client.luau tests/test_minimap.luau tests/test_crew_ui.luau`: exit 0.
  - `run_subset.py tests/test_minimap.luau tests/test_crew_ui.luau tests/test_ui_contrast.luau`: `compile: 7 ok`, all 3 suites PASS.
