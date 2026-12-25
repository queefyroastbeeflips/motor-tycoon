# G158 Result: Season 1 Modals `PreferredTextSize` & Gamepad `connectScrollIntoView` Audit

## Summary
Audited `QuestUi.client.luau`, `PassUi.client.luau`, `SeasonPassUi.client.luau`, `SkillsUi.client.luau`, and `LegacyUi.client.luau` for live `GuiService.PreferredTextSize` (`Largest` 1.4x) scaling, `>= 14 px` text constraints, and gamepad `ShopCardHelper.connectScrollIntoView` + focus links.

## Changes
- `src/client/QuestUi.client.luau`: Wired `ShopCardHelper.connectScrollIntoView(list, false, 8)`, raised `trackTextConstraint.MinTextSize` to `UiKit.MIN_READABLE_TEXT` (`14`), routed label/button sizes through `UiKit.fontSize(...)`, and connected live `GuiService:GetPropertyChangedSignal("PreferredTextSize")` re-layout (`applyTextScale`).
- `src/client/PassUi.client.luau`: Wired `ShopCardHelper.connectScrollIntoView(list, false, 8)`, added 2-column D-pad `UiKit.wireFocusOrder(readyButtons, 2, false)` + `close.NextSelectionDown` focus links, scaled row height and header/reward labels via `UiKit.fontSize(...)`, added `AtEnd` truncation, and connected live `PreferredTextSize` resize.
- `src/client/SeasonPassUi.client.luau`: Wired `ShopCardHelper.connectScrollIntoView(list, false, 8)`, raised `bTextConstraint.MinTextSize` to `UiKit.MIN_READABLE_TEXT`, added 2-column D-pad `UiKit.wireFocusOrder(readyButtons, 2, false)` + `close` links, added `AtEnd` truncation, scaled row/header geometry cleanly when `UiKit.textScale() > 1`, and connected live `PreferredTextSize` resize.
- `src/client/SkillsUi.client.luau`: Wired `ShopCardHelper.connectScrollIntoView(list, false, 8)`, routed `titleConstraint`, `close`, `topLabel`, `name`, and `perk` through `UiKit.fontSize(...)`, and connected live `PreferredTextSize` resize.
- `src/client/LegacyUi.client.luau`: Wired `ShopCardHelper.connectScrollIntoView(bodyScroll, false, 8)`, routed `titleConstraint`, `close`, `stars`, `briefing`, and `result` through `UiKit.fontSize(...)`, and connected live `PreferredTextSize` resize.
- `tests/test_quest_ui.luau`, `tests/test_pass_ui.luau`, `tests/test_skills_ui.luau`, `tests/test_legacy_ui.luau`: Added G158 checks for `ShopCardHelper.connectScrollIntoView`, `PreferredTextSize` listeners, `UiKit.fontSize(...)`, and D-pad focus wiring.
