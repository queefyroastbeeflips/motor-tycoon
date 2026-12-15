# Result: G14 - Sound and feedback pass

- Status: DONE
- Completed UTC: 2026-12-15 04:38 UTC

## Changes
- `docs/UI_SOUND_AUDIT.md`:
  - Audited client UI actions across all screens (`Shop`, `Parts`, `Garage`, `Auction`, `Trading`, `Crates/Rolls`, `Daily Jobs`, `Settings`, `Build`, `Decor`, `PlotAccess`, `Winch`, `TruckHelp`, `Headlights`, `Notify`, `Celebrate`) against `click`, `toggle`, `success`, `error`, and `cash` cues.
- `src/shared/Config/Audio.luau`:
  - Added `Audio.UI_SOUNDS` placeholder cue specs (`click`, `toggle`, `success`, `error`, `cash`) so replacing a single `""` ID enables that cue globally, plus `Audio.classifyNotify(text)` (`error` / `cash` / `success` / `info`, guarding `unlocked` vs `locked`).
- `src/client/UiKit.luau`:
  - Added `UiKit.playFeedback(kind)`, `UiKit.wireFeedback(button, kind)`, and `UiKit.notifyFeedback(text)` respecting `SfxMuted` and `Settings.sfxVolume`, capped by `Audio.MAX_ONE_SHOTS`, and safe under the offline test harness.
- `src/client/AudioFx.client.luau`, `src/client/init.client.luau`, `src/client/PartsUi.client.luau`:
  - Wired `UiKit.notifyFeedback` into `Notify` toast handling, added positive `leaderstats.Money` delta `cash` chime hook in `AudioFx.client.luau`, avoided double-clicks via `UiFeedbackCustom`, and wired explicit `error` cues on locked Shop and Parts buttons.
- `tests/test_ui_audio.luau`:
  - Verified `Audio.UI_SOUNDS` entries, `Audio.classifyNotify` routing (`error`, `cash`, `success`, `info`), and safe offline `UiKit.playFeedback`.

## Verification
- `stylua src/shared/Config/Audio.luau src/client/UiKit.luau src/client/AudioFx.client.luau src/client/init.client.luau src/client/PartsUi.client.luau tests/test_ui_audio.luau` -> exit 0
- `stylua --check src` -> exit 0
- `selene src` -> `0 errors, 0 warnings, 0 parse errors` (exit 0)
- `python tools/run_tests.py --require-types` -> `compile: 273 ok, 0 failed`, `require cycles: 0`, `types: 0 new`, `68/68` tests PASS (`PASS test_ui_audio.luau`, exit 0)
