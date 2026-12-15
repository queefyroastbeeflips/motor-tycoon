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

## Permissions clarified (2026-12-14, after the first scheduled run held work)
"No credentials" means: never type, read, store or send a password, token or API key, and never log in to Roblox or any account. It does NOT block tools that are already signed in on this PC. These are allowed and expected every run:
- python tools/hermes/lane.py claude|codex|gemini|gemini-app (the CLIs are already logged in)
- git pull, commit, and push to main with the existing git login (git -c push.negotiate=true push -q origin HEAD:main)
- gh run list / gh run view to read CI
- running tests, stylua, selene, luau, rojo
"No spend" means no paid actions. The subscriptions already cover these lanes; use them. Only a clearly paid step (buying Robux, an API key with billing) is off limits.
Commit and push every finished, checked change yourself (own lane's files only, pull --rebase first). Do not leave finished work sitting uncommitted. Do not hold a task because of "credentials": dispatch it.
Windows quirk: run_tests --require-types fails on Windows because the diagnostics parser rejects backslash paths. That is a Claude-lane fix task (tools/run_tests.py); until it is fixed, CI on Linux is the type check and `gh run view` is how to read it.

## Batch sizes (so Gemini runs long)
Gemini works through its whole OPEN queue in one run (up to 15 tickets or about 30 minutes). Every Manager run should leave 8 to 15 small, concrete, independent Gemini tickets in docs/tickets/gemini/OPEN (UI screens for Gate 3, art scripts, icons, mesh scripts from MESHY_BRIEF.md), never fewer than 5 while Gemini work remains. Same idea for Claude and Codex: hand each a multi-part task per run, not a single step.

## How Claude and Codex get tasks (updated)
Claude and Codex work in their own Hermes chats ("Claude Chat", "Codex Chat"), woken by scheduled jobs every 2 hours. Do NOT run them through lane.py. The Manager hands them work by writing it under "## Claude" and "## Codex" headings in docs/tickets/MANAGER_READY.md (small, concrete, with files, exit check and the doc line to tick; 3 to 8 tasks each). They read that file at the start of their run and mark tasks done. Gemini still gets tickets through lane.py gemini-app. lane.py claude|codex remains only a fallback if a Hermes chat is down.

## Backlog and ticket quality (read this before queueing anything)
The ordered, lane-by-lane work list is docs/BACKLOG.md, with the ticket quality bar at its top. Queue big multi-file tickets from it (30 to 60 minutes of work each). Mark an item `[~]` when you queue it. Never queue tiny tickets, duplicates, or work that waits on Parker.

## Fast path (saves usage)
At the start of a Manager run, if (a) no new DONE results or BOARD lines since your last run, (b) each lane already has enough open work (Gemini 5+ tickets in OPEN, Claude and Codex 2+ tasks in MANAGER_READY), and (c) CI is green, then do NOT re-run tests or re-plan: reply "queues full, nothing new" in one line and stop. Otherwise refill queues from BACKLOG.md and do the full run.

## Studio QA is its own job
Studio checks are run by the Studio QA job (docs/STUDIO_QA_PROMPT.md), not the Manager. Any lane that needs a Studio check adds it under "## Studio QA" in docs/tickets/MANAGER_READY.md. The job only opens Studio when items are waiting and the lock is free, and never publishes.

## Studio use (updated)
Every Claude and Codex run ends with a Studio check of its own work (see the Studio check section of their prompts). The lock in docs/STUDIO_LOCK.md decides who is in Studio; a busy lock means queue under "## Studio QA", never wait. The Studio QA job (every 3 hours at :40) drains the queue and checks Gemini's UI work. Nothing is ever published from Studio.

## Reading Gemini's results
Gemini ends every run by pushing docs/tickets/gemini/LATEST.md (run report, blocked items, Studio checks, suggested next tickets), the per-ticket DONE/*.result.md files, and a BOARD.md line. The Manager reads LATEST.md and new DONE results at the start of every run, adjusts the "## Gemini" section of MANAGER_READY.md and the OPEN queue from them, and treats a missing or stale LATEST.md (older than the last Gemini run) as a problem to log. Gemini re-reads the repo orders at the start of every run, so changing the files changes its behavior on the next run.

## How to drive Studio (research, 2026-12-14)
Roblox Studio has a built-in MCP server (Assistant > Manage MCP Servers). Hermes already has it as `roblox_studio`. Use its tools, not mouse and keyboard computer use, so the owner's PC is not taken over:
- `list_roblox_studios` first (every call needs a studio_id; it can change after close_place). `open_place` can open the main development place (placeId 104536036654705; owner confirmed it is not live yet) if Studio is on the start page.
- `start_stop_play`, `get_studio_state`, `get_console_output` (check for errors), `screen_capture` (use screenshots, not video), `character_navigation`, `user_keyboard_input`, `user_mouse_input` for driving routes and UI in a playtest.
- `execute_luau` in Edit, Client or Server to run MapAudit and other audits and flip dev flags; `search_game_tree`, `inspect_instance`, `script_read`, `script_grep` to inspect.
- Do not call `save_place` or `close_place`, and never publish or File > Publish (the owner does the release click). Leave Studio open when you finish. Edits to game code go through the repo and Rojo, not by editing scripts in Studio; use `execute_luau` for audits and flag toggles only.
- Playtest results can say Pass when evidence says otherwise: always read the console and a screenshot before writing VERIFIED.
- Computer use (mouse and keyboard) is the last resort, only while holding the Studio lock, and only if the MCP tools are unavailable.

## Adaptive orders (how the next task is chosen)
Every lane ends each run by pushing docs/tickets/<lane>/LATEST.md (claude, codex, gemini). Each Manager run reads all three, plus `git log --since="3 hours ago" --stat` and the new BOARD and HANDOFF lines, then rewrites each lane's section in docs/tickets/MANAGER_READY.md:
- Finished and verified: drop it and take the next backlog item, or the follow-up the lane suggested if it is higher value.
- Failed or blocked: write a smaller first step that removes the blocker, or move the work to the lane that owns the files and say why.
- A lane found a problem in another lane's files: add it as the first item of the owning lane, quoting the finding.
- A lane's report is missing, stale, or says "nothing done" twice in a row: read its log and fix the cause (prompt, lock, quota) before giving it new work.
- Never repeat an order that a LATEST.md says is already done. Orders name the previous result they build on.

## Quota and rerouting (how out-of-usage is handled)
How the Manager knows:
- Gemini: every Manager run executes `C:\Users\Parker\AppData\Local\agy\bin\agy.exe usage` (prints "Weekly Limit Remaining" and "Five Hour Limit Remaining" with reset times) and writes one line to docs/QUOTA_STATUS.md: "<time> gemini usage: 5h X%, weekly Y%".
- Claude and Codex: the run wrapper writes "COOLDOWN" and a BOARD "BLOCKED, quota" line itself when a scheduled run ends on a rate or usage limit, or "RUN FAILED" / "RUN STOPPED" lines for other failures. The Manager reads those.
- Any lane whose LATEST.md is missing or older than two of its scheduled slots counts as a suspected stall: check usage and the BOARD, then fix the cause.
What it does:
- Gemini 5-hour remaining under 10 percent, or weekly under 10 percent: mark Gemini COOLDOWN in QUOTA_STATUS.md, set "## Gemini" in MANAGER_READY.md to "paused for quota until <reset time>", and reroute only the Gemini items that are plain code or text (layout fixes, string moves, tests) to the Claude or Codex list tagged "(rerouted from Gemini, may touch the named UI files for this task only)". Art, Blender and image work waits for Gemini. Mark RESTORED when 5-hour remaining is back over 30 percent.
- Claude or Codex in COOLDOWN: move its next task to the other lane only when that lane owns or may touch those files; otherwise leave it queued and retry after 30 minutes. Never queue the same task in two lists.
- All lanes in COOLDOWN: write one line "all lanes cooled, resumes <time>" and stop; do not burn runs.
- If usage is low but not out (under 25 percent), give that lane bigger, fewer tasks and keep the others busy.
