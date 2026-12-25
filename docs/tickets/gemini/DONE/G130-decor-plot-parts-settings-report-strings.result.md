# G130 — `DecorUi`, `PlotAccessUi`, `PartsUi`, `SettingsUi` & `ReportMenu` Strings & SFX Audit

**Status:** Complete  
**Date:** 2026-12-25  
**Scope:** `src/client/Strings.luau`, `src/client/DecorUi.client.luau`, `src/client/ModerationUiHelper.luau`, `tests/test_string_keys.luau`

## Summary
- Audited `DecorUi.client.luau`, `PlotAccessUi.client.luau`, `PartsUi.client.luau`, `SettingsUi.client.luau`, and `ReportMenu.client.luau` (`ModerationUiHelper.luau`).
- **`PlotAccessUi`, `PartsUi`, `SettingsUi` & `ReportMenu`**: Confirmed all headers, buttons, empty/error states, placeholders, and feedback labels resolve via `Strings.t` / `Strings.fmt` (`ModerationUiHelper.statusMessage` fallback `"Player"` moved to `Strings.t("PLAYER_FALLBACK")`).
- **`src/client/Strings.luau` & `src/client/DecorUi.client.luau`**: Added `DECOR_CLEAR_SPOT`, `DECOR_PLACED_BTN`, `DECOR_PLACE_BTN`, `DECOR_TIER_FMT`, `DECOR_BUY_FMT`, and `PLAYER_FALLBACK`, replaced all 5 inline Decor action/tier labels with `Strings`, and wired `UiKit.wireFeedback` onto spot chips, `Clear this spot`, `Place`, and `Buy` controls.
- **`tests/test_string_keys.luau`**: Added assertions covering all 6 new keys.

## Verification
- `stylua --check src`: PASS (`exit 0`).
- `selene src`: PASS (`0 errors, 0 warnings, 0 parse errors`).
- `python tools/run_tests.py --require-types`: PASS (`compile: 382 ok, 0 failed`, `require cycles: 0`, `types: 0 new`, `163/163 PASS`).
