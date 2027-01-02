# G180 Result — JobsUi, RollUi & QuestUi `MIN_BODY_TEXT` Floor & Wrap Headroom

- Status: DONE
- Files changed:
  - `src/client/JobsUi.client.luau`
  - `src/client/RollUi.client.luau`
  - `src/client/QuestUi.client.luau`
  - `tests/test_quest_ui.luau`
- Summary:
  - Replaced all remaining `UiKit.MIN_READABLE_TEXT` (11 px) text constraint floors with `UiKit.MIN_BODY_TEXT` (14 px) across `JobsUi.client.luau`, `RollUi.client.luau`, and `QuestUi.client.luau`.
  - Enabled `TextWrapped = true` and `UiKit.fontSize(...)`-scaled multi-line card, button, track, and footer heights so `PreferredTextSize = Largest` (1.4x) text scaling wraps cleanly without overlap or clipping on `360x640` mobile screens.
  - Added `G180` static UI contract assertions in `tests/test_quest_ui.luau` guarding against `MIN_READABLE_TEXT` or `initPal` regressions and verifying `MIN_BODY_TEXT` and wrapping.
- Verification:
  - `stylua --check tests/test_quest_ui.luau src/client/JobsUi.client.luau src/client/QuestUi.client.luau src/client/RollUi.client.luau`: exit 0.
  - `run_subset.py tests/test_quest_ui.luau tests/test_ui_contracts.luau`: `compile: 7 ok`, `PASS tests/test_quest_ui.luau`, `PASS tests/test_ui_contracts.luau`.
