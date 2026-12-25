# G128 — Season 1 Helper & UI Copy Localization Sweep (`PassHelper`, `QuestHelper`, `LegacyHelper`, `SkillsHelper`, `CrewHelper`)

**Status:** Complete  
**Date:** 2026-12-25  
**Scope:** `src/client/Strings.luau`, `src/client/PassHelper.luau`, `src/client/QuestHelper.luau`, `src/client/LegacyHelper.luau`, `src/client/SkillsHelper.luau`, `src/client/CrewHelper.luau`, `tests/test_strings.luau`, `tests/test_string_keys.luau`

## Summary
- **`src/client/Strings.luau`**: Added `37` centralized localization keys across Season 1 helper copy: `PASS_*` (`PASS_BOLTS_FMT`, `PASS_KEEPSAKE`, `PASS_COUNTDOWN_DAYS_FMT`, `PASS_COUNTDOWN_HOURS_FMT`, `PASS_XP_GAIN_FMT`, `PASS_CLAIMED_MANY_FMT`, `PASS_CLAIMED_ONE_FMT`), `QUEST_*` (`QUEST_STEP_DONE_LABEL`, `QUEST_TOAST_DONE_FMT`, `QUEST_TOAST_STEP_FMT`), `LEGACY_*` (`LEGACY_STARS_ZERO_FMT`, `LEGACY_STARS_NEXT_FMT`, `LEGACY_STARS_TOP_FMT`, `LEGACY_NO_TEARDOWN`, `LEGACY_BRIEFING_FMT`, `LEGACY_RESULT_DONE_FMT`, `LEGACY_RESULT_TIMEOUT_FMT`), `SKILLS_*` (`SKILLS_PERK_*`, `SKILLS_MAX_RANK`, `SKILLS_TOP_MAX_FMT`, `SKILLS_TOP_NEXT_FMT`, `SKILLS_RANK_UP_FMT`), and `CREW_*` (`CREW_WAIT_*`, `CREW_NEED_TIER3`, `CREW_TIER_FULL`, `CREW_NEED_CASH_FMT`, `CREW_LOCKED_BTN`, `CREW_HIRE_FMT`, `CREW_SUMMARY_FMT`, `CREW_WAGES_FMT`, `CREW_STORED_FMT`, `CREW_PAID_*`).
- **`PassHelper.luau`, `QuestHelper.luau`, `LegacyHelper.luau`, `SkillsHelper.luau`, `CrewHelper.luau`**: Wired `Strings.t` / `Strings.fmt` for every display string while preserving exact English output formats verified by `test_crew_ui`, `test_legacy_ui`, `test_pass_ui`, `test_quest_ui`, and `test_skills_ui`.
- **Tests**: Added sentence punctuation checks in `tests/test_strings.luau` (`LEGACY_NO_TEARDOWN`, `LEGACY_BRIEFING_FMT`, `CREW_NEED_TIER3`, `CREW_TIER_FULL`, `CREW_NEED_CASH_FMT`) and key resolution checks in `tests/test_string_keys.luau`.

## Verification
- `stylua --check src`: PASS (`exit 0`).
- `selene src`: PASS (`0 errors, 0 warnings, 0 parse errors`).
- `python tools/run_tests.py --require-types`: PASS (`compile: 382 ok, 0 failed`, `require cycles: 0`, `types: 0 new`, `163/163 PASS`).
