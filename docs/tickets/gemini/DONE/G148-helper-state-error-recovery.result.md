# G148 Result: Quest, Pass, Crew, Skills & Legacy Helper State-Transition & Error-Recovery Audit

## Summary
- Audited `QuestHelper`, `PassHelper`, `CrewHelper`, `SkillsHelper`, and `LegacyHelper` alongside their UI contracts and expanded offline tests for state transitions and `NaN` / malformed attribute error recovery.

## Helper Hardening
- **`src/client/PassHelper.luau`**: Guarded `progress` and `countdown` against `NaN`, non-number, negative, and `math.huge` inputs so clamped bars/timers never propagate `NaN`.
- **`src/client/CrewHelper.luau`**: Guarded `n()` against `math.huge`, normalized `money` (`safeMoney`) and `nowSec` in `view()`, and rejected `NaN`/`math.huge` in `paidText` so corrupt values never enable hiring or format `$nan`.
- **`src/client/SkillsHelper.luau`**: Hardened `rankUpText` against `NaN` and `math.huge` rank comparisons.
- **`src/client/LegacyHelper.luau`**: Added `NaN` self-equality guards in `briefing` on `steps`, `ends`, and `now`.

## Tests Expanded
- `tests/test_quest_ui.luau`, `tests/test_pass_ui.luau`, `tests/test_crew_ui.luau`, `tests/test_skills_ui.luau`, and `tests/test_legacy_ui.luau`: verified active -> done / open -> full / locked -> ready -> claimed state transitions, tie-breaking, malformed strings, and `NaN`/negative attribute recovery.

## Verification
- `stylua` formatted all 9 modified `.luau` files cleanly (`stylua --check src tests` exit `0`).
- `selene src` -> `0 errors, 0 warnings`.
- `python -u tools/run_tests.py --require-types` -> `compile: 382 ok, 0 failed`, `require cycles: 0`, `types: 0 new`, `163/163 PASS`.
