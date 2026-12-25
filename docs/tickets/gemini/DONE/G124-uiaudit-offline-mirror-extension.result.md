# G124 — `UiAudit.client.luau` Offline Mirror Coverage Extension

**Status:** Complete  
**Date:** 2026-12-25  
**Scope:** `src/client/UiAudit.client.luau`, `tests/test_ui_contracts.luau`

## Summary
- **`src/client/UiAudit.client.luau`**: Extended Studio `RunUiAudit` inspection to also report visible `ScrollingFrame` gamepad focus traps (`[UiAudit] scroll_trap ...` and `scrollTraps` summary counter) alongside `[UiAudit] small` `< 44 px` buttons and per-`ScreenGui` button totals.
- **`tests/test_ui_contracts.luau`**:
  - Expanded `RUN_UI_AUDIT_BUTTON_FILES` from `19` to **`31`** files (covering `ComebackPopup`, `CrewUi`, `GoalsBoard`, `LegacyUi`, `LegendGoal`, `QuestUi`, `ReportMenu`, `SeasonPassUi`, `SkillsUi`, `TownPerks`, `TrialUi`, and `TruckHelp`).
  - Expanded `RUN_UI_AUDIT_HUD_DISPLAY` from `3` to **`20`** HUD scripts (including `AudioFx`, `CarShowBoard`, `Celebrate`, `Combo`, `CosmeticNext`, `EventResult`, `ExploreHud`, `HappeningBanner`, `Headlights`, `Loading`, `Minimap`, `NightWreckMarker`, `PassToast`, `RegionWelcome`, `Sprint`, `WeatherChip`, and `WeeklyBoard`) with static `>= 44 px` button literal checks on all of them.
  - Added automated assertions verifying that `RUN_UI_AUDIT_BUTTON_FILES` covers 100% of `MODAL_PANELS` (`22/22`) and `ENFORCED_HUD_WIDGETS` (`9/9`), and that `UiAudit.client.luau` emits both `[UiAudit] small` and `[UiAudit] scroll_trap`.

## Verification
- `stylua --check src`: PASS (`exit 0`).
- `selene src`: PASS (`0 errors, 0 warnings, 0 parse errors`).
- `python tools/run_tests.py --require-types`: PASS (`compile: 382 ok, 0 failed`, `require cycles: 0`, `types: 0 new`, `163/163 PASS`).
