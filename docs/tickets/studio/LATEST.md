# Studio QA Report 2026-12-28T00:41Z

- **Scheduled run:** 2026-12-27 18:40 CST.
- **Main reviewed:** `aaf070c1c48c9710f0dc9dda39c31063933bc4c4`, confirmed on `origin/main`. No commits under `src/`, `tests/`, or `assets/` since the previous report's baseline (`825d08f90861675fbf20d2797e001619833c15de`).
- **Studio build:** Not verified. Read-only discovery found place `104536036654705` in Edit mode. The shared Rojo checkout still has uncommitted changes in `FxPlayer`, `PassUi`, `SeasonPassUi`, `WorldArt`, and `test_ui_contracts`; it was not used as a clean `main` QA target. No lock was taken and no Play session started.

## Checks

No gameplay checks attempted; the existing Studio QA queue is unchanged.

## Failures for lanes

None observed; no checks ran.

## Suggested next checks

Once Studio can be verified against a clean, committed gameplay build, run DevQA first. Then verify X70 (cash deducted and vehicle appears after purchase), X71 (paint selection and vehicle finish persist on reopen), and X80 (adjacency arrows clear when a part moves out of range). Device layout checks still require real viewport evidence.
