# AUDIO-startup-preload-triage Result — Startup Sound PreloadAsync Fix

- **Status:** DONE
- **Root Cause & Asset Verification:**
  - Studio QA (`2026-12-22 15:49 UTC`) reported `"Asset type does not match requested type"` on startup for `120095615441688` (`uiClick`), `101600514617108` (`toggle`), `139913402154578` (`celebrate`), and `87396909371715` (`impact`).
  - Checked Roblox public Economy API (`https://economy.roblox.com/v2/assets/<id>/details`): all four are genuine `AssetTypeId: 3` (Audio) assets owned by `ProjectEvolution` (`471640597`: `click_001`, `toggle_001`, `confirmation_001`, `impactGeneric_light_003`).
  - `src/client/Loading.client.luau` previously inserted bare `rbxassetid://...` string IDs from `Audio.IDS` and `Audio.UI_SOUNDS` into `ContentProvider:PreloadAsync(preloadTargets)`, where bare strings default to Image requests instead of Audio (`AssetTypeId: 3`). `src/shared/Config/Audio.luau` did not need ID changes.
- **Changed files:**
  - `src/client/LoadingHelper.luau`: added `LoadingHelper.collectSoundIds(audioIds, uiSounds)` to trim, validate, and deduplicate non-empty audio asset IDs deterministically.
  - `src/client/Loading.client.luau`: wrapped preloaded audio IDs in temporary `Sound` instances (`Sound.SoundId = assetId`) and `IconSheet.SHEET_ID` in a temporary `ImageLabel`, destroying temporary instances when `ContentProvider:PreloadAsync` finishes.
  - `tests/test_loading_ui.luau`: added offline checks for `LoadingHelper.collectSoundIds` across real `Audio.IDS`/`Audio.UI_SOUNDS` and synthetic blank/duplicate inputs.
  - `docs/CONTENT/AUDIO_IDS.md` & `docs/UI_SOUND_AUDIT.md`: recorded Economy API verification and startup `PreloadAsync` fix.
  - `docs/tickets/MANAGER_READY.md`: queued Studio QA startup log retest under `## Studio QA`.
- **Verification:**
  - `stylua` + `stylua --check src` -> exit `0`
  - `selene src/client/LoadingHelper.luau src/client/Loading.client.luau` -> `0 errors, 0 warnings, 0 parse errors`
  - `python tools/run_tests.py --require-types` -> `compile: 380 ok, 0 failed`, `require cycles: 0`, `types: 0 new`, all tests `PASS` (including `test_loading_ui.luau`, `test_ui_contracts.luau`, `test_audio_fallback.luau`)
- **Studio Check Needed:**
  - Join Play once and verify Output has zero `"Asset type does not match requested type"` warnings for `120095615441688`, `101600514617108`, `139913402154578`, and `87396909371715`, and confirm click/toggle/celebrate/impact cues play cleanly.
