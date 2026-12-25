# G156 Result: `AudioFx`, `Fx`, `FxPlayer`, and `Celebrate` `ReducedMotion` / `LowGraphics` Rapid-Trigger Debounce & Cleanup Audit

## Summary
Hardened `AudioFx.client.luau`, `Fx.client.luau`, `FxPlayer.luau`, and `Celebrate.client.luau` against rapid-fire triggers, orphaned instances/tweens/hooks, and live `ReducedMotion` / `LowGraphics` / `PreferredTextSize` changes.

## Changes
- `src/client/AudioFx.client.luau`: Added per-cue `CUE_MIN_GAP` (`0.25s`) and UI click `CLICK_MIN_GAP` (`0.06s`) debounces so burst events do not saturate `Audio.MAX_ONE_SHOTS`; pruned destroyed buttons from `hooked` via `AncestryChanged`; added live `CurrentCamera` rebind, `PreferredTextSize` text scaling, and `AtEnd` truncation on `SoundButton`.
- `src/client/Fx.client.luau`: Added `isReducedOrLow()` gating and rapid-trigger debounces across `DismantleStep` (`0.12s` normal / `0.25s` low/reduced unless `final`), `Celebrate` (`0.5s`), and adaptive `moneyPop` tick spacing (`0.45s` / `0.85s`).
- `src/client/FxPlayer.luau`: Added per-preset rapid-trigger debounce (`0.08s` normal / `0.22s` under `lowGraphics` or `reducedMotion`, with optional `force = true`), capped active `MotorFxAnchor` parts (`18` normal / `8` reduced) with oldest-anchor eviction and `AncestryChanged` + fallback cleanup, added `activeAnchorCount()` / `resetCooldowns()` / `clearAll()`, and hooked live `ReducedMotion` & `lowGraphics` attribute listeners to purge active FX/tow beams immediately.
- `src/client/Celebrate.client.luau`: Added `CELEBRATE_DEBOUNCE` (`0.65s`), tracked and cleaned up `activePulse`, `activeSound`, `activeConfetti`, and `activeBanner` cleanly on re-trigger or mid-banner `ReducedMotion` / `lowGraphics` activation, gated confetti spawning on `lowGraphics == true`, and added `AtEnd` truncation + `UITextSizeConstraint` scaling.
- `tests/test_fx_presets.luau` & `tests/test_ui_audio.luau`: Added G156 tests verifying rapid-trigger debounce (`0`), `force = true` override, anchor tracking & `clearAll()`, and client source safety/cleanup contracts.
