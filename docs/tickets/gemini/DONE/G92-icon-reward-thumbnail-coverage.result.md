# G92 Result — Icon, Badge & Season Pass Reward Thumbnail Coverage

- **Status:** DONE
- **Changed files:**
  - `src/client/IconSheet.luau`: added `COSMETIC_TRACK_ICON` (`r1`/`track_slate` -> `ChromeTrim`, `r2`/`track_ember` -> `Winch`, `r3`/`track_royal` -> `SpectralChrome`), `IconSheet.hasSeasonReward` / `IconSheet.keyForSeasonReward` (maps Season 1 coins, bolts, free/premium milestone keepsakes, and L40 capstone keepsake to valid `IconSheet.TILES`), `IconSheet.hasCosmeticRung` / `IconSheet.keyForCosmeticRung`, and integrated `COSMETIC_TRACK_ICON` into `IconSheet.fallbackGlyph`.
  - `src/client/BadgeHelper.luau`: verified all 28 `Badges.IDS` + 5 Season 1 `Badges.FEATURE_IDS` (`rescuer`, `good_neighbour`, `story_start`, `skilled`, `crew_boss`) match `IconSheet.BADGE_ICON` tags and `assets/ui/badges/badge_<key>.png` files on disk, and synced `out.rescues = titleState.rescues or 0` in `BadgeHelper.buildStats`.
  - `src/client/PassUi.client.luau`: integrated `IconSheet` (`hasSeasonReward`, `keyForSeasonReward`, `createIconBadge`) on `PassUi` reward cells with `RewardLabel` (`14 px` body text beside the `30x30` icon badge), bumped `countdown`, `num`, and `cellButton` text sizes to `14 px` consistently, increased row height to `58 px` (`cells` height `50 px`), and preserved all mobile `UiKit.fit` and G71 `PassUi` checks.
  - `tests/test_icon_coverage.luau`: added `BadgeHelper` full-coverage/tag/assetFile parity checks, explicit Season 1 `Badges.FEATURE_IDS` tile & tag checks, `SeasonPass` + `PassHelper` 40-level reward tile resolution checks, and `CosmeticTrack.RUNGS` tile & `fallbackGlyph` checks.
  - `tests/test_pass_ui.luau`: added `IconSheet.keyForSeasonReward` / `hasSeasonReward` runtime checks and `PassUi.client.luau` static assertions for `IconSheet` badge integration and `>= 14 px` text sizing.
- **Asset audit on disk:**
  - Verified all 33 `assets/ui/badges/badge_<key>.png` files (`28` `Badges.IDS` + `5` `Badges.FEATURE_IDS`) and all 33 `assets/ui/icons/icon_<Tile>.png` files exist on disk.
- **Verification:**
  - `stylua` on changed files + `stylua --check src` -> exit `0`
  - `selene src/client/IconSheet.luau src/client/BadgeHelper.luau src/client/PassUi.client.luau` -> `0 errors, 0 warnings, 0 parse errors`
  - `python -u tools/run_tests.py --require-types` -> exit `0` (`compile: 382 ok, 0 failed`, `require cycles: 0`, `types: 0 new`, all tests passed including `PASS test_icon_coverage.luau`, `PASS test_pass_ui.luau`, `PASS test_badges_ui.luau`, `PASS test_ui_contracts.luau`)
- **Studio Check Needed:**
  - Toggle `PassUi` (`P` with `PassOn = true`) across Desktop and `360x640` portrait to confirm `IconSheet` reward chips (`Coins`, `Bolts`, `VintageBadge`, `SpectralChrome`, `Winch`) and `14 px` wrapped labels render cleanly without clipping.
