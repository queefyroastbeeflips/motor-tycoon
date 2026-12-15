# G2 Result — Phone and controller sweep, group B

- **Backlog item:** G2 (ConvoyUi, TradeUi, AuctionUi, RollUi, MenuToggle, HudDock, Minimap, MapScreen)
- **Status:** DONE (offline checks pass; Studio/device QA 51-54 not run)

## Changes Made
- `src/client/ConvoyUi.client.luau`:
  - Moved `ConvoyChip` below `Minimap` + `ExploredLabel` (`184` phone / `234` PC on `Y >= 500`, `152` on `Y < 500`) and toggled `gui.DisplayOrder = if panel.Visible then 2 else 0`.
- `src/client/TradeUi.client.luau`:
  - Raised `tabButtons` and `addRow` heights to `44px`, adjusted `inventory` offset (`y = 232`, `1, -322`), added `TextScaled` + `UITextSizeConstraint`, added a 2-column compact layout on `Y < 500` (`640x360`) so `yours`/`theirs` offers and `inventory` (`110px` tall) stay usable without overlapping `Lock`/`Confirm` or `note`, set `Selectable = false` on lists, restored gamepad focus on `render()`, and toggled `gui.DisplayOrder`.
- `src/client/AuctionUi.client.luau`:
  - Raised `Collect` button to `44px` (`1, -50`), adjusted `note` and `list` bounds (`1, -190`), moved `openButton` on `Y < 500` to `(1, -170, 0, 202)` clear of `Minimap`/`ExploredLabel`/`ConvoyChip`, added `TextScaled` on row labels and `note`, restored gamepad focus on `render()`, and toggled `gui.DisplayOrder`.
- `src/client/RollUi.client.luau`:
  - Added `--!strict`, removed the `short` override that pushed the panel over `CarryHud`, tightened `list` and `result` bounds (`1, -146` and `1, -90`), and moved `openButton` on `Y < 500` to `(1, -170, 0, 152)` clear of `Minimap`/`ExploredLabel`/`ConvoyChip`.
- `src/client/Minimap.client.luau`:
  - Sized the minimap ring to `100x100` on `Y < 500` (`ViewportSize` bound) and kept `ExploredLabel` at `14 + SIZE + 6` so right-side chips/buttons stack cleanly.
- `src/client/MapScreen.client.luau`:
  - Clamped `MAP_SIZE` against both `viewport.X` and `viewport.Y` (so `MapPanel` fits `360x640` at `331x331` and `640x360` at `252x252`), added `UIScale` + `1, -100` anchoring on narrow/short screens, added a `44x44` `X` `Close` button, wired `UiKit.enforce` and `UiKit.focusOnOpen`, and toggled `gui.DisplayOrder = if panel.Visible then 2 else 0`.
- `MenuToggle.client.luau` and `HudDock.client.luau`: audited and confirmed compliant (`84x44` `Menu`, `88x44` `MenuGrid` cells, `SelectionGroup`, `closeOnB`, clear of bottom bar).
- `docs/UI_AUDIT_RESULT.md`: added Group B audit table.

## Checks
- `stylua` on all Group B files & `stylua --check src` -> exit `0`
- `luau-compile --null` on all 8 Group B files -> exit `0` (`2 KLOC`, `74 KB` bytecode)
- `python tools/run_tests.py --require-types` -> exit `0` (`compile: 269 ok, 0 failed`, `require cycles: 0`, `types: 0 new`, `63` tests `PASS`)

## Not Verified
- Live Studio / device emulator check at `360x640`, `640x360`, `1920x1080` (`RunUiAudit`) and physical gamepad testing (QA 51-54).
