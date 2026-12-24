# G91 Result — Season 1 Live Palette & Reduced Motion Audit

- **Backlog item:** G91 (`SeasonPassUi`, `QuestUi`, `CrewUi` live colorblind palette sync, WCAG AA semantic token preservation, and `Motion.isReduced` tween cleanup)
- **Status:** DONE (offline checks pass; live Studio toggle verification not run)

## Changes Made
- `src/client/SeasonPassUi.client.luau`:
  - Removed stale load-time `local P = UiKit.PALETTE` cache and added `applyPalette()` subscribed to `UiKit.onPaletteChanged` to restyle static chrome (`frame`, `frameStroke`, `title`, `close`, `levelText`, `bar`, `fill`, `countdown`) live and re-render visible rows when `frame.Visible` is true.
  - Updated `cell(...)` to read `local pal = UiKit.PALETTE` dynamically (`ROW_ACTIVE`, `ROW`, `CARD`, `GOLD`, `TEXT`, `MUTED`, `GREEN`).
  - Added token-guarded `cancelScaleTween()` / `activeScaleTween` cleanup on `setOpen(false)`, `frame:GetPropertyChangedSignal("Visible")`, and `Setting_reducedMotion` attribute changes while honoring `Motion.isReduced(player)` and preserving all G90 sizing/wrapping contracts.
- `src/client/QuestUi.client.luau`:
  - Removed stale load-time `local P = UiKit.PALETTE` cache and added `applyPalette()` subscribed to `UiKit.onPaletteChanged` to restyle static chrome (`hud`, `frame`, `frameStroke`, `title`, `close`, `track`, `trackStroke`) live and re-render visible quest rows when `frame.Visible` is true.
  - Updated `render()` to read `local pal = UiKit.PALETTE` dynamically (`GOLD`, `BLUE`, `CARD`, `GREEN`, `ROW`, `TEXT`, `MUTED`).
  - Added token-guarded `cancelScaleTween()` / `activeScaleTween` cleanup on `setOpen(false)`, `Visible` hide, and `Setting_reducedMotion` changes while honoring `Motion.isReduced(player)` and preserving all G90 sizing/wrapping contracts.
- `src/client/CrewUi.client.luau`:
  - Removed stale load-time `local P = UiKit.PALETTE` cache and added `applyPalette()` subscribed to `UiKit.onPaletteChanged` to restyle static chrome (`frame`, `frameStroke`, `title`, `summary`, `wages`, `store`, `hint`, `bar`, `fill`, `close`, `hire`, `hireStroke`) live and re-render when `frame.Visible` is true.
  - Updated `render()` to read `local pal = UiKit.PALETTE` dynamically (`GOLD`, `ERROR` for unpaid wage wait alerts, `GREEN`, `DISABLED`, `TEXT`, `ROW`), keeping `hire.TextTransparency = 0` so disabled button text preserves >= 4.5:1 WCAG AA contrast on `DISABLED`.
  - Added token-guarded `cancelScaleTween()` / `activeScaleTween` cleanup on `setOpen(false)`, `Visible` hide, and `Setting_reducedMotion` changes while honoring `Motion.isReduced(player)` and preserving all G90 sizing/wrapping contracts.
- `tests/test_ui_contrast.luau`:
  - Added runtime tests verifying `UiKit.onPaletteChanged` notifications and in-place `UiKit.PALETTE` updates across Season 1 tokens (`INK`, `CARD`, `ROW`, `ROW_ACTIVE`, `TRACK`, `TEXT`, `MUTED`, `GOLD`, `GREEN`, `RED`, `BLUE`, `DISABLED`, `ERROR`, `SUCCESS_TEXT`), plus runtime `Motion.isReduced` snap & scale tween `:Cancel()` checks.
  - Added static contract assertions verifying `SeasonPassUi.client.luau`, `QuestUi.client.luau`, and `CrewUi.client.luau` drop `local P = UiKit.PALETTE`, subscribe to `UiKit.onPaletteChanged`, read `UiKit.PALETTE` dynamically in `applyPalette`/`render`, preserve WCAG AA tokens, and cancel in-flight scale tweens cleanly on `setOpen(false)`, `Visible=false`, and `Setting_reducedMotion`.

## Checks
- `stylua src/client/SeasonPassUi.client.luau src/client/QuestUi.client.luau src/client/CrewUi.client.luau tests/test_ui_contrast.luau` -> exit `0`
- `stylua --check src` -> exit `0`
- `selene src/client/SeasonPassUi.client.luau src/client/QuestUi.client.luau src/client/CrewUi.client.luau` -> exit `0` (`0 errors, 0 warnings, 0 parse errors`)
- `python tools/run_tests.py --require-types` -> exit `0` (`compile: 382 ok, 0 failed`, `require cycles: 0`, `types: 0 new`, `163` test suites `PASS`)

## Not Verified
- Live Roblox Studio visual toggle of Colorblind Mode and Reduced Motion while Season Pass, Quest Journal, and Yard Crew panels are open.
