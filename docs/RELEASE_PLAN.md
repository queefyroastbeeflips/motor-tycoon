# RELEASE_PLAN: the one plan the Manager follows (2026-12-14)

Goal: get Motor Tycoon release-ready as fast as possible. "Released" means all gates below are green and the
game sits in the Experience Betas soft launch. AIs never publish. Parker clicks release.
Where this file disagrees with GAME_BIBLE.md, the bible wins. Gate details live in READY_TO_RELEASE.md, lane
ownership in AI_LANES.md, per-lane tasks in LANE_WORKLIST.md, Parker's steps in OWNER_TODO.md.

## How the Manager uses this file
1. Every run: read BOARD.md, QUOTA_STATUS.md, new DONE results, then this file. Pick the highest item whose
   lane has quota and that is not already queued or done.
2. Work in this order. Do not start a later priority while an earlier one has an open task for a lane that is free.
3. Each task you hand out names: the files, the exit check (test, stylua, selene, compile), and the doc line to tick.
4. When a task finishes, tick it in LANE_WORKLIST.md or READY_TO_RELEASE.md, log it in BOARD.md, queue the next.
5. When nothing is left that AIs can do, write what is left for Parker into docs/OWNER_TODO.md (short, in order)
   and say so in the run summary. That is the finish line for the AI side.

## Priority 1: launch blockers the AIs can finish without Studio (do first, in parallel)
- Claude lane (systems, economy, tests, docs):
  - Add or extend offline tests for every service marked BUILT but unverified in LANE_WORKLIST.md (region spawner,
    richness, contract scaling, badges, settings, pin, first tips, codes, timing). Offline test = tests/*.luau.
  - Keep `python tools/run_tests.py --require-types` clean on CI. Fix any failure in Claude-owned files; write a
    request line for Codex for failures in Codex-owned files.
  - Economy: re-run tools/balance_sim.py against Config as the code really is (ECONOMY_CHECK.md says the old
    scenario is wrong). Write the corrected numbers to docs/ECONOMY_CHECK.md and a request line to Codex for any
    tier threshold or region pay that is off.
  - Remote audit: run tools/audit_remotes (CI check) and keep docs/REMOTES.md complete.
  - Review lane: read new commits from other lanes, write findings to docs/REVIEWS.md.
- Codex lane (map and driving):
  - Finish the map audits that do not need a human eye: MapAudit counts, spawn spots per launch region, road
    connectivity checks written as offline tests where possible.
  - Fix the three known type errors on Windows (PartCatalog, PartRoutes, RegionLoot) only if CI also reports them.
  - Driving feel items from LANE_WORKLIST.md Map section, one small task at a time.
- Gemini lane (UI and models, via the app ticket queue, one small ticket each):
  - Convoy screen for ConvoyState (request in AI_LANES.md), then phone layout items: 44 px buttons, panel sizes,
    controller focus (QA 51 to 54, Gate 3). Then the Settings, minimap, badge and codes screens polish.
  - Mesh and icon work only from docs/MESHY_BRIEF.md and the CarMeshes table. IDs come from Parker.

## Priority 2: Studio checks (only through QA, only with the lock, never publish)
Items marked "needs a Studio check" in LANE_WORKLIST.md, in this order: Gate 1 persistence (QA 32 to 38),
region spawner and richness, objective chain, convoy v2 two-player test, phone and controller (QA 51 to 54).
Take docs/STUDIO_LOCK.md, run the check in the shared TEST window via tools\open_studio.ps1, write VERIFIED or
FAILED with evidence into HANDOFF.md, release the lock. A failed check becomes a fix task for the owning lane.
If Studio cannot be reached, skip to the next item and log "Studio unavailable".

## Priority 3: flags
Flip a flag on only when its Studio check is VERIFIED and its offline tests pass: one flag per commit, noted in
HANDOFF.md. Leave OFF: trading (needs two-account test), convoyV2 until its two-player test, anything marked needs
Parker (badges ids, GROUP_ID, horn sound, mesh ids).

## What only Parker can do (keep this list current in OWNER_TODO.md)
Real-device and stranger tests (QA 1 to 3, 11, 31, phone and gamepad), friend two-player test, TIMED_RUN runs if a
human walk is needed, maturity questionnaire, icon and thumbnail upload, name and description, badge and group
ids, mesh imports, Experience Betas, the release click. The Manager never does these and never waits on them.

## Stop and rules
Never publish or release to Roblox, never spend, no credentials, Studio only via the lock. No retry loops: a task
that fails twice is split or sent to another lane, and the reason is logged. One owner per file (AI_LANES.md).
Hook files get small additions only. If every lane is in COOLDOWN, log it, recheck in 30 minutes, do nothing else.

## Release-ready = done for the AI side when
- Gates 1 to 4 in READY_TO_RELEASE.md have every AI-doable box ticked and only Parker boxes remain.
- CI is green on main, offline tests pass, audit_remotes shows 0, MapAudit passes.
- OWNER_TODO.md is up to date and in order. The Manager then reports "AI side complete" and keeps running only
  bug-fix and polish tasks from LANE_WORKLIST.md.
