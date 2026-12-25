# G116 — Remaining Inline String & UI SFX Completeness Sweep

**Status:** Complete  
**Date:** 2026-12-25  
**Scope:** `src/client/Strings.luau`, `src/client/StatsUi.client.luau`, `src/client/GarageInspect.luau`, `src/client/ShopCardHelper.luau`, `tests/test_string_keys.luau`, `tests/test_ui_audio.luau`

## Summary
- Audited `GarageInspect`, `ShopCardHelper`, `StatsUi`, `TownPerks`, and `GoalsBoard` for remaining unlocalized user-facing strings and silent clickable buttons (`TownPerks` and `GoalsBoard` already localized and wired with `UiKit.wireFeedback`).
- Added **38** `Strings.TEXT` keys in `src/client/Strings.luau` covering `StatsUi` (`STATS_BUTTON`, `STATS_TITLE`, `BADGES_TAB`, `BADGES_TAB_COUNT_FMT`, `BADGES_UNLOCKED_FMT`, `STATS_CARD_*`, `STATS_BEST_JUMP_FMT`, `STATS_SEASON_*`, `STATS_SKILL_MAX_FMT`, `STATS_QUICK_*`, `STATS_TITLE_*`) and `GarageInspect` (`GARAGE_EMPTY_TITLE`, `GARAGE_EMPTY_BODY`, `GARAGE_ERROR_TITLE`, `GARAGE_ERROR_MSG`, `GARAGE_STAT_TOW`, `GARAGE_REFRESH`, `GARAGE_SKINS_HEADER`, `GARAGE_TOW_CAPABLE`, `GARAGE_PALLET_CAPABLE`, `GARAGE_CARGO_ONLY`, `GARAGE_BED_FMT`, `GARAGE_PAINT_CODEX_FMT`, `GARAGE_PAINT_RUSH`, `GARAGE_PAINT_SECRET`, `GARAGE_PAINT_CRATE`, `GARAGE_SKIN_PREVIEW_DEFAULT`).
- Replaced inline literals in `StatsUi.client.luau`, `GarageInspect.luau`, and `ShopCardHelper.luau` (`CONFIRM_LABEL = Strings.t("SHOP_CONFIRM")`), and added missing `UiKit.wireFeedback(..., "click")` calls on `StatsUi`'s `"Stats"` opener button, `"Retry"` button, and earned title row buttons.
- Extended `tests/test_string_keys.luau` and `tests/test_ui_audio.luau` to enforce the new `Strings.TEXT` keys and `UiKit.wireFeedback` wiring on `StatsUi`, `TownPerks`, `GoalsBoard`, and `GarageInspect`.

## Verification
- `stylua --check src`: PASS (exit `0`).
- `selene src/client/Strings.luau src/client/StatsUi.client.luau src/client/GarageInspect.luau src/client/ShopCardHelper.luau`: PASS (`0 errors, 0 warnings, 0 parse errors`).
- `python tools/run_tests.py --require-types`: PASS (`compile: 382 ok, 0 failed`, `require cycles: 0`, `types: 0 new`, `163/163 PASS`).
