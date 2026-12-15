# G37 Result — Icon Key Coverage

- **Status:** DONE
- **Changed files:**
  - `src/client/IconSheet.luau` (added `IconSheet.hasTile`, `IconSheet.hasTag`, `BADGE_ICON` + `hasBadge`/`keyForBadge`/`tagForBadge`, `PASS_KIND_ICON` + `hasPassKind`/`hasPassReward`/`keyForPassReward`, `hasShopItem`, `REGION_ICON` + `SECRET_REGION_FALLBACK` + `hasRegion`/`keyForRegion`/`tagForRegion`)
  - `tests/test_icon_coverage.luau` (covers all 28 badges in `Badges.IDS`, free/premium rewards across all 40 `Pass.LEVELS`, all `Shops` items and kind fallbacks, all `Regions.list` non-secret and secret fallback mappings, and 7x4 atlas rects)
  - `docs/ICONS_STATUS.md` (added `## Fallback Icon Mappings (G37)` section listing fallback icon keys and tags)
- **Verification:**
  - `stylua --check src` -> exit `0`
  - `selene src` -> `0 errors, 0 warnings, 0 parse errors`
  - `python -u tools/run_tests.py --require-types` -> `compile: 290 ok, 0 failed`, `require cycles: 0`, `types: 0 new`, `PASS test_icon_coverage.luau` (all 97 test files passed)
