# G74 Result — Mobile HUD Season 1 Quick-Access (`MenuToggle`)

- **Status:** DONE
- **Changed files:**
  - `src/client/MenuToggle.client.luau`: required `Strings`, set `MenuGrid` `AutomaticSize = Enum.AutomaticSize.Y` (`276` px wide, 3 columns x `88x44`), and added 5 Season 1 quick-open tiles (`Z_Season_Pass`, `Z_Season_Crew`, `Z_Season_Quests`, `Z_Season_Skills`, `Z_Season_Legacy`) gated by active feature attributes (`PassOn`, `CrewOn`, `QuestOn`, `SkillCount_*`, `LegacyStars`) so mobile players can open every Season 1 panel directly without opening Garage first.
  - `tests/test_ui_contracts.luau`: added G74 checks verifying `MenuToggle` wires `ToggleSeasonPass`, `ToggleCrew`, `ToggleQuests`, `ToggleSkills`, `ToggleLegacy`, `Strings`, `UiKit.enforce`, and `>= 44 px` cells.
- **Verification:**
  - `stylua --check src`, `selene src/client/MenuToggle.client.luau`, `python tools/run_tests.py --require-types` -> exit `0` (`PASS test_ui_contracts.luau`).
- **Studio Check Needed:**
  - On compact phone (`360x640` / `640x360` or `ForceCompact = true`) with Season 1 flags active, tap `Menu` -> confirm Season 1 tiles expand inside `MenuGrid` at `>= 44 px`, open their panels cleanly, and auto-collapse `MenuToggle`.
