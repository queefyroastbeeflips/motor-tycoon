# G112 — Modal Inline Strings & UI SFX Hook Sweep Result

- **Backlog ID:** `G112`
- **Status:** DONE (`2026-12-25T01:37Z`)

## What Changed

1. **`src/client/Strings.luau`**
   - Added 27 centralized localization keys for `JobsUi` (`JOBS_BUTTON`, `JOBS_TITLE`, `JOBS_CLAIM_TIMEOUT`, `JOBS_INVALID_DATA`, `JOBS_MISSING_LIST`, `JOBS_RESET_FMT`, `JOBS_REROLL_LEFT`, `JOBS_REROLL_USED`), `RollUi` (`ROLL_BUTTON`, `ROLL_BTN_DEFAULT`, `ROLL_UNAVAILABLE`, `ROLL_NO_CRATES`, `ROLL_NOT_ALLOWED`, `ROLL_BOLTS_LOADING`, `ROLL_BOLTS_FMT`, `ROLL_NEED_BOLTS_FMT`, `ROLL_ROLL_CRATE_FMT`, `ROLL_INVALID_DATA`, `ROLL_MISSING_ODDS`), `WinchUi` (`WINCH_HOOK_BTN`, `WINCH_REEL_BTN`, `WINCH_REST_BTN`, `WINCH_DROP_BTN`, `WINCH_OVERLOAD_FMT`, `WINCH_GROANING`), and `Loading` (`LOADING_TIP_TAG`, `LOADING_RESPAWN`).

2. **`src/client/JobsUi.client.luau`, `src/client/RollUi.client.luau`, `src/client/WinchUi.client.luau`, `src/client/Loading.client.luau`**
   - Replaced all inline user-facing strings with `Strings.t(...)` / `Strings.fmt(...)` (including using `Strings.t("JOBS_EMPTY")` in `JobsUi`).
   - Wired `UiKit.wireFeedback(..., "click")` inside button builders across `JobsUi`, `RollUi`, and `WinchUi`.

3. **`tests/test_string_keys.luau`, `tests/test_strings.luau`, `tests/test_ui_contracts.luau`, `tests/test_ui_audio.luau`**
   - Registered the 5 new sentence error keys in `SENTENCE_KEYS` (`test_strings.luau`), updated `JobsUi` `emptyMarkers` in `test_ui_contracts.luau` to allow `Strings.t("JOBS_EMPTY")`, added G112 key resolution assertions in `test_string_keys.luau`, and verified `UiKit.wireFeedback` wiring in `test_ui_audio.luau`.

## Files Changed

- `src/client/Strings.luau`
- `src/client/JobsUi.client.luau`
- `src/client/RollUi.client.luau`
- `src/client/WinchUi.client.luau`
- `src/client/Loading.client.luau`
- `tests/test_string_keys.luau`
- `tests/test_strings.luau`
- `tests/test_ui_contracts.luau`
- `tests/test_ui_audio.luau`

## Checks Run

- `stylua` + `stylua --check src` -> exit `0`
- `selene` on `Strings`, `JobsUi`, `RollUi`, `WinchUi`, `Loading` -> exit `0` (`0 errors, 0 warnings, 0 parse errors`)
- `python tools/run_tests.py --require-types` -> exit `0` (`compile: 382 ok, 0 failed`, `require cycles: 0`, `types: 0 new`, `163/163 PASS`)

## Studio QA Needed

- Open `JobsUi`, `RollUi`, and `WinchUi` buttons -> confirm `Strings` labels render cleanly without clipping and trigger `click` SFX cues cleanly when SFX is enabled.
