# G58 Result — Storm Weekend Visuals & Wind Sound Cue

- **Status:** DONE
- **Changed files:**
  - `src/client/DustStorm.client.luau`: added `lowGraphics()` check (halves `grit.Rate`) and `Motion.isReduced(player)` check (`0.55x` rate and zero particle spin `RotSpeed`) matching `RainStorm.client.luau`.
  - `src/shared/Config/Audio.luau`: added `stormWind = { id = "", volume = 0.4, pitch = 1.0 }` to `Audio.UI_SOUNDS` (safe silent placeholder until uploaded).
  - `src/client/AudioFx.client.luau`: wired `checkStormWind()` on `Workspace` `Weather == "Storm"` or active `DustStorm` attribute transitions to trigger `playCue("stormWind")` with a `15 s` cooldown (silent/no-op while `stormWind.id == ""` or muted).
  - `tests/test_audio_fallback.luau`: added `stormWind` to fallback/silent/volume/valid-id/static hook verification.
  - `docs/UI_SOUND_AUDIT.md`: added `stormWind` row to `Audio.UI_SOUNDS` table.
- **Verification:**
  - `stylua --check src` -> exit `0`
  - `selene src/client/DustStorm.client.luau src/shared/Config/Audio.luau src/client/AudioFx.client.luau` -> `0 errors, 0 warnings, 0 parse errors`
  - `python tools/run_tests.py --require-types` -> `PASS test_audio_fallback.luau`, `PASS test_ui_audio.luau`, `PASS test_weather_config.luau`, `PASS test_dustbowl.luau`, `types: 0 new`
- **Studio Check Needed:**
  - Toggle `Weather = "Storm"` and `DustStorm = true` (in Dustbowl): verify `RainStorm` + `DustStorm` particles/tint respond to Low Graphics and Reduced Motion, and confirm `stormWind` cue fires without Output errors (audible once owner uploads a wind SFX ID to `Audio.UI_SOUNDS.stormWind.id`).
