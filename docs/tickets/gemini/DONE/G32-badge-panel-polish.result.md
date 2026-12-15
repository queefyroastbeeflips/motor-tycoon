# Result: G32 — Badge & Achievement Panel Polish

- **Status:** DONE (`stylua`, `selene src`, `luau-compile`, and offline `test_badges_ui.luau` passed)
- **Changes:**
  - Created [src/client/BadgeHelper.luau](../../../src/client/BadgeHelper.luau) covering all 28 `Config/Badges.IDS` entries with `assets/ui/badges/badge_<key>.png` metadata, clamped progress calculations, locked silhouette vs earned gold styles, empty/loading/error state cards, responsive grid metrics, and earned-toast payloads.
  - Updated [src/client/StatsUi.client.luau](../../../src/client/StatsUi.client.luau) with `Stats` | `Badges` tabs (`>= 44 px` targets, gamepad `SelectionGroup` navigation), 2/3-column responsive grid, progress bars, locked silhouettes, empty/error states with Retry, and earned badge toast trigger.
  - Created [tests/test_badges_ui.luau](../../../tests/test_badges_ui.luau).
- **Checks:** `stylua --check src`, `selene src` (0 errors/warnings), `python -u tools/run_tests.py --require-types` (`PASS test_badges_ui.luau`).
