# Manager-ready tickets — 2026-12-14

Claude and Codex pick up these assignments in their scheduled Hermes chats; Gemini uses the Antigravity OPEN queue. Do not launch a headless worker from this manager run. No Studio, Roblox publishing, spending, credential entry or worker pushes. Mark STARTED/DONE here and in `docs/BOARD.md`.

## Claude

Take items in order, one at a time. Work only in your lane and use the normal Hermes chat, not the headless CLI. Report paths, checks and gaps; no Studio, push or publish.

1. **C1 — daily jobs availability and remaining regression cases.** `tests/test_daily.luau` already covers the shipped pause behavior; add only uncovered C1 cases there and in `tests/test_job_service.luau`. Implement the accepted G4 handoff in `src/server/Services/JobService.luau`: publish the boolean `ReplicatedStorage.DailyJobsActive` at `JobService.start()` from the existing server-side daily jobs setting, including false, without changing release flag defaults, reward paths, or any client files. Check with the focused daily/job tests and `python tools/run_tests.py --require-types`. Tick `docs/BACKLOG.md` C1 only after the definition there and G4 handoff are verified; report `docs/AI_LANES.md` G4 contract status to the manager.
2. **C2 — offline economy balance.** Implement `tools/balance_sim.py` and record reproducible inputs, first-upgrade timing, deterministic results and outliers in `docs/ECONOMY_CHECK.md`. Read actual `src/shared/Config/` prices and payouts; no config edits. Run the simulation twice with the same seed and verify the same outputs; check the scenarios against the C2 backlog acceptance. Tick `docs/BACKLOG.md` C2 after the report and repeatability check.
3. **C3 — save migration and forced-leave coverage.** Edit `tests/test_game_data.luau`, `tests/test_save_snapshot.luau`, and `tests/test_truck_persist.luau` only. Use the existing offline fake-store fixtures for legacy migration round trips, persisted truck restoration and the forced-leave/final-save path, asserting retained progress and no duplicate credit. Do not touch real DataStores. Run the three focused suites and `python tools/run_tests.py --require-types`. Tick `docs/BACKLOG.md` C3 after the cases pass.


### C5 - Defensive remote validation and rate-limit review
- Read `src/shared/Remotes.luau` and its registrations; update `docs/REMOTES.md` with the validation/rate-limit inventory and gaps. Add offline rejection-only unit coverage in `tests/test_remote_validation.luau` where the existing harness supports it. No live requests, exploit recipes, or changes to another lane’s runtime files.
- Exit: document each audited route’s existing checks and owner; run `python tools/run_tests.py --require-types`; tick C5 in `docs/BACKLOG.md` after review.

## Codex

Take items in order, one at a time. Continue the in-flight first item before claiming another. Report paths, checks and gaps; no Studio, push or publish.

1. **X1 — continue spawn/streaming guardrails.** Continue the in-flight `src/server/World/SpawnFootprint.luau` and `tests/test_spawn_footprint.luau`; do not restart the static map audit. Use the audit as evidence for edge cases, and report any additional production integration file needed before editing it. Run the focused test and `python tools/run_tests.py --require-types`; distinguish runtime streaming verification from geometry assertions. Tick `docs/BACKLOG.md` X1 when static acceptance passes; leave runtime QA outstanding.
2. **X2 — road connectivity and frontier gating.** `src/shared/Config/Roads.luau` and `src/shared/Config/Regions.luau` are the write scope alongside a new `tests/test_road_connectivity.luau`. Read `src/server/World/Roads.luau` for the generation consumer. Assert intended hub-to-unlocked-region reachability, locked-frontier behavior, and valid edge endpoints; change config only if the regression confirms a fault. Run the focused and required-types suites. Tick `docs/BACKLOG.md` X2 only after publishing the route matrix and passing the gate.
3. **X3 — vehicle tuning guardrails.** Edit `src/shared/Config/Vehicles.luau`, `tests/test_vehicle_prices.luau`, and new `tests/test_vehicle_tuning.luau` if needed. Compare the actual starter-to-heavy vehicle progression with the documented speed/hauling constraints; pin supported ordering and bounds in focused tests. No chassis, UI or economy payout redesign. Run the focused and required-types suites; tick `docs/BACKLOG.md` X3 only after reporting the tested bounds and any tuning change.


### X4 - Tow and winch regression coverage
- Extend `tests/test_tow_rules.luau` and `tests/test_winch.luau` for tow limits, latch/release, and invalid or missing inputs. Read `src/shared/Config/TowRules.luau` and `src/shared/Config/Winch.luau` as contracts; do not tune them.
- Exit: both focused tests and `python tools/run_tests.py --require-types` pass; tick X4 in `docs/BACKLOG.md` after review.

### X5 - Weather and regional atmosphere config coverage
- Add `tests/test_weather_config.luau`; read `src/shared/Config/Weather.luau` and `src/shared/Config/RegionAtmosphere.luau`. Check region coverage, valid references and bounds at configuration boundaries; report any production changes separately.
- Exit: the focused test and `python tools/run_tests.py --require-types` pass; tick X5 in `docs/BACKLOG.md` after review.

## Gemini

Gemini finished G1 to G15 (see docs/tickets/gemini/LATEST.md and BOARD). Work next, in this order, one at a time, committing each: **G16** (model preview renders, needed for the progress page), then **G17, G18, G19, G20, G21, G22, G24, G25, G23** from docs/BACKLOG.md. Each is a big 30 to 60 minute item with its definition of done in the backlog line. Rules: client UI, art scripts, Blender kits and docs only; no server files (list needs in docs/REMOTES.md for Claude); no Studio, no uploads, no publishing. Run stylua --check src, luau-compile on changed files and python tools/run_tests.py --require-types after each batch. End every run by overwriting docs/tickets/gemini/LATEST.md and adding the BOARD RUN SUMMARY line.

- **Studio QA follow-up (G1 to G4/G6):** Studio QA must load the current repo build (Rojo connected) before rerunning the receipt, jobs board and phone/controller checks; that is a QA item, not Gemini work.

## Studio QA (claude)
- Daily streak (flag daily is on): in TEST, fire ServerStorage.DevDaily with "reset", then "next" x3 and x7. Expect toast "Daily streak: day N", teal paint at day 3, gold plate at day 7, no Output errors. Offline test tests/test_daily.luau already passes; Studio only confirms the client chip and plate.

## Studio QA
- **Convoy receipt (`ConvoyUi.client.luau`, `T-20261214-203723`, `G2`):** Enable `convoyV2` in Studio (`DevFlag`), open Convoy receipt with 1 row and 6+ rows at `360x640`, `640x360`, and `1920x1080`. Expect `scrollList` clipped inside its bounds with an `8 px` gap above `ReceiptFooter`/`Done` (`44 px`), `ConvoyChip` stacked cleanly below `Minimap` + `ExploredLabel`, and gamepad focus on `Done` with `B` to close.
- **Phone & controller sweep (`G1`, `G2`, `G3`, `G6`, QA 51-54):** At `360x640`, `640x360` (touch & non-touch), and `1920x1080`, set `RunUiAudit` on `LocalPlayer` and open each panel (`Shop`, `Contract Board`, `Settings`, `Stats`, `Codex`, `Trade`, `Auction`, `Roll`, `MapScreen`, `Yard`, `Decor`, `Parts`, `PlotAccess`, `Route`) plus `Build`, `Winch`, `DriveHud`, `LapTimer`, `DailyChip`, `Guide`, `MenuToggle`. Expect `0` buttons `< 44 px`, zero overlap with `CarryHud` / bottom buttons / top-right minimap column, unified `UiKit.PALETTE` dark ink + gold edge look, and gamepad `SelectionGroup` containment + `B` to close.
- **Daily jobs board (`JobsUi.client.luau`, `G4`):** With `dailyJobs` OFF, verify `JobsButton` is hidden. Flip `dailyJobs` ON (`DevFlag`), confirm `JobState` populates 3 rows with progress bars, `Claim` (green when complete), 2-step `Reroll` (`0` progress only), UTC reset footer, and error/retry state at `360x640`, `640x360`, and `1920x1080`.
- **Icons, badges & minimap (`G5`):** Inspect `assets/ui/icons/icons_sheet.png`, `assets/ui/badges/badges_sheet.png`, and `assets/ui/minimap/minimap_sheet.png` (for Parker's Studio upload; no Roblox asset IDs wired yet).
- **Codex X1 — spawn pads, salvage, and road links:** Join and respawn at Westfield's actual player pad; expect ground support and no clipping. On the built map, confirm at least 45/30/35/30/20 salvage markers in Westfield/Open Country/Ironworks/Pine Ridge/Lake Rust, counting the starter field in Westfield; check that quarry-floor markers are dry and supported. Drive from Westfield to each of the other four launch regions; expect continuous traversable surface with no collision blockers. Record any failure with its route or marker and position.
- **Loading / empty / error states (`G7`, `T-20261214-214119`):** Open `Auction`, `Trade`, `Roll`, `Daily`, and `Stats`; confirm immediate `"Loading..."` feedback, timeout retry card after 4 s if server state stalls, and clear empty-state guidance (`Shop`/`Contract`/`Auction`/`Trade`).
- **Accessibility & high-contrast (`G9`, `T-20261214-214122` / `T-20261214-214124`):** Toggle Roblox `PreferredTextSize` (Large/Larger) and verify panels rescale via `UiKit.textScale()`/`LabelStyle`; toggle Settings `reducedMotion` and `sfxVolume` (`0%`..`100%`) and confirm `Celebrate` confetti/tween and `AudioFx` volume obey them cleanly.
- **Mesh & icon uploads (`G8a`, `G8b`, `G10`, `G13`, `G14`):** Follow `docs/OWNER_TODO.md` to upload `assets/store/*.png` to Creator Hub, `assets/ui/icons/icons_sheet.png` ID to `src/client/IconSheet.luau` (`SHEET_ID`), `assets/meshes/` per `docs/CONTENT/CAR_MESHES.md` & `MESH_MANIFEST.md`, and optional `success`/`error`/`cash` audio IDs in `Config/Audio.UI_SOUNDS`; inspect Shop, Parts (`G10`), Garage (`G12` stats/slots/15 swatches/nickname preview), and non-blocking first-run Guide overlay (`G11`) at `360x640`, `640x360`, and `1920x1080`.
