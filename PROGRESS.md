# Shared progress

## Cloud Codex

Done in Cloud, awaiting Windows integration. Recovery work based on main f15d75f on December 18, 2026.
Isolated branch codex/hermes-recovery. Claims cover docs/MANAGER_PROMPT.md,
docs/tickets/MANAGER_READY.md, tools/hermes/lane.py, tests/test_hermes_lane.py,
and the previously prepared recovery patch files. Existing Windows claims
must be checked before integration. This copy cannot inspect Windows host
locks, Hermes session state, schedules, health.md, or run_lane.py.

The last synced BOARD shows Claude failing twice at 21:10 and 21:11 UTC.
Codex LATEST is dated December 15. These do not establish continuing
successful development. Keep save and truck recovery work with Local Codex.

## Checks and handoff

- Three offline launcher regression tests pass. Failed Claude JSON responses
  with process exit zero now fail or signal cooldown, never DONE.
- Existing recovery code passed the headless Rojo build, 160 offline tests,
  and require-cycle checks. One UI contract test and 40 type diagnostics
  remain. The source files are unchanged from that checked recovery patch.
- Trophy-bolt rewards are explicitly off pending QA. Incomplete Rivals and
  Restoration startup calls are parked to avoid missing dependency failures.
  The existing RestoreService remains the active restoration implementation.
- Manager instructions now use current quota evidence, transfer claimed work
  once, and flag repeated failures and missed slots. Prompt rules require the
  Windows wrapper to be inspected. The host wrapper itself is unverified.
- Local Codex should merge after checking Windows file claims, inspect the
  failed Claude session and run_lane.py, then verify one successful Codex
  source task and its report. Studio QA remains pending.
- Cloud claims released for integration. No Roblox release performed.
