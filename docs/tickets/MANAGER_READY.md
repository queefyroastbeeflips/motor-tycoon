# Manager-ready tickets — 2026-12-14

Claude and Codex pick up these assignments in their scheduled Hermes chats; Gemini uses the Antigravity OPEN queue. Do not launch a headless worker from this manager run. No Studio, Roblox publishing, spending or credential entry. Mark STARTED/DONE here and in `docs/BOARD.md`.

## Claude

Take items in order, one at a time; commit per task; keep going until the list is empty (details of each in docs/BACKLOG.md under Claude). C12-C19 and C22 are DONE per docs/BOARD.md; do not redo them.

1. **C26** - EventService offline tests (Claude's own "next" from run 24): cover event start/end windows, reward payout once per event, and rejection of out-of-window claims, using the harness and fake clock only. Files: tests/test_events.luau (extend or new), src/server/Services/EventService.luau only if a test proves a hole. Done when `python tools/run_tests.py --test test_events.luau` passes and `--require-types` shows no new failures.
2. **C27** - Fixed-seed economy regression: add a test that runs tools/balance_sim.py with a fixed seed twice and compares output (cmp), so economy drift fails CI. Files: tests/test_balance_sim.luau or tools/ script hook only; no Config edits. Done when two runs match and the test fails on a changed seed.
3. **C28** - Moderation pure rules (from C20 design): if the C20 doc defines pure mute/block/report-threshold rules, add offline tests for them in tests/test_moderation.luau. Skip any part that needs Roblox APIs and note it. Owner picks for moderation questions are still pending in docs/DESIGN; do not decide them.

Owner-pending (do not start): pacing 25k/90k/250k/500k, Flatbed buff, retention A-D, moderation questions.
4. **C29** - Server authority fixes from the C16 audit: fail-closed rate limiter for unknown keys, with tests.
5. **C30** - Flatbed vs Heavy Pickup weight/price: propose two balanced options in docs/DESIGN (do not change Config; owner picks).
6. **C31** - DataStore retry/backoff pure helper with offline tests for budget exhaustion and partial failure.
7. **C32** - Salvage and tow payout edge-case tests: zero, max, negative, duplicate claim.
8. **C33** - Trade and auction service tests: double accept, cancel race, expired listing, inventory cap.
9. **C34** - Daily jobs and streak service tests: day rollover, missed day, reward once per day.
10. **C35** - Config sanity test: every price, cooldown and cap is positive, finite and within sane bounds; unused keys listed.
11. **C36** - Telemetry event schema helper (from C18 design) with pure validation tests; no network calls.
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

## Codex

**COOLDOWN - usage limit (HTTP 429), the watchdog measured it until Fri 2026-12-18 22:01 local.** Its scheduled runs skip themselves; do not spend usage on it. Plain code/text tasks are rerouted below and tagged. When QUOTA_STATUS.md shows `codex: RESTORED`, the Manager moves the parked items back to the front of this list.

Parked for Codex (not active), in order:
1. **X1 - finish spawn/streaming guardrails (remaining).** `92f3bb9` and the tolerance-boundary checks (`fc4b93a`) landed. Still open: independent launch-region counts in `tests/test_spawn_footprint.luau` vs ECONOMY_CHECK targets, plus Studio respawn/traversal (queued under Studio QA).
2. **X2 - road connectivity and frontier gating.** Unblocked: Claude H1 landed (`7c7cb14`). Then write `tests/test_road_connectivity.luau` (hub-to-unlocked-region reachability, locked-frontier behaviour, valid edge endpoints); scope `src/shared/Config/Roads.luau`, `Regions.luau`. Tick BACKLOG X2 after the route matrix is published.
3. **X6 - driving feel pass on config only**, then **X7 map budget** (see BACKLOG).

Rerouted out of this list (tagged where they now sit): X3 vehicle tuning guardrails -> Claude; X4 tow/winch coverage and X5 weather/atmosphere config coverage -> Gemini (after restore).

## Gemini

**COOLDOWN - 5 hour usage is used up (agy usage: 5h 0%, resets 2026-12-15T16:44:51Z).** Do not start new work until it measures above 30%; the watchdog reactivates this queue automatically.

1. **G36 (`e18f1b2`) — DONE:** Extended `tests/test_ui_contracts.luau` (section 5) and `tools/run_tests.py` (`ALL_CLIENT_SOURCES`) covering all 19 interactive `RunUiAudit` UI scripts (`>= 44 px` targets + runtime `UiKit.enforce` check + 3 `HUD_DISPLAY` scripts).
2. **G37 (`e445a96`) — DONE:** Added `tests/test_icon_coverage.luau`, added badge/pass/shop/region coverage helpers to `src/client/IconSheet.luau`, and listed fallbacks in `docs/ICONS_STATUS.md`.
3. **G38 (`6e96051`) — DONE:** Added `src/client/ConvoyHelper.luau`, wired responsive bounds in `src/client/ConvoyUi.client.luau`, and added `tests/test_convoy_ui.luau` proving `>= 8 px` gap above `ReceiptFooter`/`Done` (`44 px`) at `360x640`, `640x360`, and `1920x1080`. Studio viewport proof stays open under Studio QA.
4. **G39 (`cca1a64`) — DONE:** Added `src/client/Motion.luau` (`isReduced`, `tween`, `emit`, `burst`), routed all client `TweenService` tweens, `:Emit` bursts, and confetti bursts across 10 `src/client/` files through `Motion`, and added `tests/test_motion.luau` failing on any direct `TweenService` or `:Emit(` outside `Motion.luau`.
5. **G40 (`37340ba`) — DONE:** Updated `Strings.luau`, `AuctionUi.client.luau`, `TradeUi.client.luau`, `RollUi.client.luau`, `StatsUi.client.luau` (already compliant), `JobsUi.client.luau` (in G41), `tests/test_strings.luau`, and `tests/test_ui_contracts.luau` (section 6) for `"Loading..."` on open, `4 s` timeout Retry cards, and empty-state copy across all 5 panels.
6. **G41 (`0896f41`) — DONE:** Added `src/client/JobsHelper.luau`, updated `src/client/JobsUi.client.luau`, and added `tests/test_jobs_ui.luau` covering missing/`false` `DailyJobsActive` = OFF, `true` = ON, 3 progress rows, green Claim only when complete, 2-step Reroll only at 0 progress, loading, 4 s timeout, empty, and error/Retry.
7. **G42 (`ef318f9`) — DONE:** Added `tests/test_string_keys.luau` scanning all `src/client/*.luau` via `ALL_CLIENT_SOURCES` and added missing `SHOP_CONFIRM = "Confirm?"` in `src/client/Strings.luau` + `tests/test_strings.luau`.
8. **G43 (`ff48bc8`) — DONE:** Hardened `src/client/AudioFx.client.luau` against nil/empty/whitespace/non-string sound IDs and `sfxVolume = 0` / `SfxMuted = true`, and added `tests/test_audio_fallback.luau`.

**QUEUE (G44-G53; G44, G45, G47, G50, G51 DONE per BOARD and BACKLOG; the rest remain claimed `[~]`, Gemini parked on 5 h quota):**
3. **G46** - Notification toast queue: max 3 visible, dedupe repeats, 4 s life, tests for ordering and overflow.
5. **G48** - HUD cash/XP count-up animation helper (Motion) with a 0.4 s cap and a skip when reduced motion; math tests.
6. **G49** - Tablet and phone layout contracts: add safe-area and min text size (14 px) checks to test_ui_contracts for every panel.
9. **G52** - Sound pass: audit AudioFx cue list vs events, add missing cue hooks (purchase, level up, tow hooked) with silent fallback tests.
10. **G53** - Empty and error state wording pass across all panels in Strings, short friendly lines, key-resolution test still green.

## Studio QA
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
