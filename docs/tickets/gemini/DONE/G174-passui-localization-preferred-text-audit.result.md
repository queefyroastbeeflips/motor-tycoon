# G174: PassUi & SeasonPassUi Localization Keys & UiKit.MIN_BODY_TEXT (>= 14 px) Audit

- **Ticket:** `G174`
- **Status:** Complete
- **Files Changed:**
  - `src/client/PassUi.client.luau`
  - `src/client/SeasonPassUi.client.luau`
  - `tests/test_pass_ui.luau`

## Summary of Fixes
1. **`PassUi.client.luau`:**
   - Replaced hardcoded status/track/level literals (`"Done"`, `"Locked"`, `"Needs pass"`, `"Free "`, `"Pass "`, `"Level "`) with centralized `Strings.t` keys (`PASS_CLAIMED`, `LOCKED`, `PASS_NEEDS_PASS`, `PASS_CLAIM`, `PASS_TRACK_FREE`, `PASS_TRACK_COSMETIC`, `PASS_LEVEL`).
   - Enforced `UiKit.MIN_BODY_TEXT` (`14` px) via `UiKit.enforceMinBodyText` and added `UITextSizeConstraint` (`TextScaled = true`, `TextWrapped = true`) on `RewardLabel`, scaled row height (`math.max(58, bodyPx * 3 + 18)`) and level number column width (`numW = math.max(26, bodyPx + 8)`), and bound `Workspace:GetPropertyChangedSignal("CurrentCamera")` + `ViewportSize` to `applyTextScale()`.
2. **`SeasonPassUi.client.luau`:**
   - Replaced `UiKit.MIN_READABLE_TEXT` with `UiKit.MIN_BODY_TEXT` (`14` px) and `UiKit.enforceMinBodyText`, localized percentage formatting via `Strings.fmt("SETTINGS_VALUE_PCT_FMT", ...)`, scaled row/header spacing for short (`< 500` px height) screens, and added `CurrentCamera` + `ViewportSize` rebind to `applyTextScale()`.
3. **Tests:** Added G174 localization, `>= 14 px` text floor, and `CurrentCamera` contract assertions in `tests/test_pass_ui.luau`.
