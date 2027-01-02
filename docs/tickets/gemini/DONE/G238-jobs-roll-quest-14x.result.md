# G238 Result — `JobsUi`, `RollUi` & `QuestUi` `1.4x` Card Growth, Status Pills & Focus Restore

## Summary
Upgraded `src/client/JobsUi.client.luau`, `src/client/RollUi.client.luau`, and `src/client/QuestUi.client.luau` with `AutomaticSize.Y` wrapped card growth, contrast-checked localized `StatusPill` badges, `MIN_BODY_TEXT` enforcement, `clearList` `UIPadding` preservation, and `CanvasPosition` open resets.

## Changes
- `src/client/JobsUi.client.luau`: Preserved `listPad` in `clearList()`, reset `CanvasPosition = Vector2.zero` on open, converted job/message cards to `AutomaticSize.Y` with separated `headerRow` / `track` / `controlsRow`, and added localized contrast-checked `StatusPill`.
- `src/client/RollUi.client.luau`: Reset `CanvasPosition = Vector2.zero` on open and tab switches, enforced `UiKit.enforceMinBodyText` on `odds`, and added localized contrast-checked `StatusPill` synced across roll lifecycle states.
- `src/client/QuestUi.client.luau`: Synced `CanvasPosition = Vector2.zero` & fallback `lastExternalFocus` capture on `Visible`, separated `headerRow` (`name` + localized `StatusPill`) above wrapped `step` (`AutomaticSize.Y`), enforced `enforceMinBodyText`, and guarded `itemStroke`/`trackStroke` via `UiKit.meetsChromeContrast`.
- `tests/test_jobs_ui.luau`, `tests/test_quest_ui.luau`: Added `G238` `UIPadding` preservation, `StatusPill`, and `enforceMinBodyText` checks.

## Verification
- `stylua --check src tests`: exit `0`; `selene src`: `0 errors`; `luau-compile` & `luau-lsp analyze`: `0` errors.
- `python -u tools/run_tests.py --require-types`: `compile: 382 ok, 0 failed`, `require cycles: 0`, `types: 0 new`, all tests `PASS`.
