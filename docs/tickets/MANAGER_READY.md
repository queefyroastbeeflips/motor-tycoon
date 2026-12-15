# Manager-ready tickets — 2026-12-14

Claude and Codex pick up these assignments in their scheduled Hermes chats; Gemini uses the Antigravity OPEN queue. Do not launch a headless worker from this manager run. No Studio, Roblox publishing, spending or credential entry. Mark STARTED/DONE here and in `docs/BOARD.md`.

## Claude

Take items in order, one at a time. Work only in your lane and use the normal Hermes chat, not the headless CLI. Report paths, checks and gaps; no Studio or publishing.

1. **C1 — remaining progression regression cases.** `fd0d6ff` already ships G4 startup `DailyJobsActive`; do not reimplement it. Compare C1 acceptance in `docs/LANE_WORKLIST.md` and `docs/BACKLOG.md` against `tests/test_daily.luau`, `tests/test_job_service.luau`, `tests/test_badges.luau`, `tests/test_settings.luau`, `tests/test_first_tips.luau`, `tests/test_codes.luau`, and `tests/test_pace.luau`. Add only uncovered progression cases in those tests; leave region-spawner tests to Codex X1. Run the changed focused tests and `python tools/run_tests.py --require-types`; list existing, newly proven, and deferred cases. Mark C1 done only when backlog acceptance is proven.
2. **C2 — offline economy balance.** Implement `tools/balance_sim.py` and record reproducible inputs, first-upgrade timing, deterministic results and outliers in `docs/ECONOMY_CHECK.md`. Read actual `src/shared/Config/` prices and payouts; no config edits. Run the simulation twice with the same seed and verify the same outputs; check the scenarios against the C2 backlog acceptance. Tick `docs/BACKLOG.md` C2 after the report and repeatability check.
3. **C3 — save migration and forced-leave coverage.** Edit `tests/test_game_data.luau`, `tests/test_save_snapshot.luau`, and `tests/test_truck_persist.luau` only. Use the existing offline fake-store fixtures for legacy migration round trips, persisted truck restoration and the forced-leave/final-save path, asserting retained progress and no duplicate credit. Do not touch real DataStores. Run the three focused suites and `python tools/run_tests.py --require-types`. Tick `docs/BACKLOG.md` C3 after the cases pass.


### C5 - Defensive remote validation and rate-limit review
- Read `src/shared/Remotes.luau` and its registrations; update `docs/REMOTES.md` with the validation/rate-limit inventory and gaps. Add offline rejection-only unit coverage in `tests/test_remote_validation.luau` where the existing harness supports it. No live requests, exploit recipes, or changes to another lane’s runtime files.
- Exit: document each audited route’s existing checks and owner; run `python tools/run_tests.py --require-types`; tick C5 in `docs/BACKLOG.md` after review.

### G25 — offline UI contract audit (rerouted from Gemini, may touch the named UI files for this task only)
- Offline only: write `tests/test_ui_contracts.luau` and `docs/UI_AUDIT_RESULT.md`. Read G15 Strings and the existing UiKit panels; check detectable UiKit.fit, 44 px targets, Strings usage, and close-path contracts. Document exemptions, runtime-only checks, and concrete repair tickets; no production edits.
- Exit: focused test and `python tools/run_tests.py --require-types` pass; leave G25 open for the owner lane’s fixes.

## Codex

Take items in order, one at a time. Continue the in-flight first item before claiming another. Report paths, checks and gaps; no Studio or publishing.

1. **X1 — finish spawn/streaming guardrails.** First backfill `docs/tickets/codex/LATEST.md` and BOARD with verified `92f3bb9` and the remaining scope; the footprint predicate already landed. Review the built map evidence and default ground probe; add only missing count/boundary checks in `tests/test_spawn_footprint.luau` and report actual integration gaps before touching production. Run the focused test and `python tools/run_tests.py --require-types`. Record offline acceptance separately from Studio respawn/traversal; the full frontier route matrix stays X2.
2. **X2 — road connectivity and frontier gating.** `src/shared/Config/Roads.luau` and `src/shared/Config/Regions.luau` are the write scope alongside a new `tests/test_road_connectivity.luau`. Read `src/server/World/Roads.luau` for the generation consumer. Assert intended hub-to-unlocked-region reachability, locked-frontier behavior, and valid edge endpoints; change config only if the regression confirms a fault. Run the focused and required-types suites. Tick `docs/BACKLOG.md` X2 only after publishing the route matrix and passing the gate.
3. **X3 — vehicle tuning guardrails.** Edit `src/shared/Config/Vehicles.luau`, `tests/test_vehicle_prices.luau`, and new `tests/test_vehicle_tuning.luau` if needed. Compare the actual starter-to-heavy vehicle progression with the documented speed/hauling constraints; pin supported ordering and bounds in focused tests. No chassis, UI or economy payout redesign. Run the focused and required-types suites; tick `docs/BACKLOG.md` X3 only after reporting the tested bounds and any tuning change.


### X4 - Tow and winch regression coverage
- Extend `tests/test_tow_rules.luau` and `tests/test_winch.luau` for tow limits, latch/release, and invalid or missing inputs. Read `src/shared/Config/TowRules.luau` and `src/shared/Config/Winch.luau` as contracts; do not tune them.
- Exit: both focused tests and `python tools/run_tests.py --require-types` pass; tick X4 in `docs/BACKLOG.md` after review.

### X5 - Weather and regional atmosphere config coverage
- Add `tests/test_weather_config.luau`; read `src/shared/Config/Weather.luau` and `src/shared/Config/RegionAtmosphere.luau`. Check region coverage, valid references and bounds at configuration boundaries; report any production changes separately.
- Exit: the focused test and `python tools/run_tests.py --require-types` pass; tick X5 in `docs/BACKLOG.md` after review.

## Gemini

**COOLDOWN — paused until at least 2026-12-15 00:44:51 CST (06:44:51 UTC).** The 5-hour window is at 0%. Do not claim OPEN, this queue, or BACKLOG work until the manager verifies quota above 30%. G15 Strings landed in `6605388`; G25 offline audit goes to Claude for now. The repair work stays with Gemini after the audit and quota restore.

Parked next, in order (not active):
1. **G16 — model previews.** `tools/art/render_previews.py`, `assets/previews/`; render every mesh kit at 800x500 with a clear 3/4 view; run Blender headless, inspect contact sheet and verify rerun skips unchanged models.
2. **G17 — load and spawn UX.** Client presentation only, using `src/shared/Config/Guide.luau` as the read contract; show branded preload, welcome and respawn transitions without trapping input. Compile changed scripts; queue phone/controller smoke checks.
3. **G18 — HUD polish.** `src/client` HUD modules only; coalesce toasts, animate cash/XP and add compact layout without sub-44 px targets. Compile and queue no-overlap/44 px checks.
4. **G19 — pass and reward view.** New client panel and preview config per `docs/DESIGN/PASS_AND_DAILIES.md`; respect flag and mock-only claims; document needed remotes in `docs/REMOTES.md`, no server files. Compile and run required-types tests.
5. **G20 — map art.** MapScreen, Minimap, `tools/art`, `assets/ui/map` and `docs/ICONS_STATUS.md`; regenerate map legend, icons and locked overlays, inspect previews and compile changed client files.

After restore, take one at a time, run `stylua --check src`, compile changed Luau, run `python tools/run_tests.py --require-types` and update `docs/tickets/gemini/LATEST.md` and BOARD after each run. G21, G22, G24 and G23 remain in BACKLOG. No Studio, uploads or publishing.

## Studio QA
- **Preflight:** Use the current synced build on Rojo port `34880` per `docs/ROJO_CONNECT.md`; confirm JobsUi, ConvoyUi and Strings exist and the viewport can actually be exercised. If stale or unavailable, log the blocker in HANDOFF and leave device checks open.
- **Daily streak:** The Dec 15 04:06 UTC run saw day 3 and 7 toasts and the gold plate. With the daily flag on in TEST, use `ServerStorage.DevDaily` reset and advance to day 3; inspect teal garage paint/tint, then advance to day 7 for gold plate and check for clean Output. Do not count offline passes as viewport evidence.
- **Published save/rejoin — blocked:** First record a distinct private TEST universe ID and confirm audience is private; never use public universe `10780541589`. With a disposable test profile in the verified private environment, earn and spend progress, leave/rejoin and verify balances, unlocks and truck persist without duplicate rewards; separately record shutdown coverage. Do not publish or touch live player data.
- **Convoy receipt (`ConvoyUi.client.luau`, `T-20261214-203723`, `G2`):** Enable `convoyV2` in Studio (`DevFlag`), open Convoy receipt with 1 row and 6+ rows at `360x640`, `640x360`, and `1920x1080`. Expect `scrollList` clipped inside its bounds with an `8 px` gap above `ReceiptFooter`/`Done` (`44 px`), `ConvoyChip` stacked cleanly below `Minimap` + `ExploredLabel`, and gamepad focus on `Done` with `B` to close.
- **Phone & controller sweep (`G1`, `G2`, `G3`, `G6`, QA 51-54):** At `360x640`, `640x360` (touch & non-touch), and `1920x1080`, set `RunUiAudit` on `LocalPlayer` and open each panel (`Shop`, `Contract Board`, `Settings`, `Stats`, `Codex`, `Trade`, `Auction`, `Roll`, `MapScreen`, `Yard`, `Decor`, `Parts`, `PlotAccess`, `Route`) plus `Build`, `Winch`, `DriveHud`, `LapTimer`, `DailyChip`, `Guide`, `MenuToggle`. Expect `0` buttons `< 44 px`, zero overlap with `CarryHud` / bottom buttons / top-right minimap column, unified `UiKit.PALETTE` dark ink + gold edge look, and gamepad `SelectionGroup` containment + `B` to close.
- **Daily jobs board (`JobsUi.client.luau`, `G4`):** Use separate play sessions with `dailyJobs` OFF and ON at startup (the server sets `DailyJobsActive` at startup). OFF: JobsButton hidden. ON: three rows with progress bars, green Claim when complete, two-step Reroll only at zero progress, UTC reset and error/retry at `360x640`, `640x360`, `1920x1080`.
- **Icons, badges & minimap (`G5`):** Inspect `assets/ui/icons/icons_sheet.png`, `assets/ui/badges/badges_sheet.png`, and `assets/ui/minimap/minimap_sheet.png` (for Parker's Studio upload; no Roblox asset IDs wired yet).
- **Codex X1 — spawn pads, salvage, and road links:** Existing built-map evidence reports region counts at 45/30/35/30/20 minima, 32 dry quarry markers, and 664 Rojo outputs; do not treat this as a runtime pass. In the synced build, join and respawn at the actual Westfield pad without clipping; drive from Westfield to Open Country, Ironworks, Pine Ridge and Lake Rust on traversable surfaces without blockers. Record any route/marker failure and location; recheck counts if geometry changed.
- **Loading / empty / error states (`G7`, `T-20261214-214119`):** Open `Auction`, `Trade`, `Roll`, `Daily`, and `Stats`; confirm immediate `"Loading..."` feedback, timeout retry card after 4 s if server state stalls, and clear empty-state guidance (`Shop`/`Contract`/`Auction`/`Trade`).
- **Accessibility & high-contrast (`G9`, `T-20261214-214122` / `T-20261214-214124`):** Toggle Roblox `PreferredTextSize` (Large/Larger) and verify panels rescale via `UiKit.textScale()`/`LabelStyle`; toggle Settings `reducedMotion` and `sfxVolume` (`0%`..`100%`) and confirm `Celebrate` confetti/tween and `AudioFx` volume obey them cleanly.
- **Mesh & icon uploads (`G8a`, `G8b`, `G10`, `G13`, `G14`):** Follow `docs/OWNER_TODO.md` to upload `assets/store/*.png` to Creator Hub, `assets/ui/icons/icons_sheet.png` ID to `src/client/IconSheet.luau` (`SHEET_ID`), `assets/meshes/` per `docs/CONTENT/CAR_MESHES.md` & `MESH_MANIFEST.md`, and optional `success`/`error`/`cash` audio IDs in `Config/Audio.UI_SOUNDS`; inspect Shop, Parts (`G10`), Garage (`G12` stats/slots/15 swatches/nickname preview), and non-blocking first-run Guide overlay (`G11`) at `360x640`, `640x360`, and `1920x1080`.
