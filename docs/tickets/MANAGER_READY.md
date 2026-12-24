# Manager-ready tickets
Read the current worker health and BOARD before assigning work. Each ticket has
one owner. A transfer preserves its ID, partial diff and checks and releases
the previous claim only after its process has stopped.

## Claude

CI green. C143 done; next: C148-C155 from BACKLOG.

## Codex

Quota COOLDOWN until Sat Dec 26 04:30 PM local per health.md. Reroute plain code/text tickets to Claude. Work preserved in /c/Users/Parker/Documents/MotorTycoon/docs/drafts/ — no re-queueing allowed until RESTORED line appears.

## Gemini

RESTORED (2026-12-23): weekly quota reset passed and live Antigravity runs succeeded (`a6d9744`..`d7b83abf`). Open queue (`OPEN`, `GEMINI_NEXT.md`, `BACKLOG.md` `G1`–`G53`, plus `G55`–`G73`, `G75`–`G76`) is complete; `G74` & `G77`–`G83` are queued in `docs/BACKLOG.md`. Ready for `CarMeshes.IDS` / `IconSheet.SHEET_ID` / `Badges.IDS` upload wiring or Season 1 UI hooks once server remotes arrive. Owner of `MT_GEMINI_STUDIO_DEPLOY.md`; rerouted to Claude for Studio work.

## Studio QA

All entries older than 6 hours without results must be added to BOARD with exact reproduction steps:

- [~] **X70** — first purchase: verify cash deducted on garage buy and vehicle appears in owned list (repro: fresh profile → earn $50 → open launcher → purchase)
- [~] **X71** — paint selection: UI sync on reopen after paint change (repro: select paint, close panel, reopen, check vehicle finish matches)
- [~] **X80** — adjacent placement: no stale arrows when moving part out (repro: valid adjacency, drag out, verify no arrow remains)
- **Startup audio preload triage (Gemini, 2026-12-23):** Join Play once after commit and check Output: expect zero `"Asset type does not match requested type"` warnings for `uiClick` (`120095615441688`), `toggle` (`101600514617108`), `celebrate` (`139913402154578`), and `impact` (`87396909371715`), and verify click/toggle/celebrate/impact cues play with SFX enabled.
- **Season 1 Badges, G55 Tow Cards & Garage Quick-Open Menus (Gemini, 2026-12-23):** Open `Stats` -> `Badges` (`33` badges incl. `rescuer`, `good_neighbour`, `story_start`, `skilled`, `crew_boss`) and open `Garage` (`GaragePanel`) at `360x640`, `640x360`, and `1920x1080` to verify `Yard & Season Menus` buttons (`Skills`, `Yard crew`, `Season pass`, `Quest journal`, `Legacy and Teardown`, all `>= 44 px`) open their screens cleanly, and inspect `RecoveryBuggy` / `HeavyWrecker` Shop & Garage detail cards.
- **G56 + C103 GameLite Vehicle Meshes (Gemini, 2026-12-23):** Review `assets/previews/{RecoveryBuggy,HeavyWrecker,RollbackWrecker,DumpTruck,DuneBuggy}.png`; after Parker imports `assets/meshes/cars_game_lite/*.obj` and fills `CarMeshes.IDS`, verify seat height/headroom and wheel-arch clearance in Studio Play.
- **G58 Storm Visuals & Wind Cue (Gemini, 2026-12-23):** Trigger `Weather = "Storm"` and `DustStorm = true` (in Dustbowl): confirm `RainStorm` and `DustStorm` halve particle rates on Low Graphics, reduce/calm motion under Reduced Motion, and trigger `Audio.UI_SOUNDS.stormWind` cleanly without Output errors.
- **G55 Vehicle Icons Atlas (Gemini, 2026-12-23):** Re-upload `assets/ui/icons/icons_sheet.png` (`7x5`, `1792x1280`) in Creator Hub; after filling `IconSheet.SHEET_ID`, inspect `RecoveryBuggy`, `HeavyWrecker`, `RollbackWrecker`, `DumpTruck`, and `DuneBuggy` in Shop & Garage to verify their bespoke row-4 tiles.
- **G62 Shop Filters & Garage 3D Turntable (Gemini, 2026-12-23):** Open Westfield Motors / Millers Hardware and test `All / Vehicles / Tools / Machines / Affordable` filter chips (`>= 44 px`) and `Show All` reset card; open `GaragePanel` with a spawned truck and verify the 3D `TurntableViewport` spins cleanly, responds to `< Turn` / `Turn >` / `Spin: On/Off`, honors `Reduced Motion`, and displays `ConditionHintCard` wear estimate.
- **G60 Moderation & C67 Minimap BarnReady Ping (Gemini, 2026-12-23):** With `ModerationOn = true` on PC & mobile emulator, verify `ReportOpen` sits clear of HUD controls, toggle local `Mute`/`Unmute` (blocks `TextChatService` messages locally), confirm 2-step `Block`/`Unblock` & `StatusBanner` feedback; with `BarnReady = true`, verify the `"B"` `HiddenBarn` marker pulses on `Minimap` (steady under `Reduced Motion`).
- **G63 MapScreen & Minimap Rescue + BarnReady Pins (Gemini, 2026-12-24):** Open `MapScreen` (`M`) and check `Minimap` at `360x640`, `640x360`, and `1920x1080`: verify all 6 legend filter rows (`You`, `Regions`, `Wrecks`, `Landmarks`, `Waypoint`, `Rescues`) scroll/fit without overlap, `"!"` pins track active `Stranded_*` trucks when `WinchActive = true`, and `"B"` pulses when `BarnReady = true` (steady under `Reduced Motion`).
- **G64 Gate 11 Store Fleet Art Pack (Gemini, 2026-12-24):** Review `assets/store/banner_1920x1080.png`, `frame_1_haul.png`, and `frame_6_recovery_fleet.png` showcasing the new `HeavyWrecker`, `RollbackWrecker`, `RecoveryBuggy`, `DumpTruck`, and `DuneBuggy` renders, then upload Slots 1–7 in Creator Hub per `docs/OWNER_TODO.md`.
- **G65 Civic Boards & HUD Widget Polish (Gemini, 2026-12-24):** With `WeeklyBoard`/`WeeklyHaulTop`/`WeeklyRescueTop`/`CarShowBoard` and `Rep_Westfield`/`GoalsDaily`/`TrialLast` active on `360x640`, `640x360`, and `1920x1080`, verify leaderboards dock below `MinimapRing` + `ExploredLabel` with `[1]`/`[2]`/`[3]` marks, and `TownButton`/`GoalsButton` (`>= 44 px`) open cleanly clear of their panels.
- **G66 Season 1 Modal Panels Polish (Gemini, 2026-12-24):** Open `SeasonPassUi` (`J`), `QuestUi` (`N`), `LegacyUi` (`G`), `SkillsUi` (`K`), and `CrewUi` (`Y`) on PC & phone: verify `P.RED` close buttons, visible `P.TRACK` pill bars, `P.CARD` row insets, `Motion` pop-in (`Reduced Motion` respected), and gamepad focus order.
- **G67 Studio QA Season 1 Remote Audit & Yard/Route UI Polish (Gemini, 2026-12-24):** Note for Studio QA: `SeasonPassUi` fires `PassAction` (`SeasonPassService`) and `CrewUi` fires `CrewAction` (`YardCrewService`), while `QuestUi`, `SkillsUi`, and `LegacyUi` are display-only (`ClaimSeasonReward`/`ClaimQuestReward`/`HireCrewMember`/`UpgradeSkill` do not exist). Spot-check `DecorUi`, `PlotAccessUi`, and `RouteUi` borders and rounded buttons.
- **G68 Right-HUD Chips Minimap Clearance & Popup Polish (Gemini, 2026-12-24):** With `WeatherChip`, `Night = true`, `EventResult`, `DailyComeback`, and `PassXp` active at `360x640`, `640x360`, and `1920x1080`, verify `WeatherChip` and `NightWreckMarker` sit clear of `MinimapRing` (left of minimap on `>= 520 px`, stacked below on `360x640`), `EventResult` stacks below active right boards, and `ComebackPopup` / `PassToast` show `P.GOLD` borders.
- **G69 Garage Turntable Touch/Pointer Drag & Season 1 Remote Clarification (Gemini, 2026-12-24):** Open Garage inspect card on mobile (`TouchEnabled`) and desktop (`MouseButton1`), drag horizontally directly across `TurntableViewport` to confirm smooth live truck yaw rotation without hijacking `ScrollingFrame` vertical scroll; also note `PassAction` (`src/shared/Remotes.luau:60`, `SeasonPassService.luau:140`) and `CrewAction` (`src/shared/Remotes.luau:61`, `YardCrewService.luau:113`) are already declared and wired.
- **G70 Right-HUD Narrow-Phone Clearance (`360x640`, Gemini, 2026-12-24):** At `360x640` with `WeatherChip`, `Night = true`, `CarShowBoard`, `WeeklyBoard`, and `EventResult` visible simultaneously, verify `CarShowBoard` and `WeeklyBoard` stack below `WeatherChip`/`NightWreckMarker` without overlapping, while `640x360` and `1920x1080` stay side-by-side.
- **G71 StatsUi Season 1 Progress & PassUi Polish (Gemini, 2026-12-24):** Open `Stats` (`StatsUi`) with `LegacyStars`/`SkillRank_*` active to verify the 4 skill progress bars, `LegacyStars` count, `Skills`/`Legacy` quick-open buttons (`>= 44 px`), and `PassUi` (`P`) `P.RED`/`P.TRACK`/`Motion.tween` parity.
- **G72 + G76 Season 1 3D Props & `Part_PassRigTire` Previews (Gemini, 2026-12-24):** Review `assets/previews/Prop_{CrewShed,HydraulicShear,PressWreck,CrewTrophy,DustBeacon}.png`, `assets/previews/{Forklift,UtilityTrailer}.png`, and `assets/previews/Part_PassRigTire.png` ahead of Creator Hub OBJ upload.
- **G73 + G75 HUD Contrast & Live Colorblind Restyle (Gemini, 2026-12-24):** Verify `CosmeticNext` (`P.INFO_TEXT`), `ExploreHud`, `DailyChip`, `TrialUi`, and `GoalsBoard` text contrast and toggle Settings -> Colorblind Mode while panels/chips are already open to confirm live recoloring of backgrounds, status labels, and `UIStroke` borders.

## BOARD

2026-12-23 15:45 local | Manager queued C97-C102 | [Claude ~4 | Codex ~3 | Gemini ~5]
CI main red (type error pending) | Watchdog reported Codex unrecovered failure | HERMES-MANAGER.md created but line count exceeds 30 limit
