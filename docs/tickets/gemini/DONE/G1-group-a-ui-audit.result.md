# G1 Result — Phone and controller sweep, group A

- **Backlog item:** G1 (Shop, Contract board, Settings, Stats, Codex, Daily chip)
- **Status:** DONE (offline checks pass; Studio/device QA 51-54 not run)

## Changes Made
- `src/client/UiKit.luau`:
  - Made `UiKit.fit` responsive to `ViewportSize` (`360x640` portrait, `640x360` landscape, `1920x1080` desktop) so fitted panels anchor above `CarryHud` (`1, -100`, `6px` clearance) on phones/narrow screens and stay clear of bottom bars.
  - Updated `UiKit.focusOnOpen` to configure `SelectionGroup = true`, `SelectionBehaviorUp/Down/Left/Right = Enum.SelectionBehavior.Stop`, and `Selectable = false` on descendant `ScrollingFrame`s.
- `src/client/init.client.luau`:
  - Raised `toast.ZIndex = 10` so toasts display over open panels.
  - Added `44x44` `codexClose` (`X`) button to `codexFrame`, converted `codexTabRow` to a horizontal `ScrollingFrame` of `44x44` tabs (`440px` panel width fits all 8 tabs in one row on `640x360` and `1920x1080`, scrolls horizontally on `360x640`), and adjusted `codexScroll` bounds.
  - Removed the `compact` `1, -8` override in `layoutBottom()` that pushed Shop, Contract, and Codex panels over `CarryHud` on short touch screens.
- `src/client/SettingsUi.client.luau`:
  - Toggled `gui.DisplayOrder` (`6` when open, `0` when closed) so `SettingsButton` never draws over other open panels.
  - Set `list.Selectable = false`, widened toggle labels to `-86`, and added `TextScaled` + `UITextSizeConstraint` + `TextTruncate.AtEnd` on setting names.
- `src/client/StatsUi.client.luau`:
  - Resized `Close` button to `44x44` at `1, -50` (`Name = "Close"`), fixed `focusOnOpen` fallback to `Close`, scaled header `title` and `stats` labels to avoid overlap at `360px` width, unified cards and titles into one `bodyScroll` `ScrollingFrame` (`Selectable = false`) so titles remain usable at `640x360`, and raised title rows to `44px`.
- `src/client/DailyChip.client.luau`:
  - Added `UIPadding`, `TextScaled` + `UITextSizeConstraint`, `TextTruncate.AtEnd`, and `CurrentCamera` rebinding.
- `docs/UI_AUDIT_RESULT.md`:
  - Recorded the full Group A audit table and viewport calculations (Gate 3, QA 51-54).

## Checks
- `stylua` on all changed files & `stylua --check src` -> exit `0`
- `luau-compile --null` on all 5 changed client files -> exit `0` (`2 KLOC`, `77 KB` bytecode)
- `python tools/run_tests.py --require-types` -> exit `0` (`compile: 269 ok, 0 failed`, `require cycles: 0`, `types: 0 new`, `63` tests `PASS`)

## Not Verified
- Live Studio / device emulator check at `360x640`, `640x360`, `1920x1080` (`RunUiAudit`) and physical gamepad testing (QA 51-54).
