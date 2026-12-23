# G55 + C107 + Season 1 Garage Menus Result

- **Status:** DONE
- **Changed files:**
  - `tools/art/make_badges.py` & `assets/ui/badges/` (`badge_rescuer.png`, `badge_good_neighbour.png`, `badge_story_start.png`, `badge_skilled.png`, `badge_crew_boss.png`, `badges_sheet.png`, `badges_sheet.jpg`): generated 5 new `512x512` circular RGBA Season 1 feature badges (33 total in `7x5` sheet) and inspected `badges_sheet.png`.
  - `src/client/BadgeHelper.luau`: added metadata #29–#33 (`rescuer`, `good_neighbour`, `story_start`, `skilled`, `crew_boss`), expanded `hasFullCoverage()` to cover `Badges.FEATURE_IDS`, and mapped `discoveries["ach_<key>"]` local fallback unlocks in `buildStats` and `hasExplicitEarnedFlag`.
  - `src/client/IconSheet.luau`: added `BADGE_ICON` mappings for the 5 `Badges.FEATURE_IDS` badges (`rescuer`, `good_neighbour`, `story_start`, `skilled`, `crew_boss`).
  - `src/client/GarageInspect.luau` & `src/client/Strings.luau`: added `Yard & Season Menus` section (`seasonMenuTargets()` + `fireToggleEvent()`) firing `SkillsUi.ToggleSkills`, `CrewUi.ToggleCrew`, `SeasonPassUi.ToggleSeasonPass`, `QuestUi.ToggleQuests`, and `LegacyUi.ToggleLegacy` cleanly from `GaragePanel` with `>= 44 px` touch targets across both empty and active truck states.
  - `tests/test_badges_ui.luau`, `tests/test_icon_coverage.luau`, `tests/test_garage_inspect.luau`, `tests/test_shop_ui.luau`: verified 33-badge coverage, `ach_<key>` unlocks, `RecoveryBuggy` / `HeavyWrecker` Shop & Garage cards/icons/stat bars, and all 5 Garage quick-open menu BindableEvents.
  - `docs/ICONS_STATUS.md`, `docs/AI_LANES.md`, `docs/tickets/MANAGER_READY.md`: updated badge/vehicle icon inventory, marked `AI_LANES` UI requests done, and queued Studio QA checks.
- **Verification:**
  - `python tools/art/make_badges.py` -> exit `0` (`Generated 33 badges in assets\ui\badges`); visually verified `assets/ui/badges/badges_sheet.png` row 5.
  - `stylua --check src` -> exit `0`
  - `selene src/client/BadgeHelper.luau src/client/IconSheet.luau src/client/GarageInspect.luau src/client/Strings.luau` -> `0 errors, 0 warnings, 0 parse errors`
  - `python tools/run_tests.py --require-types` -> `compile: 380 ok, 0 failed`, `require cycles: 0`, `types: 0 new`, all tests `PASS`.
- **Studio Check Needed:**
  - Verify `Stats` -> `Badges` (`33` cards), `RecoveryBuggy` / `HeavyWrecker` Shop & Garage cards, and `GaragePanel` `Yard & Season Menus` buttons (`Skills`, `Yard crew`, `Season pass`, `Quest journal`, `Legacy and Teardown`) at `360x640`, `640x360`, and `1920x1080`.
