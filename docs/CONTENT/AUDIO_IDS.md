# Uploaded audio ids (owner uploaded 2026-12-02, Kenney CC0 packs)

Source: Kenney "Interface Sounds" and "Impact Sounds", both CC0 (kenney.nl/assets/interface-sounds, /impact-sounds).
Uploaded by owner to Creator Hub (account ProjectEvolution), Asset Privacy "Restricted" (default). Read from the Creator Hub list by the planner
on 2026-12-02 ~22:20. The list does NOT show moderation status, so every id below is UNVERIFIED until it plays in Studio.

## Slots in src/shared/Config/Audio.luau (build lane: paste these)
| Slot | Use this id | File |
|---|---|---|
| uiClick | rbxassetid://120095615441688 | click_001 |
| toggle | rbxassetid://101600514617108 | toggle_001 |
| celebrate | rbxassetid://139913402154578 | confirmation_001 |
| impact | rbxassetid://101279453194662 | impactMetal_heavy_000 |
| engine | keep the placeholder (no engine loop yet) | |

## Spares for later (cash register, select, hook, glass)
confirmation_002 118845826007467, confirmation_003 107892009166673, confirmation_004 135700087603797, drop_001 73255377137979,
select_001 94625611099777, switch_001 139318922662255, close_001 117696075456562, back_001 125499832171783,
impactGeneric_light_003 87396909371715, impactGlass_heavy_003 130729121663586.
A name shown as "########" (id 96182116445731) was censored by Roblox, do not use it.

## Test before trusting (build lane, Studio, TEST place)
1. Put each of the four ids in, press play, trigger each sound once. Output must show no "Failed to load sound" or "not approved" line.
2. If a sound is silent: the asset may still be in moderation, or the experience lacks permission to use a Restricted audio asset.
   Fix is on the owner's side in Creator Hub (asset permissions for the experience). Tell the planner, do not work around it.
3. The game must still run with any slot empty.


## Studio check 2026-12-03 (build lane Q15 run, seen by planner)
Output showed: toggle, uiClick and celebrate loaded; the engine placeholder loaded; impact rbxassetid://101279453194662 (impactMetal_heavy_000) FAILED: 'Asset is not approved for the requester' and Asset Manager shows a warning triangle on it. Replace the impact slot with a spare (try impactGeneric_light_003 87396909371715), play it in Studio, and keep only ids that load.

## Studio startup audio asset triage (2026-12-23, Gemini)
Studio QA (`2026-12-22 15:49 UTC`) reported `"Asset type does not match requested type"` on startup for:
- `120095615441688` (`uiClick`) — Economy API `details`: `Name: "click_001"`, `AssetTypeId: 3` (Audio), Creator `ProjectEvolution` (`471640597`).
- `101600514617108` (`toggle`) — Economy API `details`: `Name: "toggle_001"`, `AssetTypeId: 3` (Audio), Creator `ProjectEvolution` (`471640597`).
- `139913402154578` (`celebrate`) — Economy API `details`: `Name: "confirmation_001"`, `AssetTypeId: 3` (Audio), Creator `ProjectEvolution` (`471640597`).
- `87396909371715` (`impact`) — Economy API `details`: `Name: "impactGeneric_light_003"`, `AssetTypeId: 3` (Audio), Creator `ProjectEvolution` (`471640597`).

Root cause: all four IDs are valid Audio assets (`AssetTypeId: 3`), not wrong asset types. `src/client/Loading.client.luau` previously passed raw `rbxassetid://...` string IDs from `Audio.IDS` and `Audio.UI_SOUNDS` directly into `ContentProvider:PreloadAsync(preloadTargets)`, where Roblox treats bare strings as Image requests and rejects `AssetTypeId: 3` with `"Asset type does not match requested type"`. Fixed `Loading.client.luau` + `LoadingHelper.collectSoundIds` to wrap preloaded audio IDs in deduplicated `Sound` instances (`Sound.SoundId = assetId`) and destroy them after `PreloadAsync`. Config/Audio.luau did not need ID replacements.
