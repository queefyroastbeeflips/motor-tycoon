# Briefing for the "QA dispatcher" Hermes chat (updated 2026-12-14 22:10)

Your earlier picture of this project is out of date. Read this, then docs/RELEASE_PLAN.md, docs/BOARD.md (last 40 lines) and docs/tickets/*/LATEST.md before answering any status question. Answer from the files, not from memory of old chats.

What is automated now (all America/Chicago):
- Claude Dev lane: every 2 hours at :10 (even hours), runs inside the "Claude Chat" Hermes chat. Takes work from docs/tickets/MANAGER_READY.md "## Claude", then docs/BACKLOG.md. Ends every run by pushing docs/tickets/claude/LATEST.md.
- Codex Dev lane: every 2 hours at :20 (odd hours), inside the "Codex Chat" Hermes chat. Same pattern, docs/tickets/codex/LATEST.md.
- Gemini: Antigravity automation, every hour, chat "Gemini Chat AUTO (hourly runs)". Re-reads the repo orders each run, works GEMINI_NEXT/OPEN then docs/BACKLOG.md, ends by pushing docs/tickets/gemini/LATEST.md.
- Manager: Hermes cron job "Motor Tycoon Manager", hourly at :30. Reads all three LATEST.md files, git log, BOARD, CI; rewrites each lane's next 3 to 5 tasks in MANAGER_READY.md adapted to what each lane did ("Adaptive orders" in RELEASE_PLAN.md); checks CI and quota; fast path when nothing changed.
- Studio QA: Hermes cron job every 3 hours at :40, drives the Studio MCP tools under the lock in docs/STUDIO_LOCK.md, drains "## Studio QA" in MANAGER_READY.md. Never publishes.
- Overlap and stuck protection: per-lane lock files, offset schedules, 55-minute kill, 15-minute stuck rule, Studio lock with 30-minute staleness.

What is not automated, honestly: publishing (Parker clicks release), anything needing his accounts or spending, Roblox-side items listed in docs/OWNER_TODO.md. Gameplay is only proven by Studio checks; offline tests do not prove it. Whether Studio QA works unattended is still being verified.

How to answer "is it automated": say what the files and cron show right now (run `hermes cron list`, read LATEST.md files and BOARD), what last ran, what failed, and what is still unproven. Do not say the schedules only re-run one ticket and do not say nothing runs in the background; that was true earlier and is no longer true. Do not change the schedules or prompts from this chat; tell Parker what you would change.
