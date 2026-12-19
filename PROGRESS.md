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

## Adaptive recovery follow-up
Done in Cloud — Cloud Codex releases tools/hermes/lane.py, tools/hermes/recovery.py,
tests/test_hermes_recovery.py, docs/MANAGER_PROMPT.md, docs/HERMES_LANES.md.
Implement persistent per-provider backoff and exclusive recovery probes.
The Windows-only scheduled wrapper still needs integration on its host.

Follow-up results — persistent SQLite recovery state now guards the repository
dispatcher. It serializes each provider's runs, increases failure backoff,
permits one recovery probe, holds timed-out/interrupted runs for cleanup,
and preserves availability of other provider queues.
Ten focused offline tests pass, covering quota persistence, repeated failures,
exclusive probes, provider independence, timeout hold across scheduler calls,
and stale results. git diff --check passes.
No game source changed in this follow-up, so the earlier game check results
still apply. The current Windows Hermes-chat scheduler bypasses this dispatcher.
Deployment remains pending host integration using the protocol in MANAGER_PROMPT
and HERMES_LANES. PR #1 carries this follow-up. No live provider calls made.

## Release repair
Done — Cloud Codex releases docs/tickets/MANAGER_READY.md,
docs/CODEX_DEV_PROMPT.md, the startup list, GarageCustomizationService,
TrophyCosmeticService, RivalsService, RestorationService, Customizations.client,
ChainHintsUi.client, and docs/drafts/release-recovery. This branch owns the
offline repair. Windows should continue unrelated unclaimed work until integration.

Release repair results — 380 sources compile, zero require cycles, zero new
type diagnostics, all 161 offline tests pass. All ten Python recovery tests pass.
Pinned StyLua and Rojo pass locally. GitHub lint-and-build on 8ef2c34 passes,
including Selene, remote audit and economy audit. Recovery tests now run in CI.
Incomplete duplicate prototypes are preserved outside src and remain unfinished.
Working paint, adjacency arrows and WeeklyBoardService stay in the game.
Latest Codex report and queue now reflect the verified source instead of the
obsolete Vector3 blocker. No save/truck recovery implementation changed.
Windows scheduler integration, live provider availability and Studio remain
unverified from Cloud. Claims released for integration.

## Usage verification
Done — Cloud Codex releases .github/workflows/check.yml and
docs/tickets/MANAGER_READY.md for duplicate CI cleanup and stale integration
wording. Main a22fc55 passes both GitHub jobs. No newer host report is synced.
Current worker health and provider billing remain inaccessible from Cloud.

Validated workflow YAML and event filters. CI runs once per PR update and
again on main integration. Feature-branch pushes alone no longer start a
second copy of PR CI. Queue marks PR #1 integrated and keeps independent
X1 and tuning work eligible while Windows host repair is blocked.
No new AI provider calls or gameplay tests run during this config-only audit.
