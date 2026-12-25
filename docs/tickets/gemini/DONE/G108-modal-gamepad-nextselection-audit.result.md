# G108 — `UiKit.enforce`, `360x640` Fit, Gamepad `NextSelection*` & `B`-Dismiss Audit Result

- **Backlog ID:** `G108`
- **Status:** DONE (`2026-12-25T01:26Z`)

## What Changed

1. **`src/client/JobsUi.client.luau`**
   - Wired explicit horizontal (`reroll <-> claim`) and vertical (`closeButton` <-> message retry CTA or row `Reroll`/`Claim` controls) `NextSelection*` links inside `render()`.

2. **`src/client/RollUi.client.luau`**
   - Moved `UiKit.fit(frame, 460, 440)` once outside the `ViewportSize` resize callback so listeners do not accumulate on resize.
   - Wired deterministic `NextSelection*` traversal across visible crate tabs (`Tab1 <-> Tab2 <-> Close`), `retryButton` (in error state), and `rollButton`.

3. **`src/client/SettingsUi.client.luau`**
   - Audited existing `UiKit.fit(panel, 380, 520)`, `UiKit.enforce(gui)`, `UiKit.focusOnOpen`, `UiKit.closeOnB`, and `navRows` `NextSelection*` links (`close`, toggle rows, slider rows, `ResetButton`, `CodeBox`, `Redeem`) — already complete and fitting `360x640` cleanly.

4. **`src/client/ReportMenu.client.luau`**
   - Added horizontal `NextSelectionLeft`/`NextSelectionRight` across per-player `Report <-> Mute <-> Block` buttons alongside row-to-row vertical links and `close` link on `Render`.

5. **`src/client/PartsUi.client.luau`**
   - Wired `UiKit.wireFocusOrder(focusItems, 1, false)` across `Close`, recipe `Build`, and part action buttons, selected the first action control (or `Close`) cleanly on open/rebuild, and added a `ViewportSize` resize listener so `360x640` compact card layouts re-render live.

6. **`src/client/DecorUi.client.luau`**
   - Wired `UiKit.wireFocusOrder(chipButtons, 4, false)` across the `2x4` spot chip grid, linked top chips & `Close` (`NextSelectionUp`/`Left`/`Down`), linked bottom chips (`5..8`) to `Clear this spot`, and wired `UiKit.wireFocusOrder(listButtons, 1, false)` down the catalog rows.

7. **`tests/test_ui_contracts.luau`**
   - Added Section 14 (`G108`) verifying `360x640` `UiKit.fitRect` safe-area fit, `UiKit.enforce`, `UiKit.focusOnOpen`, `UiKit.closeOnB`, and `NextSelection*` / `UiKit.wireFocusOrder` presence across all 6 modals, plus single-call `UiKit.fit` in `RollUi.client.luau`.

## Files Changed

- `src/client/JobsUi.client.luau`
- `src/client/RollUi.client.luau`
- `src/client/ReportMenu.client.luau`
- `src/client/PartsUi.client.luau`
- `src/client/DecorUi.client.luau`
- `tests/test_ui_contracts.luau`

## Checks Run

- `stylua` + `stylua --check src` -> exit `0`
- `selene` on all 6 G108 client scripts -> exit `0` (`0 errors, 0 warnings, 0 parse errors`)
- `python tools/run_tests.py --require-types` -> exit `0` (`compile: 382 ok, 0 failed`, `require cycles: 0`, `types: 0 new`, `163/163 PASS`)

## Studio QA Needed

- Open `JobsUi`, `RollUi`, `SettingsUi`, `ReportMenu`, `PartsUi`, and `DecorUi` at `360x640` with a gamepad -> verify initial focus, D-pad traversal across tabs/chips/rows/close (`NextSelection*`), `>= 44 px` touch targets, and `B` / `Escape` dismissal.
