# G110 — `PassUi`, `StatsUi`, and `Starter` Remaining Live Palette & `>= 14 px` Audit Result

- **Backlog ID:** `G110`
- **Status:** DONE (`2026-12-25T01:33Z`)

## What Changed

1. **`src/client/PassUi.client.luau`**
   - Removed static `local P = UiKit.PALETTE` capture and switched `cellButton`, `render`, and `applyPalette` to read `UiKit.PALETTE` dynamically.
   - Wired `UiKit.onPaletteChanged` to recolor the panel backdrop, `UIStroke`, `title`, `levelText`, `countdown`, XP `bar`/`fill`, `close` button, and re-render visible cells.

2. **`src/client/StatsUi.client.luau`**
   - Removed static `local P = UiKit.PALETTE` and hardcoded `Color3.fromRGB(...)` values (`button` opener -> `pal.BLUE`, worn title row -> `pal.GREEN`, badge error card -> `pal.ROW` with `pal.ERROR` stroke/heading).
   - Wired `applyPalette()` + `UiKit.onPaletteChanged` across the `Stats` opener button, `ModalBackdrop`, main panel/stroke, `Close`, stat cards/values/captions, `SeasonHeader` + quick-open buttons, `SkillRow_*` rows/tracks/fills/counts, `BadgeSummary`, tab chrome, and visible list/badge grid.
   - Raised `titleLabel` `MinTextSize` (`12 -> 14`), `stats` `MinTextSize` (`10 -> 14`), `captionLimit.MaxTextSize` (`13 -> 14` + `MinTextSize = 14`), `sCount` (`13 -> 14`), `badgeSummaryText` (`13 -> 14`), `tagLim.MinTextSize` (`10 -> 14`), `toastSub` (`12 -> 14`), badge error/empty `detail` (`13 -> 14`), `embLim.MinTextSize` (`10 -> 14`), and `nameLbl` (`13 -> 14`).

3. **`src/client/Starter.client.luau`**
   - Replaced hardcoded `HelpButton` `Color3.fromRGB(45, 60, 95)` with `UiKit.PALETTE.BLUE` inside `refreshHelpPalette()`.

4. **`tests/test_ui_contrast.luau` & `tests/test_pass_ui.luau`**
   - Added G110 live palette / `>= 14 px` assertions in `tests/test_ui_contrast.luau` and updated `tests/test_pass_ui.luau` to accept live `UiKit.PALETTE` / `pal.RED` and `pal.TRACK`.

## Files Changed

- `src/client/PassUi.client.luau`
- `src/client/StatsUi.client.luau`
- `src/client/Starter.client.luau`
- `tests/test_pass_ui.luau`
- `tests/test_ui_contrast.luau`

## Checks Run

- `stylua` + `stylua --check src` -> exit `0`
- `selene` on `PassUi.client.luau`, `StatsUi.client.luau`, `Starter.client.luau` -> exit `0` (`0 errors, 0 warnings, 0 parse errors`)
- `python tools/run_tests.py --require-types` -> exit `0` (`compile: 382 ok, 0 failed`, `require cycles: 0`, `types: 0 new`, `163/163 PASS`)

## Studio QA Needed

- Open `PassUi` (`P`), `StatsUi` (`Stats` & `Badges` tabs + `SeasonHeader`), and `Starter` (`?` HelpButton & Welcome/DriveHint) -> toggle Colorblind Safe live while open -> verify instant restyling across all tabs/cards/progress bars/worn titles and `>= 14 px` card/toast text.
