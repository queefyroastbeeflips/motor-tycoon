# BACKLOG: big, ordered work for each lane (2026-12-14)

How to use: a lane (or the Manager) takes the FIRST item for that lane that is not `[x]` and not `[~]`, marks it `[~]` with the date and lane, does it, then marks it `[x]` with the commit. Verify each item against the real code first (the notes here come from the docs, the code is the truth). If an item turns out to be already done, tick it `[x] (already done)` and take the next one. Add new items at the end of the lane's list; keep each lane's list at 8+ open items.

## Ticket quality bar (stops wasted usage)
- One ticket = 30 to 60 minutes of real work across several files, never "run stylua" or "fix one label". Bundle small fixes into one ticket.
- A ticket names: goal, files it may touch, exit checks (tests, stylua, luau-compile, screenshots or script output), the doc line to tick.
- Never queue a ticket whose work is already in OPEN, DONE, or marked `[~]` here.
- Do not queue a ticket that waits on Parker (mesh ids, group id, badge ids, a Studio session). Park those in OWNER_TODO.md.
- Prefer building ahead (features, tests, UI, art scripts) for flags that are still off, over polishing what is already fine.

## Gemini (UI and art; UI files in src/client, art in tools/art and assets)
- [x] G1 (2026-12-15, gemini) Phone and controller sweep, group A: Shop, Contract board, Settings, Stats, Codex, Daily chip. For each: 44 px targets, UiKit.fit at 360x640, 640x360 and 1920x1080, gamepad focus order (SelectionGroup, B to close), nothing over the bottom bar. Fix them, write results to docs/UI_AUDIT_RESULT.md (Gate 3, QA 51 to 54). See `docs/UI_AUDIT_RESULT.md` & `docs/tickets/gemini/DONE/G1-group-a-ui-audit.result.md`.
- [x] G2 (2026-12-15, gemini) Same sweep, group B: ConvoyUi, TradeUi, AuctionUi, RollUi, MenuToggle, HudDock, Minimap, MapScreen. See `docs/UI_AUDIT_RESULT.md` & `docs/tickets/gemini/DONE/G2-group-b-ui-audit.result.md`.
- [x] G3 (2026-12-15, gemini) Same sweep, group C: Yard, Build, Decor, Parts, PlotAccess, Winch, Route, Guide, LapTimer, DriveHud. See `docs/UI_AUDIT_RESULT.md` & `docs/tickets/gemini/DONE/G3-group-c-ui-audit.result.md`.
- [x] G4 (2026-12-15, gemini) Daily jobs board UI (flag dailyJobs says it needs the board UI): read docs/DESIGN/PASS_AND_DAILIES.md, Config/Jobs.luau and the JobService remotes in Remotes.luau; build the client screen with rows, progress, claim buttons, empty and error states. Request lines for any missing remote go to docs/AI_LANES.md. See `docs/tickets/gemini/DONE/G4-daily-jobs-ui.result.md`.
- [x] G5 (2026-12-15, gemini) Icon set: run and extend tools/art/make_icons.py, make_badges.py, make_minimap_icons.py for every item, badge and minimap marker the code references; view the PNG contact sheets; write assets/ui/icons manifest and docs/ICONS_STATUS.md listing what is real and what is still a placeholder. See `docs/ICONS_STATUS.md` & `docs/tickets/gemini/DONE/G5-icon-set.result.md`.
- [x] G6 (2026-12-15, gemini) UI consistency pass: one palette and type scale in UiSkin and UiKit, replace one-off colours and fonts in the other client files, keep behaviour identical; list changes in docs/UI_OVERHAUL.md. See `docs/UI_OVERHAUL.md` & `docs/tickets/gemini/DONE/G6-ui-consistency.result.md`.
- [x] G7 (2026-12-15, gemini) Empty, loading and error states for every panel that fetches data (Auction, Trade, Roll, Daily, Stats): spinner or message, never a blank box. See `docs/tickets/gemini/DONE/T-20261214-214119.result.md`.
- [x] G8 (2026-12-15, gemini) Mesh pipeline: run the Blender scripts (car_kit, part_kit, wreck_kit, prop_kit) headless, check mesh_bounds, regenerate MESH_MANIFEST.md, list in docs/CONTENT which meshes are ready for Parker to import (never write mesh ids). See `docs/CONTENT/CAR_MESHES.md`, `docs/CONTENT/MESH_MANIFEST.md`, `docs/tickets/gemini/DONE/T-20261214-214120.result.md`, & `docs/tickets/gemini/DONE/T-20261214-214121.result.md`.
- [x] G9 (2026-12-15, gemini) Accessibility and polish: text size setting honoured by all panels, colour-blind safe status colours, sound and reduced-motion toggles wired to Settings. See `docs/tickets/gemini/DONE/T-20261214-214122.result.md` & `docs/tickets/gemini/DONE/T-20261214-214124.result.md`.
- [x] G10 (2026-12-15, gemini) Shop and Parts screens: item cards with icon, price, owned count, and a clear locked state with the unlock requirement; use the icon sheet; check 360x640, 640x360 and 1920x1080. See `docs/tickets/gemini/DONE/G10-shop-and-parts-screens.result.md`.
- [x] G11 (2026-12-15, gemini) Tutorial and first-run guide screens: a short step overlay (drive, tow, sell, upgrade) wired to the existing Guide module, skippable, never blocking input; write the step text to a Config table. See `docs/tickets/gemini/DONE/G11-tutorial-guide-overlay.result.md`.
- [x] G12 (2026-12-15, gemini) Garage and vehicle inspect UI: stats bars, part slots, condition, paint swatches, rename; no new server remotes (use existing ones, list any missing in docs/REMOTES.md as a request line for Claude). See `docs/tickets/gemini/DONE/G12-garage-vehicle-inspect-ui.result.md`.
- [~] G13 Store page art pack (tools/art, assets/store): icon 512, banner and 5 screenshot-style key art frames rendered with Pillow or Blender from existing assets, plus a text checklist in docs/OWNER_TODO.md for what Parker must upload himself.
- [x] G14 (2026-12-15, gemini) Sound and feedback pass: list every UI action that lacks feedback (click, success, error, cash), add a Config table of sound ids as placeholders, wire the hooks in UiKit so adding real ids later is one edit. See `docs/UI_SOUND_AUDIT.md` & `docs/tickets/gemini/DONE/G14-sound-feedback-pass.result.md`.
- [ ] G15 Localisation-ready text: move hard-coded user-facing strings in client UI files into one Strings module, no behaviour change.
- [ ] G16 Model preview renders for the progress report: run Blender headless (C:\Program Files\Blender Foundation\Blender 5.3\blender.exe) to render a clean 3/4-view still (800x500, soft light, plain backdrop) of every car, part kit, wreck and prop in assets/meshes into assets/previews/<name>.png, one script tools/art/render_previews.py that is re-runnable and skips unchanged models; look at the stills, fix bad framing, commit them. The report page tools/report/make_report.py shows them automatically.

## Claude (systems, economy, tests, design docs)
- [~] C1 (2026-12-15, claude) Offline tests for every service marked BUILT but unverified in LANE_WORKLIST.md (region spawner, richness, contract scaling, badges, settings, pin, first tips, codes, timing, daily pause). One test file per service, run in the harness. Progress: daily pause done (tests/test_daily.luau); contract scaling already in test_region_economy; remaining: region spawner, badges, settings, first tips, codes, timing recheck.
- [~] C2 Economy truth: re-run tools/balance_sim.py against the real Config (ECONOMY_CHECK.md says the old scenario is wrong), write corrected tier timing and region pay into docs/ECONOMY_CHECK.md, and list the exact Config numbers Codex or Parker should change.
- [~] C3 Persistence: migration tests for every save schema version up to the current one, round-trip tests, forced-leave cases (mid-sale, mid-load, mid-crate, mid-contract) as offline tests with a fake store.
- [ ] C4 Trading and auction safety: offline simulation tests for duplication, rollback and double-accept races (TradeService, AuctionService), written so the later two-account Studio test only confirms them.
- [~] C5 Remote audit: every remote in Remotes.luau has validation, a rate limit and an entry in docs/REMOTES.md; add tests that fire bad payloads (wrong types, huge numbers, NaN) at each handler.
- [ ] C6 Exploit review: read the Ledger kinds and money paths, list every way money or items could be created, write findings to docs/REVIEWS.md with a test for each fix.
- [ ] C7 Convoy v2 follow-ups: leave handling, payout splits at the edges, disconnect during delivery, all as offline tests; then update docs/DESIGN/CONVOYS_V2.md with what was verified.
- [ ] C8 Tooling: make tools/run_tests.py, CI and the Windows runner agree (diagnostics, paths, exit codes), and add a one-command `tools/check_all.py` that runs compile, cycles, types, stylua, selene and tests with a clean summary.
- [ ] C9 Design docs: pick the next Update spec that is least specified (UPDATE1_SPECS to UPDATE25_AND_3_SPECS), fill every missing number, edge case and Config table so a builder can implement it without asking.

## Codex (map and driving; World/, Vehicle, Tow, Winch, Mud, Weather, region services)
- [~] X1 MapAudit offline: checks for spawn counts per launch region against ECONOMY_CHECK targets, no spots in water or under terrain (using the data in Config), every region reachable from Westfield by road.
- [~] X2 Road and route connectivity as pure-data tests (graph of roads, gates, frontier flags): no dead ends, no unreachable POI, frontier barriers match the frontier flag.
- [~] X3 Vehicle tuning validation: every vehicle in Config has sane mass, torque, tow rating, seat layout, and the numbers match docs; tests catch typos and outliers.
- [~] X4 Tow and winch rules as tests: tow rating vs wreck class, hitch limits, winch range and mud rules, regardless of Studio.
- [~] X5 Weather and region atmosphere config validation: every region has valid lighting, weather weights sum to one, transitions legal.
- [ ] X6 Driving feel pass on config only (no Studio): steering, braking, mud and slope numbers reviewed against the design docs; list any change in docs/MAP_STATUS.md.
- [ ] X7 Map budget: part counts and instance budgets per region computed from the map data, with a warning list for anything over budget.
- [ ] X8 Type errors in Codex-owned files that CI also reports (PartCatalog, PartRoutes, RegionLoot): fix at the root, not with casts.
- [ ] X9 Map content scripts: finish any region whose landmarks or salvage spots are marked missing in MAP_STATUS.md, data-first so tests can check it.
