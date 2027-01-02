# G182 Result — BuildUi, DecorUi, PartsUi & PlotAccessUi `MIN_BODY_TEXT` & `initPal` Cleanup

- Status: DONE
- Files changed:
  - `src/client/BuildUi.client.luau`
  - `src/client/DecorUi.client.luau`
  - `src/client/PartsUi.client.luau`
  - `src/client/PlotAccessUi.client.luau`
  - `tests/test_ui_contracts.luau`
- Summary:
  - Removed load-time `initPal = UiKit.PALETTE` caches from `BuildUi.client.luau`, `DecorUi.client.luau`, `PartsUi.client.luau`, and `PlotAccessUi.client.luau`, reading `UiKit.PALETTE` directly while retaining `UiKit.onPaletteChanged` live refresh hooks.
  - Replaced all remaining `UiKit.MIN_READABLE_TEXT` constraints with `UiKit.MIN_BODY_TEXT` (14 px) across `DecorUi.client.luau`, `PartsUi.client.luau`, and `PlotAccessUi.client.luau`.
  - Added `G182` static UI contract checks in `tests/test_ui_contracts.luau` enforcing zero `MIN_READABLE_TEXT` / `initPal`, `MIN_BODY_TEXT` floor, and `UiKit.onPaletteChanged` wiring.
- Verification:
  - `stylua --check src/client/BuildUi.client.luau src/client/DecorUi.client.luau src/client/PartsUi.client.luau src/client/PlotAccessUi.client.luau tests/test_ui_contracts.luau`: exit 0.
  - `run_subset.py tests/test_ui_contracts.luau`: `compile: 7 ok`, `PASS tests/test_ui_contracts.luau`.
