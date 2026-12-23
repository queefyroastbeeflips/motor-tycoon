# Manager-ready tickets
Read the current worker health and BOARD before assigning work. Each ticket has
one owner. A transfer preserves its ID, partial diff and checks and releases
the previous claim only after its process has stopped.

## Claude

Paused on CI error (C163 region data test failure). C97 verified in a22fc55. Queue refill starts with [C148-C155] when: main branch CI green, or a smaller fix task runs first to restore CI. Blocked items awaiting the type-error fix.

## Codex

Quota COOLDOWN until Sat Dec 26 04:30 PM local per health.md. Reroute plain code/text tickets to Claude. Work preserved in /c/Users/Parker/Documents/MotorTycoon/docs/drafts/ — no re-queueing allowed until RESTORED line appears.

## Gemini

Quota COOLDOWN under 10% weekly rule until 2026-12-20T22:53Z or 5h usage limit passes. Asset and model tasks remain parked until probe succeeds. Owner of MT_GEMINI_STUDIO_DEPLOY.md; rerouted to Claude for Studio work.

## Studio QA

All entries older than 6 hours without results must be added to BOARD with exact reproduction steps:

- [~] **X70** — first purchase: verify cash deducted on garage buy and vehicle appears in owned list (repro: fresh profile → earn $50 → open launcher → purchase)
- [~] **X71** — paint selection: UI sync on reopen after paint change (repro: select paint, close panel, reopen, check vehicle finish matches)
- [~] **X80** — adjacent placement: no stale arrows when moving part out (repro: valid adjacency, drag out, verify no arrow remains)
- **Startup audio preload triage (Gemini, 2026-12-23):** Join Play once after commit and check Output: expect zero `"Asset type does not match requested type"` warnings for `uiClick` (`120095615441688`), `toggle` (`101600514617108`), `celebrate` (`139913402154578`), and `impact` (`87396909371715`), and verify click/toggle/celebrate/impact cues play with SFX enabled.
- **Season 1 Badges, G55 Tow Cards & Garage Quick-Open Menus (Gemini, 2026-12-23):** Open `Stats` -> `Badges` (`33` badges incl. `rescuer`, `good_neighbour`, `story_start`, `skilled`, `crew_boss`) and open `Garage` (`GaragePanel`) at `360x640`, `640x360`, and `1920x1080` to verify `Yard & Season Menus` buttons (`Skills`, `Yard crew`, `Season pass`, `Quest journal`, `Legacy and Teardown`, all `>= 44 px`) open their screens cleanly, and inspect `RecoveryBuggy` / `HeavyWrecker` Shop & Garage detail cards.
- **G56 + C103 GameLite Vehicle Meshes (Gemini, 2026-12-23):** Review `assets/previews/{RecoveryBuggy,HeavyWrecker,RollbackWrecker,DumpTruck,DuneBuggy}.png`; after Parker imports `assets/meshes/cars_game_lite/*.obj` and fills `CarMeshes.IDS`, verify seat height/headroom and wheel-arch clearance in Studio Play.
- **G58 Storm Visuals & Wind Cue (Gemini, 2026-12-23):** Trigger `Weather = "Storm"` and `DustStorm = true` (in Dustbowl): confirm `RainStorm` and `DustStorm` halve particle rates on Low Graphics, reduce/calm motion under Reduced Motion, and trigger `Audio.UI_SOUNDS.stormWind` cleanly without Output errors.

## BOARD

2026-12-23 15:45 local | Manager queued C97-C102 | [Claude ~4 | Codex ~3 | Gemini ~5]
CI main red (type error pending) | Watchdog reported Codex unrecovered failure | HERMES-MANAGER.md created but line count exceeds 30 limit
