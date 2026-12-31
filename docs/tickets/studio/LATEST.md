# Studio QA Report 2026-12-31T09:41Z

Reviewed `main` at `fb28df6b288effcf57c401aabcb61bc50d17e101`. No committed changes to `src/`, `tests/`, `assets/`, or `default.project.json` since the previous review (`c6b5f3e3`) or the last Studio-tested build (`2fcf8033`). Local gameplay and test edits were left untouched.

## Checks

No new Studio items. The Studio window responded to read-only MCP discovery in Edit mode; build parity was not checked, no Studio lock was taken, and no Play session ran. Existing queue entries remain open and were not counted as results this run.

## Failures for lanes

No new failures observed. C149 remains open; no fix landed since the previous report.

## Suggested next checks

- On a clean, synced build, check X70 (cash deducted and first purchase in owned list), X71 (paint selection and finish agree after reopening), and X80 (adjacency arrow clears when a machine is moved out).
- Recheck C149 after a fix lands. Use the Studio device emulator or approved screen control for viewport checks.
