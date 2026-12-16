# Manager-ready tickets — 2026-12-14

Claude and Codex pick up these assignments in their scheduled Hermes chats; Gemini uses the Antigravity OPEN queue. Do not launch a headless worker from this manager run. No Studio, Roblox publishing, spending or credential entry. Mark STARTED/DONE here and in `docs/BOARD.md`.

## Claude
**QUEUE REFILL 4 (claude self-written, from RELEASE_PLAN gates 2, 4, 12): do C135-C142 in order, commit per task.**
25. **C135** - SAFETY: junk-payload tests for Horn, Lights, Sprint, TruckHelp (drop with no error, no state change; fresh player per case so the rate limit cannot hide a write).
26. **C136** - SAFETY: junk-payload tests for RequestYard, RequestCodex, SetPaint, PlotAccess, PlaceMachine, DeliverContract.
27. **C137** - ECONOMY: rerun tools/season1_sim.py with every Season 1 flag on plus the Dustbowl, record combined cash in vs out in docs/ECONOMY_SIM.md (gate 4).
28. **C138** - SAFETY: one test that every remote in docs/REMOTES.md has a rate-limit key and a junk-payload test; fails when a new remote is added without both.
29. **C139** - DOCS: refresh docs/LAUNCH.md first-week plan against the current flag list in src/server/Flags.luau (gate 12).
30. **C140** - TEST: config sanity for SeasonPass rewards: coin and bolt totals per track match docs numbers, no level pays zero on both tracks.
31. **C141** - TEST: YardCrew tick table: wage unpaid means crew wait, no debt, no scrap, for every tier.
32. **C142** - DOCS: list Studio-only checks still owed for Season 1 (one line each, exact steps) under ## Studio QA in MANAGER_READY.md.
**QUEUE REFILL 3 (claude self-written 03:25, from RELEASE_PLAN gates): do C126-C133 in order, commit per task.**
17. DONE **C126** - GATE 2 DONE: lowered RequestYard, RequestCodex, SetPaint to 2/s burst 4 with a test.
18. DONE **C127** - WIRE: use RadioClues.dustbowlLine in the radio when flag dustbowl is on and the week's spot is in the Dustbowl.
19. DONE **C128** - BALANCE: re-tune YardCrew wages so wage share is under 25 percent of tier income in docs/ECONOMY_SIM.md; update test and sim.
20. DONE **C129** - SAFETY: remote fuzz test for PassAction, CrewAction, JobAction (NaN, tables, long strings, wrong types) must drop with no error and no state change.
DONE (offline part; live rows need Studio) 21. **C130** - DEVQA: DevQA checks for SeasonPass claim, Skill rank-up, Crew hire and Quest step round trips through DataService.
22. DONE **C131** - UI: HUD pass-XP toast (small, throttled, reduced motion respected) when pass XP is gained.
23. DONE **C132** - POLISH: text-key audit for all Season 1 screens, no hard-coded English outside Config.
24. DONE **C133** - RELEASE: rerun tools/season1_sim.py after C128 and refresh docs/RELEASE_PLAN.md gate 4.
**QUEUE REFILL 2 (management 18:45): Season 1 server services are built; now UI, wiring, balance, safety and release. Do C110-C125 in order, commit per task, keep going. Gemini is parked, so UI is yours. When done, read RELEASE_PLAN.md and write 8 more.**
1. DONE **C110** - UI: Skill Ranks screen (client): four skills, rank bars, next reward, uses UiKit and Motion, phone-size contracts, local text keys, opened from the garage menu. Flag-gated.
2. DONE **C111** - UI: Yard Crew and storage screen: hire, wages, stored items, offline catch-up summary on join, phone-safe, colorblind-safe.
3. DONE **C112** - UI: Season pass 1 screen: levels, free and cosmetic tracks, claim buttons, progress bar, countdown, reduced motion respected.
4. DONE **C113** - UI: Story quest tracker and journal: current step, rewards, quest log tab, unobtrusive HUD line (optional, off by default hints).
5. DONE **C114** - UI: Legacy stars and Legend Contract panel: stars on profile, Ironworks Teardown briefing and result screen.
6. PARTIAL **C115** - WIRE: connect Season 1 services to real gameplay events (job done, tow, salvage, codex find) so XP, pass, crew and quests actually progress; one place (event bus), no duplicate grants, tests for every hook.
7. DONE **C116** - WIRE: Dustbowl region in the map: travel gating by tier, region spawn tables, wrecks and weather from Config, map legend entry.
8. DONE **C117** - BALANCE: run the economy sim with every Season 1 source and sink switched on; fix any runaway; write results to docs/ECONOMY_SIM.md with the numbers a human can read.
9. DONE **C118** - SAFETY: switch on the log-only anti-exploit flags (moveGuard, walletJump) in the Studio build only; add a DevQA check that a normal 10 minute session produces zero false alerts.
10. DONE **C119** - SAFETY: save-data audit: every new Season 1 field has a default, migration, size budget check and a DevQA round trip; make sure data.version bumps are consistent.
11. DONE **C120** - POLISH: first 10 minutes pass: read the onboarding steps against docs/DESIGN/RESEARCH_2026-12.md and fix gaps (clear first goal, joyful first payout, preview of what is next).
12. DONE **C121** - POLISH: sound and feedback hooks for new features (rank up, crew paid, pass level, quest step): use existing sound keys, short, reduced-motion friendly, never spam.
13. DONE **C122** - DISCOVERY: add 6 more radio clues and 6 more wreck stories tied to the Dustbowl, no map markers, hand-written, short, in Config with text keys.
PARTIAL 14. **C123** - PERF: audit all new services for per-frame work and big tables; cap loops; add a budget test per service so it fails if a sweep exceeds its limit.
15. DONE **C124** - RELEASE: write the patch notes for everything built since the last published version into docs/LAUNCH_KIT/PATCH_NOTES_NEXT.md, plain language, player-facing; list every flag and its default for the owner.
16. DONE **C125** - RELEASE: flag review: list every flag, whether it should ship ON, why, and what test proves it; switch ON the ones with passing tests and a DevQA check; leave risky ones OFF with a reason in DECISIONS.md.
**QUEUE REFILL (management 17:52): the old list was empty. DECISIONS: the schema 16 to 17 bump for wear is APPROVED. Do C98-C109 in order, commit per task, keep going until empty; if empty again, read docs/RELEASE_PLAN.md and docs/GAME_BIBLE.md and write 8 new BUILD items yourself, then continue. Never stop with only 'queue empty'.**
1. **C98** - BUILD Season 1 S4 Skill Ranks (docs/SEASON1_SPECS.md S4): four skills with ranks, server-side XP and rank-up, Config driven, flag-gated, wired to jobs and salvage; save fields with migration.
2. **C99** - BUILD Season 1 S5 Yard Crew and yard storage (S5): hire crew, passive scrap income with a cap and offline catch-up, storage slots, Config driven, flag-gated, save fields with migration.
3. **C100** - BUILD Season 1 S6 Legacy stars (S6) and S7 Legend Contract: the Ironworks Teardown (S7), server logic, rewards and Config, flag-gated.
4. **C101** - BUILD Season 1 S1 The Dustbowl opens (S1): region gating, wrecks, events and weather rules in Config and the services that read them, behind the existing region flags.
5. **C102** - BUILD Season 1 S2 season pass 1 Desert Heat (S2): levels, free and cosmetic tracks, XP sources from jobs and tows, server grant, flag-gated, no pay to win.
6. **C103** - BUILD Season 1 S3 three new vehicles (S3): Config stats, shop entries, unlock levels, payout fit to the economy sim, icon keys, string keys.
7. **C104** - BUILD story quests (Q section of SEASON1_SPECS.md): quest runner service with steps, rewards, save progress, and the first two quests.
8. **C105** - BUILD Car Show and Scrap Rush polish: scoring, rewards, anti-cheese rules, and a short in-world announcement hook using existing UI.
9. **C106** - BUILD server health: periodic server-side sanity sweeps (negative cash, impossible vehicle counts, stuck busy flags) that log and self-repair, with a Studio DevQA check.
10. **C107** - BUILD a player-facing codex and achievements sweep: every new feature (stories, reputation, rescues) feeds the Codex and badges with local fallback until badge IDs exist.
11. **C108** - BUILD C65 part 2 (APPROVED by management: schema 16 to 17 bump is fine): persist vehicle wear with a migration, DevQA round trip, keep flag-gated; repair loop finish at the garage.
12. **C109** - RELEASE: update docs/RELEASE_PLAN.md status column from the real state of the repo and flags, list what is still missing for each gate, and queue the missing pieces as new C items.
**TOP PRIORITY (management 16:55): C97 QA self-test harness before anything else; QA keeps reporting NOT TESTED.**
1. **C97** - QA HARNESS (do first): build a Studio-only in-Play self test, guarded by RunService:IsStudio(), exposed as a ServerStorage BindableFunction named DevQA. One call runs headless server-side checks and returns a plain PASS/FAIL table, covering: DataService save then reload round trip through the _TEST store for a test player (cash and vehicles survive, fresh profile works, migrate old shape), recall fee and cooldown (TruckHelp), radio clue text, wreck story reveal, rope strain multiplier in rain, town rep gain, retention comeback bonus, moderation block hides trade, trading kill switch, Good Samaritan, MoveGuard grace. Print the table to the Output and return it. Add it to docs/STUDIO_QA_PROMPT.md as the first thing QA runs in Play. This replaces most 'NOT TESTED' lines.
**Owner priority (2026-12-15): build real features, tests only to protect them. Check docs/BOARD.md before starting an item; if it is already built, drop it and say so.** Commit per task. Checks each time: `python tools/run_tests.py --require-types`, `stylua --check src`, `selene src`.

Done and off the list: C77-C89 (C84 first-sale moment, C86 28-day arc, C88 monetization doc, C89 research reread), C78-C83 release items, C54, C57, C61, C62 (flags stay OFF), CI fix for selene fromOffset (CI green on 8020c32).

0. **CI FIX FIRST (manager 2026-12-16 08:30Z, updated):** commit 14fc8a2 landed a partial fix; `python tools/run_tests.py --require-types` now reports only two type errors, both in `src/client/SeasonPassUi.client.luau`: `Unknown global 'P'` (line ~21, close button styled before `P` is required) and `Unknown global 'closeBtn'` (line ~29 `return closeBtn` sits before the `local closeBtn` declared at line ~34, so the file has a duplicated/misordered close block). Fix by deleting the duplicate block, requiring `P` (PassHelper palette) once at the top, and keeping one close button. Test suite otherwise passes. Latest CI on main (8d25ffe, run 49742420140) is still red.  local `python tools/run_tests.py` now fails on two uncommitted C112 items: (a) `src/client/SeasonPassUi.client.luau:13` uses `playerGui`, which is an unknown global (type check error); (b) `test_ui_contracts.luau:104284` "SeasonPassUi.client.luau has a close / dismiss path" fails because the screen has no close path. Also the uncommitted `tests/test_ui_contracts.luau` edit removes `PassUi.client.luau` from MODAL_PANELS, adds `SeasonPassUi` with mis-indented braces (stylua), and does not yet fix the 19/20 count. Fix: declare `playerGui`, add a close/dismiss control, decide whether PassUi (the existing pass screen) stays in MODAL_PANELS, then re-run the full suite and stylua. Original report: run b2686cf (49702200592) failed in offline-tests: `tests/test_ui_contracts.luau:127` checks `checkedModals == 20` but finds 19. Original note: recent panels (C110 Skill Ranks, C111 Yard Crew, C112 Season pass) were added without a MODAL_PANELS entry or the count is stale. Find which modal ScreenGui is unregistered, register it (or fix the count if it is wrong), and keep every contract check. Definition of done: `python tools/run_tests.py --require-types` passes locally and CI on main is green. Check: the 20-panel check and the focus/back-key checks for each panel still run. Builds on the 8051cc7 HealthService fix (already on main).
1. **C65 part 2 - APPROVED (owner decision recorded in docs/DECISIONS.md 2026-12-15 management: schema 16 to 17 bump approved; migrate and DevQA round trip required; owner may veto).** Proceed with the bump: additive optional `vehicle.wear` default 0, filled by migrate() from C46; flag `vehicleWear` default OFF. Check: migration test plus DevQA round trip. Studio QA only on the private test place, never live.
2. **C90 - road connectivity (rerouted from Codex X2 and X11; Codex is in cooldown to Fri Dec 18):** the test harness Vector3 is numeric now (tests/harness.luau line 32). Write tests/test_road_connectivity.luau: hub-to-unlocked-region reachability over Config/Roads segment endpoints for Westfield, Ironworks, Pine Ridge, Crusher Quarry, Lake Rust; locked frontier has a barrier. Read-only on Config. If a dead link shows up, fix the Config data and say so. Check: run_tests exit 0.
3. **C91 - Good Samaritan reward and title (GAME_BIBLE.md around line 795):** each solo winch rescue (C47) pays a world reward (never from players); title after 10 rescues. Server-side only, Config keys, flag `goodSamaritan` default OFF. Check: offline test for the 10-rescue threshold and the one-time title.
4. **C92 - time trials (Update 2.5, GAME_BIBLE.md around line 692):** a timed haul course per region; best time in DataService; the server validates the timer; pure timing helper plus tests; flag `timeTrials` default OFF.
5. **C93 - Legend quest (Update 2.5, GAME_BIBLE.md around line 748):** three chained objectives after tier 3, rewarded with a title and a cosmetic; flag `legendQuest` default OFF. Check: chain-order test.
6. **C94 - free cosmetic track (from docs/DESIGN/MONETIZATION.md, C88):** garage paint and decal unlocks earned only through play; no paid path, no randomness; Config table; flag `cosmeticTrack` default OFF. Check: unlock-rule test.
7. **C95 - happenings calendar (Update 2.5):** config-driven weekly event rotation; the storm weekend (C51) is one entry; the server picks the active event from the date; flag `happenings` default OFF. Check: pure date-to-event test.
8. **C96 - Car Show (Update 2.5):** weekly showcase that lists the top 5 garages by cosmetic score; read-only display; flag `carShow` default OFF. Check: ranking test with ties.

Manager decisions (owner may veto; logged in docs/DECISIONS.md): C94 cosmetics are play-earned only, C91 reward is world-paid. The C65 schema bump is NOT decided; it waits for the owner.


## Codex

**COOLDOWN - usage limit (HTTP 429), the watchdog measured it until Fri 2026-12-18 22:01 local.** Its scheduled runs skip themselves; do not spend usage on it. Plain code/text tasks are rerouted below and tagged. When QUOTA_STATUS.md shows `codex: RESTORED`, the Manager moves the parked items back to the front of this list.

Parked for Codex (not active), in order. X2 and X11 were rerouted to Claude as C90 (the harness Vector3 blocker is gone).
1. **X1 - finish spawn/streaming guardrails (remaining).** `92f3bb9` and the tolerance-boundary checks (`fc4b93a`) landed. Still open: independent launch-region counts in `tests/test_spawn_footprint.luau` vs ECONOMY_CHECK targets, plus Studio respawn/traversal (queued under Studio QA).
2. **X2 - road connectivity and frontier gating.** Unblocked: Claude H1 landed (`7c7cb14`). Then write `tests/test_road_connectivity.luau` (hub-to-unlocked-region reachability, locked-frontier behaviour, valid edge endpoints); scope `src/shared/Config/Roads.luau`, `Regions.luau`. Tick BACKLOG X2 after the route matrix is published.
3. **X6 - driving feel pass on config only**, then **X7 map budget** (see BACKLOG).

Rerouted out of this list (tagged where they now sit): X3 vehicle tuning guardrails -> Claude; X4 tow/winch coverage and X5 weather/atmosphere config coverage -> Gemini (after restore).

## Gemini
Paused for quota until 2026-12-20T22:53:32Z (agy usage at 2026-12-15 22:35 UTC: weekly remaining 6%, under the 10% rule). Gemini items below stay queued and are not rerouted in this run.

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
- (claude C91) Set Flags.goodSamaritan true in a test place: a winch rescue pays +40 extra; the 10th shows "Title earned: Good Samaritan".
- (claude C93) Set Flags.legendQuest true in a test place with a tier 3 save: finishing 5 rescues shows "Legend goal done" and pays $500.
- (claude C94) Set Flags.cosmeticTrack true in a test place: at $25,000 earned the toast "New paint unlocked" shows and Track Slate appears in the garage paint list.
- (claude C98) Set Flags.skillRanks true on a tier 2 save: within 5 s a "Skill rank: ..." toast appears per earned rank; sell some scrap and check player attribute SkillRank_hauling.
- (claude C108) Private test place only: join, then in Studio set Flags.vehicleWear true and call VehicleWearService.add for a truck, leave and rejoin; the wear value must come back. Never on the live place.
- (claude C110) With flag skillRanks on, press K: Skills panel lists 4 skills with rank bar, numbers and perk text; fits a phone viewport; X and B close it; with flag off it says not open yet.
- (claude C111) With flag yardCrew on at tier 3+, press Y: panel shows crew, wages and scrap bar; Hire pays the fee once per press and the count updates; phone-size fit; X and B close.

- (claude C112) With flag seasonPass on, press P: panel shows pass XP/level, claimed levels bar with progress bar and countdown to weekly reset; premium levels show "needs pass". PassUi uses Motion.tween for reduced motion safety.


