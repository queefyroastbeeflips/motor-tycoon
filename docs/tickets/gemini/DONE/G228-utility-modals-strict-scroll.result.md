# G228 Result — BuildUi, DecorUi, PlotAccessUi & RouteUi `--!strict`, Camera Cleanup & `1.4x` Scroll Audit

## Summary
Upgraded `BuildUi.client.luau`, `DecorUi.client.luau`, `PlotAccessUi.client.luau`, and `RouteUi.client.luau` to `--!strict`, verified `CurrentCamera` `ViewportSize` connection cleanup, and added missing `1.4x` `TextWrapped`, `UITextSizeConstraint`, and `CanvasPosition` open-reset polish across all four scripts.

## Changes
- `src/client/BuildUi.client.luau`: Added `--!strict`, tightened attribute/table/ghost narrowing (`Build.Rect`, `Origin: Vector3`, `created: BasePart`), verified `bindCamera` disconnects prior `camConn`, and preserved `1.4x` wrapping on buttons and hint bar.
- `src/client/DecorUi.client.luau`: Added `--!strict`, typed `text()`/`render`/`list`, added `TextWrapped = true` on labels/chips/buttons/close, scaled `closeLimit` and headers in `applyTextScale()`, and reset `list.CanvasPosition = Vector2.zero` on open alongside `UiKit.fit` and `connectScrollIntoView`.
- `src/client/PlotAccessUi.client.luau`: Added `--!strict` (`AccessRow`), narrowed `payload: unknown`, enabled `TextWrapped = true` in `text()`/`button()`, scaled wrapped description/row heights at `1.4x`, reset `list.CanvasPosition = Vector2.zero` on open, and kept gamepad close fallback on empty lists.
- `src/client/RouteUi.client.luau`: Added `--!strict`, typed modal UI handles, verified `bindCamera` disconnects prior `sizeConn`, and enabled `TextWrapped = true` + `AtEnd` truncation on `openButton`/`close` alongside scaled header/subheights.
- `tests/test_ui_contracts.luau`: Added `G228` `--!strict` and `1.4x` wrapping checks.

## Verification
- `stylua --check src tests`: exit `0`.
- `selene src`: `0 errors`, `0 warnings`, `0 parse errors`.
- `luau-compile` & `luau-lsp analyze` (on all 4 files): `0` errors.
- `python -u tools/run_tests.py --require-types`: `compile: 382 ok, 0 failed`, `require cycles: 0`, `types: 0 new`, all tests passed (`PASS test_ui_contracts.luau`, `PASS test_ui_contrast.luau`).
