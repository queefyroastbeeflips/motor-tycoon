# G111 — Interactive & Passive HUD Boards Completeness Audit Result

- **Backlog ID:** `G111`
- **Status:** DONE (`2026-12-25T01:34Z`)

## What Changed

1. **`src/client/CarShowBoard.client.luau` & `src/client/EventResult.client.luau`**
   - Raised `label.TextSize` from `13` to `UiKit.MIN_READABLE_TEXT` (`14 px`) matching `WeeklyBoard.client.luau`, while preserving `Selectable = false` and `Active = false`.

2. **`src/client/TownPerks.client.luau` & `src/client/GoalsBoard.client.luau`**
   - Audited existing `UiKit.enforce(gui)` (`>= 44 px` targets), `UiKit.closeOnB(panel)`, and `360x640` fit (`300 px` width at `x = 12`), and added a `Visible` listener so closing `panel` with `B` / `Escape` on a gamepad cleanly restores `GuiService.SelectedObject` back to the `Town` / `Goals` toggle button.

3. **`src/client/TrialUi.client.luau` & `src/client/WeeklyBoard.client.luau`**
   - Audited existing `UiKit.enforce(gui)` (`220x48` button, `16/14 px` text) and `WeeklyBoard` (`Selectable = false`, `Active = false`, `14 px` text) — already compliant.

4. **`tests/test_ui_contracts.luau`**
   - Added Section 15 (`G111`) verifying `UiKit.enforce` on `TownPerks`, `GoalsBoard`, and `TrialUi`, `UiKit.closeOnB` + focus restoration on `TownPerks` and `GoalsBoard`, and `Selectable = false` / `Active = false` / `>= 14 px` text on `CarShowBoard`, `WeeklyBoard`, and `EventResult`.

## Files Changed

- `src/client/CarShowBoard.client.luau`
- `src/client/EventResult.client.luau`
- `src/client/TownPerks.client.luau`
- `src/client/GoalsBoard.client.luau`
- `tests/test_ui_contracts.luau`

## Checks Run

- `stylua` + `stylua --check src` -> exit `0`
- `selene` on `CarShowBoard`, `EventResult`, `TownPerks`, `GoalsBoard` -> exit `0` (`0 errors, 0 warnings, 0 parse errors`)
- `python tools/run_tests.py --require-types` -> exit `0` (`compile: 382 ok, 0 failed`, `require cycles: 0`, `types: 0 new`, `163/163 PASS`)

## Studio QA Needed

- Open `TownPerks` and `GoalsBoard` on a gamepad and press `B` -> confirm panel closes and focus returns to `TownButton` / `GoalsButton`; verify `CarShowBoard` and `EventResult` render crisp `>= 14 px` copy without taking gamepad focus.
