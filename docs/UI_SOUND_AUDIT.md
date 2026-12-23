# UI Sound & Feedback Audit (G14 / G52)

Every UI and gameplay feedback cue is configured in one table (`Audio.UI_SOUNDS` in `src/shared/Config/Audio.luau`) and routed through `UiKit.playFeedback(kind)`, `UiKit.wireFeedback(button, kind)`, and `UiKit.notifyFeedback(text)` in `src/client/UiKit.luau`, or `playCue(cueName)` in `src/client/AudioFx.client.luau`. Replacing any placeholder `""` `SoundId` in `Audio.UI_SOUNDS` enables that cue globally in one edit without code changes.

## Configured Cues (`Config/Audio.UI_SOUNDS`)
| Key | Status | SoundId | Trigger Hooks |
|---|---|---|---|
| `click` | Active (CC0 upload) | `rbxassetid://120095615441688` | Automatic global `AudioFx.client.luau` `GuiButton.Activated` listener (skips buttons tagged `UiFeedbackCustom = true`). |
| `toggle` | Active (CC0 upload) | `rbxassetid://101600514617108` | Available via `UiKit.wireFeedback(btn, "toggle")` or `UiKit.playFeedback("toggle")` for switches/toggles. |
| `success` | Placeholder (`""`) | `""` | `UiKit.notifyFeedback(text)` on `bought`, `unlocked`, `complete`, `delivered`, `fitted` toasts + `Celebrate.client.luau` banner (`Audio.IDS.celebrate`). |
| `error` | Placeholder (`""`) | `""` | `UiKit.notifyFeedback(text)` on `not enough`, `can't`, `cannot`, `full`, `too `, `failed`, `expired`, `locked` toasts + locked Shop & Parts card buttons (`UiKit.wireFeedback(..., "error")`). |
| `cash` | Placeholder (`""`) | `""` | Automatic positive `leaderstats.Money` delta listener in `AudioFx.client.luau` + `UiKit.notifyFeedback(text)` on `+$`, `sold`, `paid`. |
| `purchase` | Placeholder (`""`) | `""` | `AudioFx.client.luau` `playCue("purchase")` on `Notify` purchase/unlock messages (`Purchased!`, `Bought ...`, reward `unlocked`, excluding errors/sales/`Not unlocked yet`). |
| `levelUp` | Placeholder (`""`) | `""` | `AudioFx.client.luau` `playCue("levelUp")` when `player:GetAttribute("Tier")` advances above the player's joined baseline tier. |
| `towHooked` | Placeholder (`""`) | `""` | `AudioFx.client.luau` `playCue("towHooked")` on `WinchState` `active` `false/nil -> true`, vehicle `TowLoad` `0/nil -> > 0`, and vehicle `TrailerHitched` `false -> true`. |
| `stormWind` | Placeholder (`""`) | `""` | `AudioFx.client.luau` `playCue("stormWind")` on `Workspace` `Weather == "Storm"` or `DustStorm` onset (`15 s` cooldown). |

## Client UI Action Inventory (Gaps vs Wired Hooks)
| Screen / File | UI Action | Feedback Kind | Before G14 | After G14 Hook |
|---|---|---|---|---|
| Global Buttons (`AudioFx.client.luau`) | Tap any open/close/tab/row button | `click` | Wired via `Audio.IDS.uiClick` | Preserved cleanly; respects `UiFeedbackCustom`. |
| Server Toasts (`init.client.luau` `Notify`) | Insufficient funds / full truck / cooldown / failure | `error` | Color-only border tint (silent) | `UiKit.notifyFeedback` -> `UiKit.playFeedback("error")`. |
| Server Toasts & `Money` (`init.client.luau` / `AudioFx.client.luau`) | Deal sales, contract payouts, rewards, auction payout, daily claim | `cash` | Border tint only (silent) | `Money.Changed` + `Notify` -> `UiKit.playFeedback("cash")`. |
| Shop Panel (`init.client.luau`) | Buy item / Pin goal / Tap Locked item | `click`, `success`, `cash`, `error` | Click only; Locked button was completely silent | `Buy`/`Pin` click + `Notify` purchase success/error + explicit `error` cue on locked cards. |
| Truck Parts (`PartsUi.client.luau`) | Buy / Fit / Build recipe / Tap Locked part | `click`, `success`, `error` | Click only; Locked button silent | Explicit `error` cue on locked parts; purchase/fit toasts feed `success`/`error`. |
| Garage & Paint (`GarageInspect.luau`) | Select paint swatch / Save or Reset nickname | `click`, `success`, `error` | Click only | Swatches & buttons play `click`; server `SetPaint` responses trigger `Notify` cues. |
| Auction (`AuctionUi.client.luau`) | Search / Go / List / Buy / Cancel / Collect / Load error | `click`, `cash`, `error` | Click only; error banners silent | Load/action failures covered by `Notify` `error` + payout delta triggers `cash`. |
| Trading (`TradeUi.client.luau`) | Invite / Offer tap / Lock Offer / Confirm / Cancel | `click`, `success`, `error` | Click only | Lock/confirm completions & refusals route through `Notify` cues. |
| Crates & Rolls (`RollUi.client.luau`) | Roll crate / Retry load | `click`, `success`, `error` | Click only | Crate results/errors route through `Notify` cues (`Rolls` spend/reward). |
| Daily Jobs (`JobsUi.client.luau`) | Claim reward / Reroll job | `click`, `cash`, `error` | Click only | Cash payouts trigger `Money.Changed` `"cash"` cue. |
| Settings & Codes (`SettingsUi.client.luau`) | Toggle options / Plus-Minus volume / Redeem code | `click`, `toggle`, `success`, `error` | Click only | Respects updated `sfxVolume` & `SfxMuted`; code outcomes fire `Notify` cues. |
| Build, Decor, PlotAccess (`BuildUi`, `DecorUi`, `PlotAccessUi`) | Place / Remove / Buy / Trust / Block | `click`, `success`, `error` | Click only | Place/buy refusals & completions route through `Notify` cues. |
| Winch, TruckHelp, Headlights, Horn (`WinchUi`, `TruckHelp`, `Headlights`) | Hook / Reel / Flip / Recall / Lights / Horn | `click`, `toggle`, `error` | Click only (horn uses `Audio.IDS.horn`) | Action refusals fire `Notify` `"error"`. |
| Celebration Banner (`Celebrate.client.luau`) | Major milestone / first sale | `celebrate` | Wired to `Audio.IDS.celebrate` | Preserved (`Audio.IDS.celebrate`). |

## G52 Sound Pass Audit (`AudioFx.client.luau` Cue List vs Gameplay Events)
- **Audited `Audio.UI_SOUNDS` vs live gameplay events:** `click`, `toggle`, `success`, `error`, and `cash` were covered by G14, while shop/part/decor purchases, yard tier advancements (`Tier`), and tow/winch hook transitions (`WinchState`, `TowLoad`, `TrailerHitched`) had no dedicated cue entries or `AudioFx.client.luau` listeners.
- **Added `playCue(cueName)` helper:** Routes `Audio.UI_SOUNDS[cueName]` through `oneShot(spec.id, spec.volume, spec.pitch)`, guaranteeing 0 `Sound` instances and 0 errors when `id == ""`, `nil`, invalid, `sfxVolume == 0`, or `SfxMuted == true`.
- **Non-duplicative event hooks:**
  - `purchase`: Listens to `Remotes.get("Notify").OnClientEvent` for confirmed purchase/unlock notices (`Purchased!`, `Bought ...`, `unlocked` excluding `Not unlocked yet`, `bought your`, `Purchase failed`, and `error`/`cash` classifications), leaving `click` and `cash` (`leaderstats.Money` delta) untouched.
  - `levelUp`: Listens to `player:GetAttributeChangedSignal("Tier")` and triggers only when the tier increases above the player's joined baseline (avoiding false triggers on login and avoiding overlap with `Celebrate.client.luau`).
  - `towHooked`: Listens to `Remotes.get("WinchState")` (`active` transitioning from `false`/`nil` to `true`), plus owned vehicle `TowLoad` (`0`/`nil` -> `> 0`) and `TrailerHitched` (`false` -> `true`) transitions.
- **Offline safety coverage (`tests/test_audio_fallback.luau`):** Verifies all 8 `Audio.UI_SOUNDS` entries, silent fallback for `purchase`/`levelUp`/`towHooked` on empty/nil/invalid ids and zero/muted volume, 1 valid `Sound` creation with a test `rbxassetid://`, and static presence of the 3 hooks in `AudioFx.client.luau`.

## Next Owner Step
Upload short CC0 sound effects (`success`, `error`, `cash`, `purchase`, `levelUp`, `towHooked` — plus `horn` if still unset) in Roblox Studio Asset Manager and paste their `rbxassetid://...` strings into `Audio.UI_SOUNDS` in `src/shared/Config/Audio.luau`. No client UI code changes needed.

## Studio Startup Preload Fix (2026-12-23, Gemini)
Verified via Roblox Economy API that all four `Audio.IDS` slots (`120095615441688`, `101600514617108`, `139913402154578`, `87396909371715`) are valid `AssetTypeId: 3` Audio assets. Updated `LoadingHelper.collectSoundIds` + `Loading.client.luau` to pass temporary `Sound` instances (and `ImageLabel` for `IconSheet.SHEET_ID`) to `ContentProvider:PreloadAsync` instead of bare string IDs so startup preloading requests the Audio asset type cleanly.
