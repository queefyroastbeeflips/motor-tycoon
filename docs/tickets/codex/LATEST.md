# Codex recovery report

Cloud recovery branch codex/hermes-recovery. Game source checked at 8ef2c34.

## Verified

- 380 Luau sources compile, zero require cycles and zero new type diagnostics.
- All 161 offline Luau tests pass, including UI contracts and road connectivity.
- Ten focused Python recovery checks pass.
- Pinned StyLua and headless Rojo build pass locally.
- GitHub lint-and-build passes, including pinned Selene, remote audit and economy audit.
- Parts catalog and contract completion repaired. Working paint, adjacency and
  weekly leaderboard paths retained. Broken duplicate prototypes preserved under
  docs/drafts/release-recovery outside the game build.
- Queue assigns CI repair to one owner. Old X2 Vector3 blocker is resolved.

## Remaining host work

The Windows-only Hermes run_lane.py is inaccessible from Cloud. Integrate the
Recovery.claim/finish protocol documented in MANAGER_PROMPT and HERMES_LANES.
Verify one failed-provider backoff and one successful available-provider task
with a source commit and actual checks. Resume eligible work with current quota
evidence. Preserve stopped workers' partial diffs before transferring claims.

Studio first-spawn, sale, purchase, paint, adjacency and weekly board checks remain
pending. Trophy cosmetic awards, nameplates, rival trucks and the duplicate
restoration project drafts remain unfinished. Trophy-bolt rewards are gated off.
Save and truck recovery changes remain with Local Codex.

## Next

Integrate the repair after checking Windows claims, finish host recovery wiring,
then continue X1 footprint checks and the highest-priority driving/map work in
MANAGER_READY. Every new report must describe actual current source changes.
