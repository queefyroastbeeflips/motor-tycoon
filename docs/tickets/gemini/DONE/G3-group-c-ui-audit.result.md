# G3 Result — Phone and controller sweep, group C

- **Backlog item:** G3 (Yard, Build, Decor, Parts, PlotAccess, Winch, Route, Guide, LapTimer, DriveHud)
- **Status:** DONE (offline checks pass; Studio/device QA 51-54 not run)

## Changes Made
- `src/client/init.client.luau` (`Yard`):
  - Added `44x44` `X` close button (`yardClose`) to `yardPanel`, raised `Place` row buttons from `38` to `44` px, and used `UiKit.fit(yardPanel, 340, 280)` on `short or narrow` screens (`360x640` and `640x360`) so `yardPanel` no longer clips `72` px off the right edge or overlaps `CarryHud`.
- `src/client/BuildUi.client.luau`:
  - Moved the `Build` toggle button to `(162, 56)` next to `Menu` on `compact` (`640x360` touch, clear of `Minimap`/`ExploredLabel`) and to `(0, 10, 1, -102)` on `narrow` (`360x640`, clear of `CarryHud`).
- `src/client/DecorUi.client.luau`:
  - Resized `Close` (`Name = "Close"`), spot `chips` grid cells, `Clear this spot`, and row `Buy`/`Place` buttons to `44` px tall, expanded `chips` container to `94` px so rows don't overflow into `list`, set `list.Selectable = false`, toggled `gui.DisplayOrder`, and added `Close` fallback + gamepad selection restore on `render()`.
- `src/client/PartsUi.client.luau`:
  - Resized `Close` (`Name = "Close"`) and part-slot `Buy`/`Fit` buttons to `44` px tall, set `list.Selectable = false`, and added `Close` fallback + gamepad selection restore on `render()`.
- `src/client/PlotAccessUi.client.luau`:
  - Named `Close`, set `list.Selectable = false`, and added gamepad selection restore on `render()`.
- `src/client/WinchUi.client.luau`:
  - Wired `UiKit.enforce(gui)`, added `TextScaled` + `UITextSizeConstraint` on `title`, and positioned `panel` at `1, -124` on `X < 1530` to clear `CarryHud` + `extra`.
- `src/client/RouteUi.client.luau`:
  - Moved `RoutesButton` (`Parts`) to `(1, -14, 0, 206)` on `Y < 500` so it clears `ConvoyChip` (`152..198`).
- `src/client/Guide.client.luau`:
  - Added `TextScaled` + `UITextSizeConstraint` on `marker`.
- `src/client/LapTimer.client.luau`:
  - Moved `LapTimer` to `y = 104` (`220x36`) when `X < 1100` to clear `Menu` and `objective`, and added `UITextSizeConstraint`.
- `src/client/DriveHud.client.luau`:
  - Centered `DriveHud` on `size.X < 600` (`360x640`) as well as short touch screens so it no longer clips `-110` px off the left edge.
- `docs/UI_AUDIT_RESULT.md`: added Group C audit table.

## Checks
- `stylua` on all Group C files & `stylua --check src` -> exit `0`
- `luau-compile --null` on all 10 Group C files -> exit `0` (`3 KLOC`, `112 KB` bytecode)
- `python tools/run_tests.py --require-types` -> exit `0` (`compile: 269 ok, 0 failed`, `require cycles: 0`, `types: 0 new`, `63` tests `PASS`)

## Not Verified
- Live Studio / device emulator check at `360x640`, `640x360`, `1920x1080` (`RunUiAudit`) and physical gamepad testing (QA 51-54).
