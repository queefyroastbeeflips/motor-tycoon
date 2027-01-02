# G207 Result: `Starter`, `MenuToggle`, `TownPerks`, & `GoalsBoard` Focus Restoration & `1.4x` Headroom

## Changes
- `src/client/Starter.client.luau` & `src/client/MenuToggle.client.luau`:
  - Guarded deferred focus restoration on close with `GuiService.SelectedObject == nil or GuiService.SelectedObject:IsDescendantOf(card/grid)` so dismissing Welcome or auto-collapsing MenuGrid never steals focus away from newly opened modals.
  - Guarded `priorFocus` capture to ignore focus already inside the overlay and gently widened `MenuToggle` grid cells (`cellW = 88 + round((scale - 1) * 18)`) for `1.4x` wrap headroom.
- `src/client/TownPerks.client.luau` & `src/client/GoalsBoard.client.luau`:
  - Raised `scroll` bottom padding (`pad.PaddingBottom = UDim.new(0, 10)`) and reset `scroll.CanvasPosition = Vector2.zero` on open.
  - Added `lastExternalFocus` capture & guarded deferred focus restoration (falling back to `button`).
- `tests/test_hud_polish.luau`:
  - Added G207 assertions covering guarded focus restoration and `10 px` scroll headroom across `Starter`, `MenuToggle`, `TownPerks`, and `GoalsBoard`.

## Verification
- `stylua --check src tests`: 0 failures.
- `selene src`: 0 errors, 0 warnings.
- `luau-compile` + `luau` subset suite (`tests/test_hud_polish.luau`, `tests/test_ui_contracts.luau`, `tests/test_ui_contrast.luau`, `tests/test_town_rep.luau`, `tests/test_goals.luau`): all 5 suites PASS.
