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

- **Studio startup audio asset triage (30 min; when quota resumes):** confirm the four rejected sound IDs listed in `docs/tickets/studio/LATEST.md` are usable Audio assets or recommend valid, explicitly licensed replacements. Record type/access evidence; no upload or spend. Coordinate ownership before editing `src/shared/Config/Audio.luau`; completion requires a Studio rerun with no type errors and the four cues checked.

## Studio QA

Record each result with the Studio build and lock. Integrated recovery (`9ad0fe1`, `8ef2c34`):


- **First sale — Codex:** With a fresh profile, salvage and load one part, sell it at the yard, and verify the server credits cash once and the HUD updates the goal.
- **First purchase — Codex:** Buy one affordable garage vehicle with earned cash; verify cash is deducted once and the vehicle appears in the owned list.
- **Paint selection — Codex:** Open the launcher’s garage customization panel for an owned vehicle, select an available paint, and verify selection and vehicle finish agree after reopening the panel.
- **Adjacency arrows — Claude:** Open yard placement, move an output into and out of a valid adjacent input, and verify the direction indicators track each placement without leaving stale arrows.
- **Weekly earnings — Codex:** Inspect the weekly earnings display, make a qualifying sale, and verify the displayed value follows the server total when the display refreshes.
