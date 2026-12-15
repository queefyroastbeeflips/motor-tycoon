# Result: G17 - Title, loading and spawn screens

- Status: DONE
- Completed UTC: 2026-12-15 07:27 UTC

## Changes
- `src/client/LoadingHelper.luau`:
  - Created pure helpers merging `Config/Guide.STEPS` and `Strings.loadingTips()` (`buildTips`, `nextTipIndex`, `tipAt`), bounded `[0, 1]` `ContentProvider` preload progress & `MAX_SECONDS` dismissal (`preloadRatio`, `computeProgress`, `shouldDismiss`), `reducedMotion` respawn fade durations (`fadeDurations`), and responsive `360x640` / `640x360` / `1920x1080` layout calculations (`loadingCardLayout`, `welcomeLayout`).
- `src/client/Loading.client.luau`:
  - Upgraded the branded Motor Tycoon loading screen with `"MT"` emblem/logo badge, `UiKit.PALETTE`/`FONTS` styling, progress bar driven by `ContentProvider:PreloadAsync`, tip rotator wired to `Config/Guide`, responsive viewport/`PreferredTextSize` updates, and a `RespawnFade` transition bound to `CharacterRemoving`/`CharacterAdded` honoring `reducedMotion`.
- `src/client/Starter.client.luau`:
  - Upgraded the first-join / `?` welcome card using `UiKit.PALETTE`, `FONTS`, `fit`, `enforce`, `focusOnOpen`, `closeOnB`, `wireFeedback`, and `LoadingHelper.welcomeLayout` with a scrollable step container and `44x44+` action button across `360x640`, `640x360`, and `1920x1080`, preserving `+$` money popouts and `ExploreHud`/`DriveHint`/`HelpButton`.
- `tests/test_loading_ui.luau`:
  - Added offline tests covering `Config/Guide` tip inclusion, preload progress bounds, `reducedMotion` fade durations, and `360x640`/`640x360`/`1920x1080` layout geometry.

## Verification
- `stylua src/client/LoadingHelper.luau src/client/Loading.client.luau src/client/Starter.client.luau tests/test_loading_ui.luau` -> exit 0
- `stylua --check src` -> exit 0
- `selene src` -> `0 errors, 0 warnings, 0 parse errors` (exit 0)
- `python tools/run_tests.py --require-types` -> exit 0 (`compile: 275 ok, 0 failed`, `require cycles: 0`, `types: 0 new`, all tests including `PASS test_loading_ui.luau`)
