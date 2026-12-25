# G126 — `UiSkin`, `HudDock`, `Headlights`, `AudioFx` & `Sprint` HUD Enforcement, SFX & Strings Sweep

**Status:** Complete  
**Date:** 2026-12-25  
**Scope:** `src/client/Strings.luau`, `src/client/AudioFx.client.luau`, `src/client/Headlights.client.luau`, `src/client/Sprint.client.luau`, `src/client/HudDock.client.luau`, `src/client/UiSkin.client.luau`, `tests/test_ui_contracts.luau`, `tests/test_ui_audio.luau`, `tests/test_string_keys.luau`

## Summary
- **`src/client/Strings.luau`**: Added `HEADLIGHTS_BTN = "Lights"`, `HORN_BTN = "Horn"`, and `SPRINT_RUN = "RUN"`.
- **`src/client/Headlights.client.luau`**: Replaced hardcoded button labels with `Strings.t("HEADLIGHTS_BTN")` / `Strings.t("HORN_BTN")`, wired `UiKit.wireFeedback(button, "toggle")`, `UiKit.wireFeedback(horn, "click")`, `UiKit.enforce(gui)`, and live `UiKit.onPaletteChanged`.
- **`src/client/AudioFx.client.luau`**: Wired `SoundButton` to live `UiKit.onPaletteChanged`, `UiKit.wireFeedback(button, "click")`, and `UiKit.enforce(gui)`.
- **`src/client/Sprint.client.luau`**: Replaced `"RUN"` with `Strings.t("SPRINT_RUN")`, wired `UiKit.wireFeedback(button, "toggle")`, and added `UiKit.enforce(gui)`.
- **`src/client/HudDock.client.luau` & `src/client/UiSkin.client.luau`**: Removed stale load-time `UiKit.PALETTE` caches (`BODY`/`EDGE`/`TEXT` in `HudDock`; `PALETTE` in `UiSkin`) and subscribed `HudDock` styled corner buttons + `ExploredLabel` to live `UiKit.onPaletteChanged`.
- **Tests**: Updated `tests/test_ui_contracts.luau` (`ENFORCED_HUD_WIDGETS` + `RUN_UI_AUDIT_BUTTON_FILES`), `tests/test_ui_audio.luau`, and `tests/test_string_keys.luau`.

## Verification
- `stylua --check src`: PASS (`exit 0`).
- `selene src`: PASS (`0 errors, 0 warnings, 0 parse errors`).
- `python tools/run_tests.py --require-types`: PASS (`compile: 382 ok, 0 failed`, `require cycles: 0`, `types: 0 new`, `163/163 PASS`).
