# G118 — `YardPanel`, `PaintPanel`, and `CodexPanel` Live Palette, Strings & SFX Audit

**Status:** Complete  
**Date:** 2026-12-25  
**Scope:** `src/client/init.client.luau`, `src/client/Strings.luau`, `tests/test_strings.luau`, `tests/test_string_keys.luau`, `tests/test_ui_contrast.luau`, `tests/test_ui_audio.luau`

## Summary
- **`YardPanel` & placement bar (`src/client/init.client.luau`):**
  - Replaced static RGB colors on `YardButton`, `YardPanel`, `YardTitle`, `Close`, `GoalPulse`, `Rotate`/`Cancel`/`Place` bar buttons, row cards, and placement hint banner with live `UiKit.PALETTE` tokens wired to `UiKit.onPaletteChanged`.
  - Added `Strings.TEXT` entries (`CANCEL`, `YARD_BUTTON`, `YARD_TITLE`, `YARD_PLACE_BTN`, `YARD_ROTATE_BTN`, `YARD_EMPTY`, `YARD_PLACE_TOUCH`, `YARD_PLACE_GAMEPAD`, `YARD_PLACE_MOUSE`, `YARD_OUTSIDE_HINT`), `UiKit.MIN_READABLE_TEXT` (`14 px`) constraints, `UiKit.wireFeedback` on opener/close/place/bar buttons, and `NextSelection*` links between `yardClose` and `Place` rows.
- **`CodexPanel` (`src/client/init.client.luau`):**
  - Converted `CodexButton`, `CodexPanel`, `Close`, `CodexTabs`, `FlavorLine`, group headers, and `Tile_*` cells to live `UiKit.PALETTE` + `UiKit.onPaletteChanged`, added `UiKit.wireFeedback` across opener/close/tabs/tiles, localized headers/hints via `Strings.TEXT` (`CODEX_*`), enforced `14 px` min text, and wired D-pad `NextSelection*` links across tabs, close, and tiles.
- **`PaintPanel` / `GaragePanel` (`src/client/init.client.luau`):**
  - Updated `PaintButton` (`AMBER` / `ON_GOLD`), `GaragePanel`, and panel border `UIStroke` to update dynamically via `UiKit.onPaletteChanged` with `>= 14 px` text sizing.
- Updated `tests/test_strings.luau`, `tests/test_string_keys.luau`, `tests/test_ui_contrast.luau`, and `tests/test_ui_audio.luau`.

## Verification
- `stylua --check src`: PASS (exit `0`).
- `selene src/client/Strings.luau src/client/init.client.luau`: PASS (`0 errors, 0 warnings, 0 parse errors`).
- `python tools/run_tests.py --require-types`: PASS (`compile: 382 ok, 0 failed`, `require cycles: 0`, `types: 0 new`, `163/163 PASS`).
