# Hermes lanes (how the AIs are run)

Ownership is in docs/AI_LANES.md. This file is only how Hermes drives them.

- One chat per AI in the Hermes project "Motor Tycoon": Claude, Codex, Gemini, plus QA. Work for a lane goes to that lane's chat only.
- Claude and Codex run as Hermes providers (anthropic, openai-codex) so their chats keep history. Gemini runs through its CLI; tools/hermes/lane.py keeps its session.
- QA/dispatcher: cheapest model that still has quota (Gemini Flash, then Haiku or a small Codex model, then local qwen3.5:9b). It writes each task, sends it to the lane, reads the result, runs tests (python3 tools/run_tests.py --require-types, stylua --check src), writes PASS or FAIL to docs/BOARD.md.
- Quota: if a lane returns 429, usage limit, rate limit or a timeout, write COOLDOWN with the time in docs/QUOTA_STATUS.md and give the unfinished ticket (with the BOARD context) to the next AI. Re-check every 30 minutes.
- Studio: only QA touches Studio, and only with the lock in docs/STUDIO_LOCK.md. No AI publishes to Roblox or spends money.
- Limit per task: 15 iterations.
- Next task: after each result the Manager reads docs/BOARD.md and picks the next ticket from docs/HANDOFF.md and docs/AI_LANES.md for the lane that owns it.
