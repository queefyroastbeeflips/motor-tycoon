# Hermes lanes (how the AIs are run)

Ownership is in docs/AI_LANES.md. This file is how Hermes drives them. The three AIs together develop the whole game; the split only keeps them out of each other's files.

## Setup
- One Manager chat in Hermes (project "Motor Tycoon"). Model: Codex (provider openai-codex), fallback Claude Haiku. It never writes game code.
- Gemini is the Antigravity desktop app with Parker in the loop (lane gemini-app): the Manager queues tickets with lane.py, Parker says go in the app, results come back as files (docs/tickets/gemini/README.md). Check state with lane.py gemini-app --list. The unattended agy lane (lane gemini) stays for when Parker says to run Gemini without him.
- Other workers run through tools/hermes/lane.py, each with its own saved session so it remembers earlier work: claude (Claude Code CLI), codex (Codex CLI), gemini (Antigravity, agy.exe; the old Gemini CLI is retired).
- Shared memory is docs/BOARD.md (every task and result), docs/QUOTA_STATUS.md (cooldowns) and docs/HANDOFF.md.

## The Manager's loop (runs on its own, a ticket at a time per lane)
1. Read BOARD, QUOTA_STATUS, HANDOFF, GAME_BIBLE and the open lists in AI_LANES.
2. If a lane has no ticket, plan one from the whole-game backlog (GAME_BIBLE, MAP_STORY, WORLD_LAYOUT, SYSTEMS_SPEC, QA_CHECKLIST, HANDOFF "not built" lists). Every lane should always have a next ticket.
3. Write each ticket to a file (scope, files it may edit, files it may not, verified excerpt, definition of done) and run lane.py. For Gemini use lane gemini-app; it returns QUEUED, so carry on with the other lanes. When Gemini tickets are waiting, tell Parker in your status ("N Gemini tickets waiting, say go in the Antigravity app"). Read DONE/*.result.md later.
4. Read the result. Run python tools/run_tests.py --require-types and stylua --check src. Write PASS or FAIL to BOARD.
5. FAIL: send a fix ticket back to the same lane (session resume keeps its context). PASS: plan the next ticket from what it found.
6. Run lanes in parallel when their file scopes do not overlap.

## When a lane runs out of usage
lane.py exits 75 and writes COOLDOWN to QUOTA_STATUS. The Manager gives the same ticket with its BOARD context to another lane that may do it (Claude, Codex, Gemini in that order), noting in the ticket that it is covering for the owner and must stay inside the ticket's files. Gemini-only work (3D models, icons, textures) waits for Gemini. Check `agy usage` for Gemini's windows. Re-test cooled lanes every 30 minutes and write RESTORED.
If the Manager's own model is rate limited, Hermes falls back to the next one; carry on from BOARD.

## Checks on Windows
Run powershell -ExecutionPolicy Bypass -File tools\setup_tools.ps1 once (installs luau and luau-lsp into .tools), and rokit install for rojo, stylua and selene. If tests still cannot run on the PC, use the CI result instead: gh run list --branch main --limit 1 after a push. A lane result is only PASS when the checks ran. lane.py now logs FAILED on an empty reply or a non-zero exit; raw output of every run is kept in %LOCALAPPDATA%\hermes\lane_logs.

## Hard rules
- Studio only through QA and the lock in docs/STUDIO_LOCK.md. One agent at a time.
- Never publish to Roblox, never spend money, no credentials in files or prompts.
- 15 iterations per task, no retry loops. Log a failing lane and move on.
- Hook files (Remotes, Flags, init.server, Types) get small additions only, pull-rebase before, push after, note in HANDOFF.

## Permissions (Parker asked for no permission stalls)
- Claude lane: bypassPermissions. Codex lane: approval never, danger-full-access. Gemini (agy CLI): wide allow list. Antigravity app: global preset Turbo; hourly ticket check now every 3 hours.
- Because tools no longer block anything, the rules are kept in the prompts: never publish to Roblox, never spend money, never touch Studio outside QA with the lock, no deleting outside a ticket's scope.

## Release plan
The Manager's plan is docs/RELEASE_PLAN.md (priorities, lane tasks, Studio-only-via-QA, what only Parker can do, finish line). The scheduled Manager job (every 3 hours at :30) reads it each run, 30 min before the Antigravity ticket check.

## Art tools on the PC
Pillow is installed (python). Blender 5.3.1: "C:\Program Files\Blender Foundation\Blender 5.3\blender.exe" (not on PATH; call it by full path, e.g. blender.exe --background --python tools/art/car_kit.py).

## Scheduled workers (Hermes jobs)
- Motor Tycoon Manager: hourly at :30 (plans, queues, checks).
- Claude Dev: every 2 hours at :10, runs python tools/hermes/lane.py claude docs/CLAUDE_DEV_PROMPT.md (resumes the saved Claude chat).
- Codex Dev: every 2 hours at :20 on odd hours, runs lane.py codex docs/CODEX_DEV_PROMPT.md (resumes the saved Codex chat).
- Gemini: Antigravity automation, hourly at :00 (reads the ticket queue).
All output shows in `hermes cron runs`; the Manager still reads results from docs/BOARD.md.

## Update: Claude and Codex run inside Hermes chats
The Claude Dev and Codex Dev jobs now post the standing prompt into the existing Hermes sessions "Claude Chat" (claude-sonnet-5-5, subscription) and "Codex Chat" with hermes chat --resume <session id> --query-file <prompt> --oneshot --yolo, so each AI keeps one chat visible in Hermes. Script: %LOCALAPPDATA%\hermes\scripts\run_lane.py.

Run reports: each lane overwrites docs/tickets/<lane>/LATEST.md at the end of every run; the Manager reads them and writes adapted next orders (see RELEASE_PLAN.md, Adaptive orders).

Watchdog: Hermes job "Motor Tycoon Watchdog" runs scripts/health_check.py every 15 minutes with no LLM and no usage. It removes dead lane locks, finishes or flags stuck git operations, pushes commits a lane left behind, restores the repo git identity, releases a Studio lock older than 35 minutes, and flags Studio or Antigravity being closed, low disk, hung jobs and stale lane reports in %LOCALAPPDATA%\hermes\health\health.md.

## Persistent recovery guard

The repository dispatcher records each provider's health in
%LOCALAPPDATA%/hermes/worker_health.sqlite3. One provider can have one active
run or recovery probe. Ordinary failures back off for 5, 10, 20, 40, then
60 minutes. Quota errors wait at least 30 minutes. A later successful run
clears the failures. Timed-out or interrupted runs remain held for host
cleanup while other provider queues continue.

Inspect with python tools/hermes/recovery.py status. The host watchdog can
reset a held provider after confirming the old process tree is stopped and
its partial work is accounted for. The command is
python tools/hermes/recovery.py reset PROVIDER --processes-stopped.
An unexpired active lease cannot be reset.

Current scheduled jobs use the Windows-only run_lane.py wrapper. That wrapper
must wrap its existing Hermes invocation with Recovery.claim/finish, using
the same database path as lane.py, before these protections cover that route.
Never nest both guards for the same provider. Read PROGRESS.md for deployment
and test evidence. Cloud checks cover repository code, not Windows deployment.
