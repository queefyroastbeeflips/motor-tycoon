# G183 Result — StatsUi, RouteUi & TruckHelp `MIN_BODY_TEXT`, `initPal` & 1.4x Wrap Audit

- Status: DONE
- Files changed:
  - `src/client/StatsUi.client.luau`
  - `src/client/RouteUi.client.luau`
  - `src/client/TruckHelp.client.luau`
  - `tests/test_ui_contracts.luau`
- Summary:
  - Removed load-time `initPal = UiKit.PALETTE` caches from `RouteUi.client.luau` and `TruckHelp.client.luau`, reading `UiKit.PALETTE` directly on setup alongside existing `UiKit.onPaletteChanged` refresh callbacks.
  - Replaced all remaining `UiKit.MIN_READABLE_TEXT` and sub-14 literal `MinTextSize` / `MaxTextSize` values (`8`/`9`/`10`/`11`) with `UiKit.MIN_BODY_TEXT` (14 px) across `StatsUi.client.luau`, `RouteUi.client.luau`, and `TruckHelp.client.luau`.
  - Enabled `TextWrapped = true` + `AutomaticSize = Enum.AutomaticSize.Y` / `UIListLayout` card stacking in `RouteUi.client.luau`, wrapped `TruckHelp` button text with height headroom when `UiKit.textScale() > 1`, and expanded `StatsUi` badge card label/grid metrics so `PreferredTextSize = Largest` (1.4x) wraps cleanly without overlap or clipping.
  - Added `G183` assertions in `tests/test_ui_contracts.luau`.
- Verification:
  - `stylua --check src/client/StatsUi.client.luau src/client/RouteUi.client.luau src/client/TruckHelp.client.luau tests/test_ui_contracts.luau`: exit 0.
  - `run_subset.py tests/test_ui_contracts.luau tests/test_badges_ui.luau tests/test_ui_contrast.luau tests/test_pass_ui.luau`: `compile: 7 ok`, all 4 suites PASS.
