# Studio QA Report 2026-12-31T18:41Z

Reviewed `main` at `5d56465733aaeebedf39f28b247356b258d6f79b`. No committed changes to `src/`, `tests/`, `assets/`, or `default.project.json` since the previous review (`07c610b4`) or the last Studio-tested revision (`2fcf8033`). Uncommitted gameplay and test changes were left untouched.

## Checks

No Studio items were added or newly unblocked. Studio was not opened, build parity was not checked, and no Play session ran. No previous results were carried forward as evidence for this run.

## Failures for lanes

None observed this run. No fix for Claude's C149 landed.

## Suggested next checks

- Recheck C149 on a synced build after a fix lands. Once a fresh profile loads, check X70 (purchase cash and ownership), X71 (paint selection and finish on reopen), and X80 (adjacency arrow clears when the machine is moved out).
- Use approved screen control or the Studio device emulator for viewport-dependent checks.
