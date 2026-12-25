# G105 — Gameplay HUD & Modal Live Palette + `>= 14 px` Audit Result

- **Backlog ID:** `G105`
- **Status:** DONE (`2026-12-25T01:21Z`)

## What Changed

1. **`src/client/JobsHelper.luau` & `src/client/JobsUi.client.luau`**
   - Removed static startup palette captures (`local P = UiKit.PALETTE` / `WHITE` / `MUTED` / `DARK` / `ROW` / `TRACK` / `GOLD` / `BLUE` / `RED`) and replaced the hardcoded green `Jobs` opener fill with `UiKit.PALETTE.GREEN`.
   - Made `JobsHelper.buildRowState` read `UiKit.PALETTE` live on each build so Claim/Reroll/progress-fill colors update under Colorblind Safe.
   - Wired `applyPalette()` + `UiKit.onPaletteChanged` in `JobsUi.client.luau` to restyle `openButton`, `JobsPanel`, `edge`, `titleLabel`, `closeButton`, `footerLabel`, and re-render visible rows.
   - Raised `footerLabel` and row `pctLabel` `MaxTextSize` from `12` to `UiKit.MIN_READABLE_TEXT` (`14 px`).

2. **`src/client/RollUi.client.luau`**
   - Removed static `P`/`WHITE`/`GOLD` captures and hardcoded `Color3.fromRGB(...)` button/tab/list/opener colors, replacing them with semantic `UiKit.PALETTE` tokens (`AMBER`, `INK`, `ROW`, `BLUE`, `RED`, `CARD`, `GREEN`, `DISABLED`, `GOLD`, `TEXT`).
   - Added `applyPalette()` + `UiKit.onPaletteChanged` to recolor opener, frame chrome, close button, bolts label, odds list, retry button, result banner, and active/inactive crate tabs live.

3. **`src/client/SettingsUi.client.luau`**
   - Removed static `P`/`BODY`/`ROW`/`GOLD` captures and hardcoded `Color3.fromRGB(...)` fills on `SettingsButton` (`pal.BLUE`) and row `smallButton` controls (`pal.ROW_ACTIVE`).
   - Tracked section headers, row frames, row labels, value labels, action buttons, `resetBtn`, `codeBox`, and `feedbackColorKey` inside `applyPalette()` + `UiKit.onPaletteChanged` so toggling `Client_ColorblindSafe` restyles the open settings panel immediately.
   - Raised `FeedbackLabel.TextSize` from `13` to `UiKit.fontSize(UiKit.MIN_READABLE_TEXT)` (`14 px`).

4. **`src/client/ReportMenu.client.luau`**
   - Removed static `P` capture, tracked `statusAccentKey` for the status banner stroke (`GOLD` / `ERROR` / `INFO_TEXT`), and wired `applyPalette()` + `UiKit.onPaletteChanged` across `ReportCard`, `cardStroke`, `Title`, `StatusBanner`, `statusStroke`, `StatusLabel`, `PlayerList`, `CloseButton`, `OpenButton`, `openStroke`, and visible rows.

5. **`src/client/WinchUi.client.luau`**
   - Removed static `P` capture and hardcoded tension/reel/opener/track `Color3` values, replacing them with `UiKit.PALETTE` tokens (`AMBER`, `INK`, `TRACK`, `GREEN`, `RED`, `BLUE`, `TEXT`).
   - Raised `title` `UITextSizeConstraint.MinTextSize` from `10` to `UiKit.MIN_READABLE_TEXT` (`14`) and `LET GO (Z)` button `TextSize` from `13` to `UiKit.fontSize(UiKit.MIN_READABLE_TEXT)` (`14 px`).
   - Added `syncMeters()` and `applyPalette()` + `UiKit.onPaletteChanged` so active winch tension bar and reel/rest button recolor live.

6. **`tests/test_ui_contrast.luau`**
   - Added G105 assertions verifying live `UiKit.PALETTE` + `UiKit.onPaletteChanged` across all 5 client scripts, live `COLORBLIND_PALETTE` output in `JobsHelper.buildRowState`, and removal of sub-`14 px` text constraints in `SettingsUi` and `WinchUi`.

## Files Changed

- `src/client/JobsHelper.luau`
- `src/client/JobsUi.client.luau`
- `src/client/RollUi.client.luau`
- `src/client/SettingsUi.client.luau`
- `src/client/ReportMenu.client.luau`
- `src/client/WinchUi.client.luau`
- `tests/test_ui_contrast.luau`

## Checks Run

- `stylua` + `stylua --check src` -> exit `0`
- `selene` on all 6 `src/client/*` files -> exit `0` (`0 errors, 0 warnings, 0 parse errors`)
- `python tools/run_tests.py --require-types` -> exit `0` (`compile: 382 ok, 0 failed`, `require cycles: 0`, `types: 0 new`, `163/163 PASS`)

## Studio QA Needed

- Open `JobsUi`, `RollUi`, `SettingsUi`, `ReportMenu`, and trigger `WinchUi` active tension meters -> toggle Settings Colorblind Safe live while open -> verify instant recoloring of buttons, tension meters, rows, and >=14 px labels (`SettingsUi` feedback text, `WinchUi` `LET GO (Z)` & title, `JobsUi` footer/progress pct).
