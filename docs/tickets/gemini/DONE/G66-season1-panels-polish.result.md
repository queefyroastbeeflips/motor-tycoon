# G66 Result — Season 1 Modal Panels Visual & Motion Polish

- **Status:** DONE
- **Changed files:**
  - `src/client/SeasonPassUi.client.luau`
  - `src/client/QuestUi.client.luau`
  - `src/client/LegacyUi.client.luau`
  - `src/client/SkillsUi.client.luau`
  - `src/client/CrewUi.client.luau`
- **Summary of Changes:**
  - Styled all 5 Season 1 modal cards with `P.GOLD` `UIStroke` borders, properly themed `P.RED` rounded `close` buttons (`44x44`) + `UiKit.wireFeedback(close, "click")`, visible `P.TRACK` pill progress bars (`SeasonPassUi`, `SkillsUi`, `CrewUi`), styled reward/action buttons (`SeasonPassUi` cells, `QuestUi` `track`, `CrewUi` `hire`), `P.CARD` inset rows/briefings, `ScrollingFrame.Selectable = false` (`SeasonPassUi`, `QuestUi`, `SkillsUi`), `UiKit.focusOnOpen` targeting interactive primary actions first, and `Motion.tween` `PanelScale` (`UIScale` `0.96 -> 1`) open transitions respecting `Motion.isReduced(player)`.
- **Verification:**
  - `stylua --check src` -> exit `0`
  - `selene` on all 5 `src/client/*Ui.client.luau` files -> `0 errors, 0 warnings, 0 parse errors`
  - `python tools/run_tests.py --require-types` -> verified `test_pass_ui`, `test_quest_ui`, `test_legacy_ui`, `test_skills_ui`, `test_crew_ui`, `test_ui_contracts`, `test_motion`, and types clean.
- **Studio Check Needed:**
  - Open each Season 1 modal (`J` Season Pass, `N` Quest Journal, `G` Legacy & Teardown, `K` Skills, `Y` Yard Crew, and via `GaragePanel` quick-open buttons) on PC & phone (`360x640`): verify `P.RED` close buttons, visible `P.TRACK` progress bars, card framing, `Motion` pop-in (`Reduced Motion` respected), and gamepad focus order.
