# Result: G28 — Shop & Store Panel Polish

- **Status:** DONE (`stylua`, `selene`, `luau-compile`, `luau-lsp --require-types`, and `test_shop_ui.luau` passed)
- **Changes:**
  - Created [src/client/ShopCardHelper.luau](../../../src/client/ShopCardHelper.luau) classifying shop items across tiers 1..6 via `SkinSwatches.rarityColor`, formatting prices, computing `available` / `short` / `locked` / `owned` / repeatable `Machine` states, and managing 2-step Buy confirm (`"Buy"` -> `"Confirm?"` with amber border).
  - Updated Shop rendering in [src/client/init.client.luau](../../../src/client/init.client.luau) with rarity badges, rarity borders, formatted pricing, status cards, 44 px Pin & Buy buttons, and 2-step confirmation (no new remotes).
  - Created [tests/test_shop_ui.luau](../../../tests/test_shop_ui.luau).
- **Checks:** `stylua`, `selene` (0 errors/warnings), `python -u tools/run_tests.py --require-types` (`compile: 287 ok, 0 failed`, `0 new` types, `PASS test_shop_ui.luau`).
