# Manager-ready tickets — 2026-12-14

Claude and Codex pick up these assignments in their scheduled Hermes chats; Gemini uses the Antigravity OPEN queue. Do not launch a headless worker from this manager run. No Studio, Roblox publishing, spending or credential entry. Mark STARTED/DONE here and in `docs/BOARD.md`.

## Claude
**RESEARCH-BASED (owner wants it perfected from research and good ideas): after C77-C83, do C84-C89. Read docs/DESIGN/RESEARCH_2026-12.md first.**
1. **C84** - RESEARCH: add a joyful moment right after the first sale (sound, short celebration, one line) plus a preview of the next goal ('Next: Tier 1 at $1,500'); client plus server hook, short, reduced-motion safe.
2. **C85** - RESEARCH: first-play bounce: measure and cut time from spawn to the first action (target under 20 s), check loading and spawn flow, trim tips to 2 or 3; note the numbers.
3. **C86** - RESEARCH: 28-day arc: use tools/pace_model.py and the C43 sim to confirm the top tier takes weeks, and that there is always a 1-day, 1-week and 4-week goal; fix Config if the top tier is too fast.
4. **C87** - RESEARCH: social hooks: convoy bonus visible, weekly rescue and haul boards usable, friends can see each other's garage; keep trading behind its kill switch.
5. **C88** - RESEARCH: write docs/DESIGN/MONETIZATION.md for the owner: cosmetic-first ideas (skins, decals, horn sounds, garage themes, a cosmetic season pass), never pay to win, no paid randomness, with price points and what stays free.
6. **C89** - RESEARCH: each week reread docs/DESIGN/RESEARCH_2026-12.md and the Roblox Creator Hub Discovery and Onboarding pages (web), add any new guidance, and queue changes.
**RELEASE PLAN (owner asked 2026-12-15): follow docs/RELEASE_PLAN.md. Do C77-C83 FIRST, then everything else. Manager: update the Status column of docs/RELEASE_PLAN.md every run and keep 6+ release or feature items for Claude.**
1. **C77** - RELEASE G2: complete docs/REMOTES.md so every remote is listed with validation and rate limit; audit that no debug or Studio-only remote can run outside Studio; fix gaps.
2. **C78** - RELEASE G3: speed and teleport guard in log-only mode plus a wallet-jump log line (cash gained per minute over a threshold), flag-gated, pure rule helper.
3. **C79** - RELEASE G4: rerun the economy sim with all newly enabled features (recall fee, rope loss, reputation, retention rewards, repair costs) and fix any runaway or dead sink by Config numbers; write the result in docs/DESIGN.
4. **C80** - RELEASE G8: a trading kill switch flag that disables TradeService and the auction cleanly with a player message; document how to flip it.
5. **C81** - RELEASE G9: telemetry event helper from docs/DESIGN/TELEMETRY.md wired as log-only calls for sessionStart, firstSale, save_failed, walletJump; no network; flag-gated.
6. **C82** - RELEASE G12: refresh docs/LAUNCH_KIT (patch notes for this build, first-week plan, bug form) so they match the features that are actually on.
7. **C83** - RELEASE: write docs/RELEASE_CHECKLIST_FOR_OWNER.md, a short plain list for the owner: settings to check, the order to publish, what to watch the first hour, how to roll back.
**Owner direction reminder (management review 14:55): changes the owner asked for to make the game harder must be SWITCHED ON (flag true) when done, not left off. Turn on recallFee (done), and make guidance default Hints/off (C72). Wrap risky server calls in pcall so one error cannot lock a player's button.**

Take items in order, one at a time; commit per task; keep going until the list is empty (details of each in docs/BACKLOG.md under Claude). C12-C19 and C22 are DONE per docs/BOARD.md; do not redo them.

**FIRST (CI red on main at 42cc170 and aef8d41 - selene warnings fail the lint job):** Fix `roblox_manual_fromscale_or_fromoffset` in `src/client/ComebackPopup.client.luau:37` (use `UDim2.fromOffset`) and in `src/client/ReportMenu.client.luau` (same rule, any `UDim2.new(0, x, 0, y)`). Check: `selene src` exit 0 with 0 warnings, `stylua --check src`, `python tools/run_tests.py --require-types`. Commit as "CI: selene fromOffset in C61/C62 UI". Also: `tests/test_trade.luau` has an uncommitted stylua reformat in the shared checkout; the owner of that change commits or drops it, do not lose it.
C54, C57, C61, C62 are DONE (retention, moderation, comeback popup, report menu; all flags stay OFF). C65 part 1 landed at 9e60390.


DECIDED by management 2026-12-15 (owner wants building not blocked; owner can veto later): retention = options A + C (item rewards on day 7/14, one-time comeback bonus after 3+ days); moderation = rely on Roblox's built-in report plus in-game mute/block, reports only logged on the server (no webhook), blocks also hide the player's tag. Build C54, C57, C61, C62 now behind flags. Pacing 25k/90k/250k/500k and the Flatbed buff are now YOURS to decide (owner said choose best, record it in DECISIONS.md): pick using the economy sim and the C30 options, then build.
1. **C37** - Extract pure rules from ArrivalService and CheckpointService into testable helpers (no behavior change) and add offline tests.
2. **C38** - Same for BarnService and ShowroomService: pure price/unlock rules to helpers plus tests.
3. **C39** - Same for BulletinService, GuideService and FirstTipService: tip ordering, once-only, cooldown rules plus tests.
4. **C40** - Same for ConditionalWreckService, NightWreckService, RadioWreckService, RegionSpawnService: spawn condition rules plus tests.
5. **C41** - Same for MudService, WinchService, TruckHelpService: physics-free rule math (limits, cooldowns, costs) plus tests.
6. **C42** - Harness fakes: add a small Config/Audio/VehicleService fake layer to tests/harness.luau so HornService and similar load offline; then add the HornService test.
7. **C43** - Economy stress sim v3: 30-day player curves for 3 play styles with fixed seed; flag any day cash exceeds the sink by 5x; write findings to docs/DESIGN.
8. **C44** - Update 3 content table check: every planned vehicle, part and region has Config entries, icon key, string key and a test row; list gaps in docs/DESIGN.
9. **C45** - Server remote validation test: every RemoteEvent handler rejects wrong types, NaN, huge numbers and missing args; add tests for the 10 most-used remotes.
10. **C46** - Save data migration design plus pure migrate() helper and tests: old save shapes to current, never loses cash or vehicles.
**PRIORITY (owner): build real game features, not tests. Tests only to protect new code.**
1. **C47** - BUILD Update 3 winch recovery jobs (V2-12): server job that spawns a stuck truck, rewards a solo winch rescue, pay from the world, behind a flag. Wire WinchService, MudService, JobService, Config keys, remotes, notifications.
2. **C48** - BUILD recipes (V2-11) end to end: parts become upgrades, consumed once, server grant plus client remote and a Ledger entry, behind a flag.
3. **C49** - BUILD garage keys (V2-15): one per player per respawn window, opens locked garages and the barn, wired to BarnKeyService and BarnService, behind a flag.
4. **C50** - BUILD two new tow vehicles for Update 3 with Config stats, shop entry, unlock level and payout curve fitted to the economy sim.
5. **C51** - BUILD stuck-truck report events from the live-ops calendar: storm weekend that raises stuck trucks per hour, uses WeatherService and MudService.
6. **C52** - BUILD first-time-player guidance: a short guided first salvage-to-sale path using GuideService and FirstTipService, skipping itself once done.
7. **C53** - BUILD server-side anti-exploit pass: fail-closed rate limiter for unknown keys, bounds on every remote argument, duplicate-claim guards in payouts.
8. **C54** - BUILD retention features from the C23 review: daily streak catch-up, comeback gift after 3 days away, behind flags, wired to DailyService and DataService.
9. **C55** - BUILD DataStore safety: retry with backoff, session lock, save on leave and on shutdown, corrupt-save fallback that never wipes cash or vehicles.
10. **C56** - BUILD performance pass from the C22 budget: cap part and wreck counts per region, stream far wrecks out, remove per-frame work on the server.
11. **C57** - BUILD moderation basics from the C20 design: mute, block and report remotes for chat and trade, with server limits.
12. **C58** - BUILD a small new fun feature of your choice from docs/IDEAS.md that fits the core loop, behind a flag, with Config, server, client hooks and a note in docs.
**REROUTED from Gemini (out of quota until Dec 20). Build these client UI items next:**
1. **C59** - BUILD client UI (Luau) for the winch rescue daily job: stuck-truck marker, rope tension and progress bar, payout toast, flag-gated, phone-safe, using UiKit and Strings (moved from Gemini G54, Gemini is out of quota until Dec 20).
2. **C60** - BUILD recipes and garage keys client UI: recipe list with owned parts, craft button with confirm, key badge on locked garages (moved from Gemini G57).
3. **C61** - BUILD comeback gift and streak catch-up popup client UI with claim button, reduced-motion safe (moved from G59).
4. **C62** - BUILD report/mute/block client menu for chat and trade names with confirm step (moved from G60).
5. **C63** - BUILD first-time guidance client visuals: beam or arrow to the next objective, tip cards, auto-hide after the first salvage-to-sale loop (moved from G61).
6. **C64** - BUILD storm weekend client visuals using existing particle and lighting tools, respects low graphics and reduced motion (moved from G58).
7. **C65** - BUILD vehicle damage and repair loop: wear on tow/haul stress, repair cost sink at the garage, flag-gated, tuned against the economy sim.
8. **C66** - BUILD convoy bonus: more players hauling together raises payout slightly, capped, server-checked.
9. **C67** - BUILD rare 'barn find' wreck events tied to garage keys, once per respawn window, with a notification and map ping.
10. **C68** - BUILD seasonal stuck-truck rescue leaderboard (weekly), data in DataService, board data helper for the client.
11. **C69** - BUILD tow-vehicle upgrade path: winch strength and speed tiers bought with salvage, Config driven.
12. **C70** - BUILD starter-experience tuning: first 10 minutes pacing hooks (first tow, first sale, first part) with guaranteed small wins and tip timing.
**OWNER DESIGN DIRECTION (2026-12-15): game must not be too easy, discovery over hand-holding, make it cool and unique. Do these FIRST, ahead of other items:**
1. **C71** - CHANGE 'Bring truck': no longer free and instant. Add a fee scaled by distance, a cooldown, and a short wait; it does not work inside risky wild zones (you walk, winch or earn a recall flare). Keep it Config driven. Owner: game was too easy.
2. **C72** - CHANGE guidance: add a Settings option Guidance = Off / Hints / Full. Default Hints: no beams or arrows, only the first-loop tip cards, which fade after the first sale. Full is the old beam for people who want it. Discovery first: the world, bulletin board and radio point the way.
3. **C73** - BUILD radio clue system: instead of markers, the radio and bulletin board give vague spoken-style clues ('rattling near the old quarry'); players find wrecks by exploring. Rare clues give big finds. Config driven, behind a flag.
4. **C74** - BUILD wreck stories: each wreck gets a short found-history (plate, owner note, cause) revealed when salvaged; collecting stories fills a logbook with a small reward. Makes finds feel unique.
5. **C75** - BUILD winch and haul risk: rope strain and snap chance on heavy pulls and mud, weather raises it, a lost rope costs a little; skill matters. Tuned so it is tense, not frustrating.
6. **C76** - BUILD reputation with the three towns or yards: doing jobs for a town unlocks its gear and wrecks; gives long-term goals beyond cash.

## Codex

**COOLDOWN - usage limit (HTTP 429), the watchdog measured it until Fri 2026-12-18 22:01 local.** Its scheduled runs skip themselves; do not spend usage on it. Plain code/text tasks are rerouted below and tagged. When QUOTA_STATUS.md shows `codex: RESTORED`, the Manager moves the parked items back to the front of this list.

Parked for Codex (not active), in order:
1. **X1 - finish spawn/streaming guardrails (remaining).** `92f3bb9` and the tolerance-boundary checks (`fc4b93a`) landed. Still open: independent launch-region counts in `tests/test_spawn_footprint.luau` vs ECONOMY_CHECK targets, plus Studio respawn/traversal (queued under Studio QA).
2. **X2 - road connectivity and frontier gating.** Unblocked: Claude H1 landed (`7c7cb14`). Then write `tests/test_road_connectivity.luau` (hub-to-unlocked-region reachability, locked-frontier behaviour, valid edge endpoints); scope `src/shared/Config/Roads.luau`, `Regions.luau`. Tick BACKLOG X2 after the route matrix is published.
3. **X6 - driving feel pass on config only**, then **X7 map budget** (see BACKLOG).

Rerouted out of this list (tagged where they now sit): X3 vehicle tuning guardrails -> Claude; X4 tow/winch coverage and X5 weather/atmosphere config coverage -> Gemini (after restore).

## Gemini
Paused for quota until 2026-12-20T22:53:32Z (agy usage at 2026-12-15 18:35 UTC: weekly remaining 9%, under the 10% rule). Gemini items below stay queued and are not rerouted in this run.

**DONE (17:25Z): `G44`–`G53` all landed on `main` (`81747a5`..`6fa21dc`); all Gemini items (`G1`–`G53`) in `docs/BACKLOG.md` are marked `[x]`. Ready for new queue (`G54`+ in `docs/tickets/gemini/LATEST.md`).**

1. **G44 (`81747a5`) — DONE:** Animated colorblind-safe Garage stat bars (`GarageInspect.luau`, `tests/test_garage_inspect.luau`).
2. **G45 (`2030204`) — DONE:** Tutorial step highlight pulse helper (`GuideHelper.luau`, `Guide.client.luau`, `tests/test_guide.luau`) honoring `Motion.isReduced`.
3. **G46 (`1ce86d8`) — DONE:** Notification toast queue (`HudPolish.luau`, `init.client.luau`, `tests/test_toast_queue.luau`) with max `3` visible, repeat dedupe, `4 s` life, and overflow tests.
4. **G47 (`fad3fcb`) — DONE:** Inventory & part icons second pass (`IconSheet.luau`, `PartsUi.client.luau`, `tests/test_icon_coverage.luau`, `docs/ICONS_STATUS.md`).
5. **G48 (`1bec5fb`) — DONE:** HUD cash/XP count-up helper (`HudCountUp.luau`, `HudBar.luau`, `tests/test_hud_countup.luau`) with `0.4 s` cap and reduced-motion skip.
6. **G49 (`9225ad2`) — DONE:** Tablet & phone layout contracts (`UiKit.luau`, `tests/test_ui_contracts.luau`) checking safe-area fit across 5 viewports and `>= 14 px` text minimum.
7. **G50 (`d2753dc`) — DONE:** Map legend & pin filter UI (`MapZones.luau`, `MapScreen.client.luau`, `tests/test_map_zones.luau`) with session persistence.
8. **G51 (`11d1b7f`) — DONE:** Pass screen reward track polish (`PassHelper.luau`, `PassUi.client.luau`, `tests/test_pass_ui.luau`) for claimed/claimable/next/locked & progress math.
9. **G52 (`954c95c`) — DONE:** Audio cue audit & event hooks (`Config/Audio.luau`, `AudioFx.client.luau`, `tests/test_audio_fallback.luau`, `docs/UI_SOUND_AUDIT.md`) for `purchase`, `levelUp`, `towHooked`.
10. **G53 (`6fa21dc`) — DONE:** Friendly empty/error wording pass (`Strings.luau`, `tests/test_strings.luau`, `tests/test_string_keys.luau`).
**NEW (G54-G63): build these next, in order, commit per task. Owner wants real features and polish, not tests.**
1. **G54** - BUILD winch rescue UI for the new Winch daily job: stuck-truck marker, rope/tension indicator, rescue progress bar and payout toast, flag-gated, phone-safe.
2. **G55** - BUILD icons and garage cards for the new Recovery Buggy and Heavy Wrecker tow vehicles (icon keys, shop entries, stat bars).
3. **G56** - BUILD 3D look for Recovery Buggy and Heavy Wrecker: simple low-poly models or recolored existing rigs with wheels, wired like other vehicles.
4. **G57** - BUILD recipes and garage keys UI: recipe list with owned parts, craft button with confirm, key badge on locked garages.
5. **G58** - BUILD storm weekend visuals: rain/dust particles, darker sky tint, wind sound cue, respects low graphics and reduced motion.
6. **G59** - BUILD comeback gift and streak catch-up popup: friendly card, claim button, reduced-motion safe.
7. **G60** - BUILD report/mute/block UI for chat and trade: small menu on player names, confirm step, clear feedback.
8. **G61** - BUILD first-time guidance visuals: arrow/beam to the next objective, tip cards, auto-hide after the first salvage-to-sale loop.
9. **G62** - POLISH garage and shop: smooth card transitions, better empty states, vehicle turntable preview in the garage.
10. **G63** - POLISH map: region unlock celebration, route line to the next objective, nicer pins for jobs and winch rescues.

## Studio QA
- **Newly switched ON (2026-12-15 15:55): recallFee, radioClues, wreckStories, ropeStrain, townRep, retention, moderation.** Play-test each in Studio and report: Bring truck fee and wait, radio clue text, wreck story on salvage, rope snaps in rain, town rep toast, comeback bonus, report/block menu opens. If one breaks, turn its flag back to false in src/server/Flags.luau, commit, and say so.
- **FIRST, every run: Studio save and rejoin test (owner approved, main place, no publishing).** Play as the test player, earn cash or buy something, stop Play, Play again, confirm cash and vehicles came back; also one fresh profile run (FreshProfile). Studio saves go to the separate _TEST store. Report PASS or the exact failure. The old 'published save/rejoin blocked' item is replaced by this; the owner already confirmed saving works on the live published game.
- **Preflight:** Use the current synced build on Rojo port `34880` per `docs/ROJO_CONNECT.md`; confirm JobsUi, ConvoyUi and Strings exist and the viewport can actually be exercised. If stale or unavailable, log the blocker in HANDOFF and leave device checks open.
- **Daily streak:** The Dec 15 04:06 UTC run saw day 3 and 7 toasts and the gold plate. With the daily flag on in TEST, use `ServerStorage.DevDaily` reset and advance to day 3; inspect teal garage paint/tint, then advance to day 7 for gold plate and check for clean Output. Do not count offline passes as viewport evidence.
- **Published save/rejoin — blocked:** First record a distinct private TEST universe ID and confirm audience is private; never use public universe `10780541589`. With a disposable test profile in the verified private environment, earn and spend progress, leave/rejoin and verify balances, unlocks and truck persist without duplicate rewards; separately record shutdown coverage. Do not publish or touch live player data.
- **Convoy receipt (`ConvoyUi.client.luau`, `T-20261214-203723`, `G2`):** Enable `convoyV2` in Studio (`DevFlag`), open Convoy receipt with 1 row and 6+ rows at `360x640`, `640x360`, and `1920x1080`. Expect `scrollList` clipped inside its bounds with an `8 px` gap above `ReceiptFooter`/`Done` (`44 px`), `ConvoyChip` stacked cleanly below `Minimap` + `ExploredLabel`, and gamepad focus on `Done` with `B` to close.
- **Phone & controller sweep (`G1`, `G2`, `G3`, `G6`, QA 51-54):** At `360x640`, `640x360` (touch & non-touch), and `1920x1080`, set `RunUiAudit` on `LocalPlayer` and open each panel (`Shop`, `Contract Board`, `Settings`, `Stats`, `Codex`, `Trade`, `Auction`, `Roll`, `MapScreen`, `Yard`, `Decor`, `Parts`, `PlotAccess`, `Route`) plus `Build`, `Winch`, `DriveHud`, `LapTimer`, `DailyChip`, `Guide`, `MenuToggle`. Expect `0` buttons `< 44 px`, zero overlap with `CarryHud` / bottom buttons / top-right minimap column, unified `UiKit.PALETTE` dark ink + gold edge look, and gamepad `SelectionGroup` containment + `B` to close.
- **Loading, HUD & Pass/Trade/FX polish (`G17`, `G18`, `G19`, `G20`, `G21`, `G22`, `G24`):**
  - `G17`: Verify `LoadingUi` preload bar + tips cleanly fade out on join, `Starter` welcome card scales cleanly on phone/desktop, and respawn fade doesn't stick.
  - `G18`: Verify cash/XP counters animate smoothly, toast queue stacks without overlap, celebrate glow honors `reducedMotion`, and `HudCompact` toggle clears bottom bar on `360x640` / `640x360`.
  - `G19` & `G24`: Open Pass track (`PassUi`, flag-gated), Trade, and Auction panels; verify icon-badged item cards, rarity borders, 2-step arm/confirm/cancel flows, empty/error cards, and gamepad D-pad focus order.
  - `G20` & `G21`: Check `MapScreen` region badges, locked frontier overlays (`OldSmokey`/`Dustbowl`/`Bogwater`), responsive 7-tile legend, `Minimap` zone accent badge, and `GarageInspect` skin swatch selector (`SkinSwatches`).
  - `G22`: Trigger dismantle (`DismantleStep`), haul/winch (`WinchState` tow beam), sale (`moneyPop`), and truck driving dust/smoke; confirm `lowGraphics` suppresses dust and reduces burst counts.
  - `G16` & `G23` & Studio uploads: Review `assets/previews/` renders (99 PNGs including `D1..D3` wrecks & 7 extra props) and upload Asset IDs per `docs/OWNER_TODO.md` & `docs/ICONS_STATUS.md`.
- **G26–G35 polish & accessibility (`GarageInspect`, `Guide`, `Shop`, `SettingsUi`, `StatsUi`, `MapScreen`, `Minimap`, `UiKit`):**
  - `G26` & `G28`: Open `Garage` (`GarageInspect` detail card: stats, tow rating, parts icons, swatches, empty/error retry) and `Shop` (rarity badges, formatted prices, locked/owned states, 2-step `Buy` -> `Confirm?`).
  - `G27`: Verify `GuideHighlightRing` world indicator, non-bobbing `reducedMotion`, and skippable first-15m tip cards on join.
  - `G29` & `G30` & `G35`: Toggle `Colorblind palette` in `SettingsUi` (`Client_ColorblindSafe`) to confirm live Okabe-Ito retint; test keyboard `Escape` + gamepad `B` closing and focus order across all 15 modal panels; inspect `SettingsUi` at `360x640` for zero clipped text.
  - `G31` & `G32` & `G33` & `G34`: Tap `MapScreen` to drop/clear waypoint pin and verify `Minimap` rim pin + distance readout (`PinDistanceBadge`); switch to `StatsUi` `Badges` tab to verify 2/3-col grid, progress bars, and locked silhouettes; review `assets/meshes/lod/` (`22` `*_LOD.obj`) and `assets/ui/skins/` (`32` swatches + `8` decals).
- **Daily jobs board (`JobsUi.client.luau`, `G4`):** Use separate play sessions with `dailyJobs` OFF and ON at startup (the server sets `DailyJobsActive` at startup). OFF: JobsButton hidden. ON: three rows with progress bars, green Claim when complete, two-step Reroll only at zero progress, UTC reset and error/retry at `360x640`, `640x360`, `1920x1080`.
- **Icons, badges & minimap (`G5`):** Inspect `assets/ui/icons/icons_sheet.png`, `assets/ui/badges/badges_sheet.png`, and `assets/ui/minimap/minimap_sheet.png` (for Parker's Studio upload; no Roblox asset IDs wired yet).
- **Codex X1 — spawn pads, salvage, and road links:** Existing built-map evidence reports region counts at 45/30/35/30/20 minima, 32 dry quarry markers, and 664 Rojo outputs; do not treat this as a runtime pass. In the synced build, join and respawn at the actual Westfield pad without clipping; drive from Westfield to Open Country, Ironworks, Pine Ridge and Lake Rust on traversable surfaces without blockers. Record any route/marker failure and location; recheck counts if geometry changed.
- **Loading / empty / error states (`G7`, `T-20261214-214119`):** Open `Auction`, `Trade`, `Roll`, `Daily`, and `Stats`; confirm immediate `"Loading..."` feedback, timeout retry card after 4 s if server state stalls, and clear empty-state guidance (`Shop`/`Contract`/`Auction`/`Trade`).
- **Accessibility & high-contrast (`G9`, `T-20261214-214122` / `T-20261214-214124`):** Toggle Roblox `PreferredTextSize` (Large/Larger) and verify panels rescale via `UiKit.textScale()`/`LabelStyle`; toggle Settings `reducedMotion` and `sfxVolume` (`0%`..`100%`) and confirm `Celebrate` confetti/tween and `AudioFx` volume obey them cleanly.
- **Mesh & icon uploads (`G8a`, `G8b`, `G10`, `G13`, `G14`):** Follow `docs/OWNER_TODO.md` to upload `assets/store/*.png` to Creator Hub, `assets/ui/icons/icons_sheet.png` ID to `src/client/IconSheet.luau` (`SHEET_ID`), `assets/meshes/` per `docs/CONTENT/CAR_MESHES.md` & `MESH_MANIFEST.md`, and optional `success`/`error`/`cash` audio IDs in `Config/Audio.UI_SOUNDS`; inspect Shop, Parts (`G10`), Garage (`G12` stats/slots/15 swatches/nickname preview), and non-blocking first-run Guide overlay (`G11`) at `360x640`, `640x360`, and `1920x1080`.

- **Title, loading and spawn screens (`G17`, `8499905`, client only):** Join at `360x640` touch, `640x360`, and `1920x1080`; expect the branded loading screen with logo, a Config/Guide tip, and a progress bar that moves during preload; a welcome card on first join only; respawn fade that does not trap input; gamepad can dismiss the welcome card. Expected: no overlap with HUD, no Output errors. Mark NOT TESTED if the viewport is 1x1 or the build is stale.
- **G26-G35 panels (client, player-facing):** Open Garage detail (G26), first-run onboarding ring and tip cards (G27), Shop rarity cards and 2-step confirm (G28), controller focus across modals (G29), colorblind palette toggle (G30), map waypoint pin and distance (G31), Badge grid and earned toast (G32), Settings rows at 360x640 (G35). Expect no clipped text, no overlap with HUD, gamepad `B` to close. Mark NOT TESTED if the viewport reads 1x1.
- **G36-G43 client polish & reduced-motion confirmation (client only; offline tests green `103/103`):** Re-confirm in a live viewport (when `>= 1x1`) that Convoy receipt layout (`G38`) keeps `>= 8 px` clearance above `ReceiptFooter`/`Done` with scrolling for 6+ rows at `360x640`, `640x360`, and `1920x1080`, `JobsUi` (`G41`) stays hidden when `DailyJobsActive` is missing/OFF and enables green Claim / 2-step Reroll when ON, and toggling `reducedMotion` suppresses `Celebrate` confetti bursts and snaps `Motion.tween` transitions (`G39`).
- **G44-G53 client polish, HUD, map filters, and audio confirmation (client only; offline checks green `111/111`):** In a live viewport (`>= 1x1`), inspect `GarageInspect` animated colorblind stat bars (`G44`), `Guide` pulsing highlight outline & `reducedMotion` (`G45`), toast queue 3-slot stacking / dedupe / `4 s` life (`G46`), `HudBar` `0.4 s` count-up & reducedMotion skip (`G48`), phone/tablet safe-area & `14 px` text readability (`G49`), `MapScreen` pin filters + session persistence (`G50`), `PassUi` track states & progress bar (`G51`), new audio cues (`G52` once IDs are added), and friendly empty/error states (`G53`).

## Studio QA (claude C59)
- Flag winch on, join, go to a winch site (Config/Winch SITES): every "Stranded_*" truck shows an amber outline and a "STUCK TRUCK / N studs away" tag, readable on a phone-size window. Hook, reel to the post: the tag disappears when the truck is recovered and the "+$" toast shows. With reduced motion on, the outline does not pulse.
- (claude C60) Flags recipes, barnKeys, physical parts on: open the parts panel; top row shows "Garage keys: n" (gold when n>0), updates after a road wreck strip finds a key and after opening the barn; recipe rows show Build; readable on phone size.
- (claude C63) Fresh profile: a gold beam runs from the character to the current objective until the first pickup is done (and at tier 0); disappears within 14 studs; no scrolling with reduced motion; gone for returning players.
- (claude C64) Force Workspace attribute Weather to Rain then Storm: rain falls around the camera and fades in/out, storm darkens the screen and blinks lightning every 15-40 s; Clear removes it. Low graphics: lighter rain. Reduced motion: lighter rain, no lightning. Check the flash is visible but not harsh, and that it looks fine on phone.
- (claude C61) With flag retention on and a save last claimed 3+ days ago: claiming the daily shows "Welcome back" popup with the bonus amount and a Thanks button; readable on phone, B/Thanks closes it, no popup for normal claims.
- (claude C62) With flag moderation on and 2 players: a Report button appears bottom right; the list shows other players with Report and Block; Report asks for a reason then sends; Block flips to Unblock; blocked player cannot be traded with. Check phone size and B/Close.
- (claude C70) New player, tips on: after the first sale a toast "First sale!" shows once (after the 60 s quiet time); first winch rescue shows "Nice rescue!" once. Neither repeats after rejoin.
- (claude C71) Set Flags.recallFee true in a test place: Bring truck far away shows a wait, then charges coins; moving during the wait cancels with no charge; open country and mud refuse; second call within 120 s says wait.
- (claude C72) New profile: no guide beam shows. Settings panel has "Guidance beam" toggle (off); turning it on shows the beam to the objective for a new driver. recallFee is already on in Flags.
- (claude C75) Set Flags.ropeStrain true in a test place: winching in a storm fills the tension meter about 30% faster than in clear weather; resting still drains it.
- (claude C73) Set Flags.radioClues true in a test place: tune the old radio between 02:30 and 03:30 in-game; it says a direction and landmark ("south-west of the Grain Silo, a short walk") with no numbers; the wreck is within sight of that spot.
- (claude C74) Set Flags.wreckStories true in a test place: stripping a car wreck shows a "Found: Plate ..." toast with a new story each time; crates show none; 5th story pays $150 once.
- (claude C76) Set Flags.townRep true in a test place: sell $50+ of scrap inside Westfield 5 times; a "Westfield reputation level 1: +$100" toast shows once.
- (claude C78) Set Flags.moveGuard true in a test place: walk and drive normally, console shows no [MoveGuard] line; use Bring truck or region travel and expect at most one teleport line (grace not wired yet).
- (claude C80) In a test place set Flags.tradingKill true (DevFlag): sending a trade request or opening the auction shows a "switched off for now" toast and nothing opens; set it false and both work again.
- (claude C81) Set Flags.telemetry true in a test place: Output shows "[Telemetry] sessionStart ..." on join and "[Telemetry] firstSale ..." on the first sale only; no names or ids in the lines.
- (claude C84) Make your first sale in a fresh test profile: the banner reads "First sale! ... Next: Tier 1 at $1,500" and fits on a phone screen.
- (claude C85) Stopwatch a fresh profile from Play to the first grab or strip action on desktop and phone; pass is under 20 s. Report the numbers in HANDOFF.
