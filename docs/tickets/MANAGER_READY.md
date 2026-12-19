# Manager-ready tickets

Read the current worker health and BOARD before assigning work. Each ticket has
one owner. A transfer preserves its ID, partial diff and checks and releases
the previous claim only after its process has stopped.

## Claude

Paused while subscription usage is unavailable. Restoration projects, rival
trucks, nameplates, trophy cosmetics and duplicate client drafts remain
unfinished. Sources are preserved in docs/drafts/release-recovery. They need
working APIs, gameplay hooks and offline checks before returning to src.
Do not claim CI repair files concurrently with Codex.

## Codex

1. **RECOVERY-1 — Windows host guard integration only.** PR #1 is already
   merged at a22fc55 and both GitHub jobs pass, including all 161 offline
   game tests and ten recovery tests. Read its current source. Integrate
   Recovery.claim/finish into the Windows-only run_lane.py after checking
   host claims. Verify a failed provider backs off while another can run.
   Report actual host script changes and probe results. Cloud cannot verify
   this host task. Preserve partial work and select another task if blocked.
2. **X1 — independent launch-footprint assertions.** This test-only scope
   can proceed while host integration is blocked. Compare actual regional
   counts with ECONOMY_CHECK targets in tests/test_spawn_footprint.luau.
   Claim that test and report exact mapping.
3. **Driving feel — config polish.** Claim the tuning config and improve
   the highest-priority issue recorded in MAP_STATUS. Reuse existing
   vehicle tuning checks and queue a specific Studio drive test.

Check the latest CI SHA before scheduling any repair or repeating a suite.
A check already passing on unchanged source needs no additional worker run.
Do not duplicate the merged repair or report a completed check as new work.

X2/X11 road connectivity was completed through C90. The numeric Vector3
mock and test_road_connectivity already exist. Reproduce a current failure
before reopening that task. A stale report cannot block the queue.

## Gemini

Asset tasks remain parked until usage returns and a successful probe confirms
availability. Keep model and texture tasks scoped to the asset lane.

## Studio QA

Read the latest Studio report and current lock. Recover a stale lock only after
confirming its process stopped. Verify first spawn, first sale, first purchase,
paint selection, adjacency arrows and the weekly earnings display on the
integrated repair build. Record each actual result with the tested SHA.
