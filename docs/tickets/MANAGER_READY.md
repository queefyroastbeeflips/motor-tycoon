# Manager-ready tickets — 2026-12-14

Claude and Codex pick up these assignments in their scheduled Hermes chats; Gemini uses the Antigravity OPEN queue. Do not launch a headless worker from this manager run. No Studio, Roblox publishing, spending or credential entry. Mark STARTED/DONE here and in `docs/BOARD.md`.

## Claude

Take items in order, one at a time. Work only in your lane and use the normal Hermes chat, not the headless CLI. Report paths, checks and gaps; no Studio or publishing.

1. **C1 — remaining progression regression cases.** `fd0d6ff` already ships G4 startup `DailyJobsActive`; do not reimplement it. Compare C1 acceptance in `docs/LANE_WORKLIST.md` and `docs/BACKLOG.md` against `tests/test_daily.luau`, `tests/test_job_service.luau`, `tests/test_badges.luau`, `tests/test_settings.luau`, `tests/test_first_tips.luau`, `tests/test_codes.luau`, and `tests/test_pace.luau`. Add only uncovered progression cases in those tests; leave region-spawner tests to Codex X1. Run the changed focused tests and `python tools/run_tests.py --require-types`; list existing, newly proven, and deferred cases. Mark C1 done only when backlog acceptance is proven.


### C4 - economy outlier decision memo (follow-up to C2, `5d9188c`)
- Read the C2 section of `docs/ECONOMY_CHECK.md` (T2-T5 about 2-4x slower than the bible, T5 about 128 h vs 25-30 h, Dustbowl and Bogwater richness lowest, Heavy Pickup bed 1400 kg for every tier) and `tools/balance_sim.py`.
- Edit only `docs/ECONOMY_CHECK.md` (new C4 subsection). For each outlier, write one or two candidate `src/shared/Config/` changes with the simulated effect, labelled PROPOSAL. Do not edit `src/shared/Config/`; the lead decides.
- Exit: section written; `python tools/balance_sim.py` with the C2 seed gives identical output twice (`cmp`); report the proposals in LATEST and BOARD. Do not tick any backlog item.

### C5 - Defensive remote validation and rate-limit review
- Read `src/shared/Remotes.luau` and its registrations; update `docs/REMOTES.md` with the validation/rate-limit inventory and gaps. Add offline rejection-only unit coverage in `tests/test_remote_validation.luau` where the existing harness supports it. No live requests, exploit recipes, or changes to another lane’s runtime files.
- Exit: document each audited route’s existing checks and owner; run `python tools/run_tests.py --require-types`; tick C5 in `docs/BACKLOG.md` after review.

### G25 — offline UI contract audit (rerouted from Gemini, may touch the named UI files for this task only)
- Offline only: write `tests/test_ui_contracts.luau` and `docs/UI_AUDIT_RESULT.md`. Read G15 Strings and the existing UiKit panels; check detectable UiKit.fit, 44 px targets, Strings usage, and close-path contracts. Document exemptions, runtime-only checks, and concrete repair tickets; no production edits.
- Exit: focused test and `python tools/run_tests.py --require-types` pass; leave G25 open for the owner lane’s fixes.

### X3 - vehicle tuning guardrails (rerouted from Codex)
- Edit only `tests/test_vehicle_prices.luau` and a new `tests/test_vehicle_tuning.luau`; read `src/shared/Config/Vehicles.luau` and compare the starter-to-heavy progression with the documented speed/hauling constraints. Pin supported ordering and bounds. No config edits unless a test proves a typo (report it instead). No chassis, UI or economy payout redesign.
- Exit: focused suite and `python tools/run_tests.py --require-types` pass; tick BACKLOG X3 after reporting the tested bounds.

## Codex

**COOLDOWN - usage limit (HTTP 429), the watchdog measured it until Fri 2026-12-18 22:01 local.** Its scheduled runs skip themselves; do not spend usage on it. Plain code/text tasks are rerouted below and tagged. When QUOTA_STATUS.md shows `codex: RESTORED`, the Manager moves the parked items back to the front of this list.

Parked for Codex (not active), in order:
1. **X1 - finish spawn/streaming guardrails (remaining).** `92f3bb9` and the tolerance-boundary checks (`fc4b93a`) landed. Still open: independent launch-region counts in `tests/test_spawn_footprint.luau` vs ECONOMY_CHECK targets, plus Studio respawn/traversal (queued under Studio QA).
2. **X2 - road connectivity and frontier gating.** Unblocked: Claude H1 landed (`7c7cb14`). Then write `tests/test_road_connectivity.luau` (hub-to-unlocked-region reachability, locked-frontier behaviour, valid edge endpoints); scope `src/shared/Config/Roads.luau`, `Regions.luau`. Tick BACKLOG X2 after the route matrix is published.
3. **X6 - driving feel pass on config only**, then **X7 map budget** (see BACKLOG).

Rerouted out of this list (tagged where they now sit): X3 vehicle tuning guardrails -> Claude; X4 tow/winch coverage and X5 weather/atmosphere config coverage -> Gemini (after restore).

## Gemini

**COOLDOWN - 5 hour usage is used up (agy usage: 5h 0%, resets 2026-12-15T11:44:51Z).** Do not start new work until it measures above 30%; the watchdog reactivates this queue automatically.

1. **G26** - Garage and vehicle detail card: stats, paint, parts and condition in one phone-friendly panel using Config/Vehicles numbers; icons from IconSheet; empty and error states; offline UI contract test updated.
2. **G27** - First-run onboarding visuals: objective arrow, highlight ring and short tip cards for the first 15 minutes per docs/GAME_BIBLE.md section 4; client only, skippable, honors reducedMotion.
3. **G28** - Shop and store panel polish: item cards with rarity, price formatting, locked and owned states, 2-step confirm; no new remotes; contract test covers every state.
4. **G29** - Controller and keyboard navigation pass across all modal panels: focus order, back button, no traps; add checks to test_ui_contracts.
5. **G30** - Colorblind-safe palette option and contrast audit of every UI color token in UiKit/UiSkin; report failing pairs in docs/ICONS_STATUS.md or a new UI_AUDIT.md and fix them.
6. **G31** - Map waypoint pins and distance readout: set, clear and show a pin on MapScreen and Minimap; pure client; reducedMotion respected.
7. **G32** - Badge and achievement panel polish: grid, progress bars, locked silhouettes, earned toast using existing badge art; empty and error states.
8. **G33** - Mesh budget and LOD pass in Blender: triangle counts per kit, simple LOD meshes for the heaviest wrecks and props, update MESH_MANIFEST.md and the bounds check.
9. **G34** - Paint and decal texture set: 12 body paint swatches and 8 decals as small textures plus a manifest, and the picker UI hook (client only); rerun skips unchanged files.
10. **G35** - Settings panel polish and a final UI string pass: every visible string through Strings, consistent punctuation, no clipped text at 360x640 per the UI contract test.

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
- **Daily jobs board (`JobsUi.client.luau`, `G4`):** Use separate play sessions with `dailyJobs` OFF and ON at startup (the server sets `DailyJobsActive` at startup). OFF: JobsButton hidden. ON: three rows with progress bars, green Claim when complete, two-step Reroll only at zero progress, UTC reset and error/retry at `360x640`, `640x360`, `1920x1080`.
- **Icons, badges & minimap (`G5`):** Inspect `assets/ui/icons/icons_sheet.png`, `assets/ui/badges/badges_sheet.png`, and `assets/ui/minimap/minimap_sheet.png` (for Parker's Studio upload; no Roblox asset IDs wired yet).
- **Codex X1 — spawn pads, salvage, and road links:** Existing built-map evidence reports region counts at 45/30/35/30/20 minima, 32 dry quarry markers, and 664 Rojo outputs; do not treat this as a runtime pass. In the synced build, join and respawn at the actual Westfield pad without clipping; drive from Westfield to Open Country, Ironworks, Pine Ridge and Lake Rust on traversable surfaces without blockers. Record any route/marker failure and location; recheck counts if geometry changed.
- **Loading / empty / error states (`G7`, `T-20261214-214119`):** Open `Auction`, `Trade`, `Roll`, `Daily`, and `Stats`; confirm immediate `"Loading..."` feedback, timeout retry card after 4 s if server state stalls, and clear empty-state guidance (`Shop`/`Contract`/`Auction`/`Trade`).
- **Accessibility & high-contrast (`G9`, `T-20261214-214122` / `T-20261214-214124`):** Toggle Roblox `PreferredTextSize` (Large/Larger) and verify panels rescale via `UiKit.textScale()`/`LabelStyle`; toggle Settings `reducedMotion` and `sfxVolume` (`0%`..`100%`) and confirm `Celebrate` confetti/tween and `AudioFx` volume obey them cleanly.
- **Mesh & icon uploads (`G8a`, `G8b`, `G10`, `G13`, `G14`):** Follow `docs/OWNER_TODO.md` to upload `assets/store/*.png` to Creator Hub, `assets/ui/icons/icons_sheet.png` ID to `src/client/IconSheet.luau` (`SHEET_ID`), `assets/meshes/` per `docs/CONTENT/CAR_MESHES.md` & `MESH_MANIFEST.md`, and optional `success`/`error`/`cash` audio IDs in `Config/Audio.UI_SOUNDS`; inspect Shop, Parts (`G10`), Garage (`G12` stats/slots/15 swatches/nickname preview), and non-blocking first-run Guide overlay (`G11`) at `360x640`, `640x360`, and `1920x1080`.

- **Title, loading and spawn screens (`G17`, `8499905`, client only):** Join at `360x640` touch, `640x360`, and `1920x1080`; expect the branded loading screen with logo, a Config/Guide tip, and a progress bar that moves during preload; a welcome card on first join only; respawn fade that does not trap input; gamepad can dismiss the welcome card. Expected: no overlap with HUD, no Output errors. Mark NOT TESTED if the viewport is 1x1 or the build is stale.
