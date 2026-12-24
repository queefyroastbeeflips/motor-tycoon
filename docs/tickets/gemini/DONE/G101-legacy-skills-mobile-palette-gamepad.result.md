# G101 Result — `LegacyUi` & `SkillsUi` Mobile `360x640`, Live Palette & Gamepad Trap

**Commit:** `<pending>` (completed after `stylua`, `selene`, and `python tools/run_tests.py --require-types`)

## Changes
- `src/client/LegacyUi.client.luau`:
  - Removed stale load-time `local P = UiKit.PALETTE`; added `applyPalette()` subscribed via `UiKit.onPaletteChanged` reading live `local pal = UiKit.PALETTE` and re-rendering visible rows on palette changes.
  - Enforced `360x640` mobile clearance (`title.Size = UDim2.new(1, -72, 0, 44)`, `TextWrapped = true`, `UITextSizeConstraint`, `AutomaticSize = Enum.AutomaticSize.Y`), `44x44` close button, and `>= 14 px` text across all labels and `MinTextSize >= 14`.
  - Added dimmed non-selectable `ModalBackdrop` (`ZIndex = 4`, behind `frame.ZIndex = 5`, synced to `frame.Visible`), `list.Selectable = false`, `UiKit.closeOnB(frame)`, `UiKit.focusOnOpen(frame, ...)`, and D-pad `NextSelection*` trapping on `close`.
  - Honored `Motion.isReduced(player)` with `cancelScaleTween()` (`activeScaleTween:Cancel()`) and `Setting_reducedMotion` listener cleanup.
- `src/client/SkillsUi.client.luau`:
  - Applied identical mobile `360x640` clearance (`UiKit.fit(frame, 420, 330)`, `UiKit.enforce(gui)`, `close` `44x44`, `title` width `-72`), `>= 14 px` font floor, live `applyPalette()` + `UiKit.onPaletteChanged` across `INK`/`CARD`/`ROW`/`TRACK`/`GOLD`/`RED`/`TEXT`, non-selectable `ModalBackdrop`, `list.Selectable = false` + `NextSelection*` trap, and `Motion.isReduced` tween cleanup.
- `tests/test_legacy_ui.luau` & `tests/test_skills_ui.luau`:
  - Added static contract assertions covering `--!strict`, G83 `Strings` keys, `UiKit.fit`/`enforce`, `>= 44x44` close, `>= 14 px` text, live `UiKit.onPaletteChanged`, `Motion.isReduced` tween cancel, `ModalBackdrop`, and D-pad focus trapping.

## Files Changed
- `src/client/LegacyUi.client.luau`
- `src/client/SkillsUi.client.luau`
- `tests/test_legacy_ui.luau`
- `tests/test_skills_ui.luau`
- `docs/tickets/gemini/DONE/G101-legacy-skills-mobile-palette-gamepad.result.md`

## Checks
- `stylua src/client/LegacyUi.client.luau src/client/SkillsUi.client.luau tests/test_legacy_ui.luau tests/test_skills_ui.luau` & `stylua --check src`: exit `0`
- `selene src/client/LegacyUi.client.luau src/client/SkillsUi.client.luau`: exit `0` (`0 errors, 0 warnings, 0 parse errors`)
- `python tools/run_tests.py --require-types`: exit `0` (`compile: 382 ok, 0 failed`, `require cycles: 0`, `types: 0 new`, all offline suites `PASS`)
- Studio Play visual verification: not run in Gemini lane (added to `docs/tickets/MANAGER_READY.md` under `## Studio QA`).
