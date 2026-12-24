# G90 Result — Season 1 mobile layout & touch-target audit

- **Backlog item:** G90 (`SeasonPassUi`, `QuestUi`, `CrewUi` mobile `360x640` clearance, `>= 44 px` touch targets, `>= 14 px` text, and wrapped copy)
- **Status:** DONE (offline checks pass; live Studio/device emulator visual inspection not run)

## Changes Made
- `src/client/SeasonPassUi.client.luau`:
  - Set `levelText.Size = UDim2.new(1, -72, 0, 22)` (`y = 40..62`) so it clears the `44x44` `close` button (`1, -52`, `y = 8..52`) cleanly.
  - Adjusted `bar` (`y = 66`), `countdown` (`y = 80, h = 20`), and `list` (`y = 106`, `Size = UDim2.new(1, -24, 1, -114)`), and bumped `countdown` `TextSize` from `13` to `14`.
  - Raised reward row `item` height from `44` to `56` (`>= 44 px` touch target, prevents 3-line clipping at `360px` width).
  - Updated reward cell `TextButton`s to `TextSize = 14`, `TextScaled = true`, `TextWrapped = true`, `UITextSizeConstraint` (`MinTextSize = 12`, `MaxTextSize = 14`), and `4px` `UIPadding` on all sides.
- `src/client/QuestUi.client.luau`:
  - Replaced fixed `UDim2.fromOffset(360, 22)` on `hud` with `UDim2.new(0.92, 0, 0, 24)`, `UISizeConstraint` (`MaxSize = Vector2.new(420, 48)`), `AutomaticSize = Enum.AutomaticSize.Y`, and `TextWrapped = true` so the HUD hint keeps side margins on `360x640`.
  - Kept `title.Size = UDim2.new(1, -72, 0, 28)` clear of `close`, bumped `step.TextSize` from `13` to `14`, and configured `track` (`44 px` tall) with `TextScaled = true`, `TextWrapped = true`, `UITextSizeConstraint` (`MinTextSize = 12`, `MaxTextSize = 14`), and `UIPadding`.
- `src/client/CrewUi.client.luau`:
  - Set `summary` to `y = 54` with `Size = UDim2.new(1, -72, 0, 22)` to clear the `44x44` `close` button, shifted `wages`/`store`/`hire`/`hint` cleanly, and grew `frame` height from `270` to `280` (still fitted by `UiKit.fit`).
  - Configured `hint` (`y = 194, h = 36`) with `AutomaticSize = Enum.AutomaticSize.Y`, `TextWrapped = true`, and `TextYAlignment = Enum.TextYAlignment.Top` so long hints never clip on `360x640`.
  - Configured `hire` (`44 px` tall) with `TextScaled = true`, `TextWrapped = true`, `UITextSizeConstraint` (`MinTextSize = 12`, `MaxTextSize = 16`), and `UIPadding`.
- `tests/test_ui_contracts.luau`:
  - Added Section 10 verifying Season 1 mobile layout & touch-target contracts across `SeasonPassUi.client.luau`, `QuestUi.client.luau`, and `CrewUi.client.luau`: no sub-14 `.TextSize` / `MaxTextSize` / `label` size, `title`/`levelText`/`summary` clearing `close`, `SeasonPassUi` row height `>= 54` (`>= 44`) and cell wrapping/constraints/padding, `QuestUi` `hud` scale-constrained on `360px` and `track` wrapping/constraint, and `CrewUi` `hint` `AutomaticSize.Y` + `hire` wrapping/`MaxTextSize = 16`.

## Checks
- `stylua` on `src/client/SeasonPassUi.client.luau`, `src/client/QuestUi.client.luau`, `src/client/CrewUi.client.luau`, `tests/test_ui_contracts.luau` -> exit `0`
- `stylua --check src` -> exit `0`
- `selene src/client/SeasonPassUi.client.luau src/client/QuestUi.client.luau src/client/CrewUi.client.luau` -> exit `0` (`0 errors, 0 warnings, 0 parse errors`)
- `python tools/run_tests.py --require-types` -> exit `0` (`compile: 382 ok, 0 failed`, `require cycles: 0`, `types: 0 new`, `163` test suites `PASS`)

## Not Verified
- Live Roblox Studio / device emulator visual check at `360x640` and `640x360`.
