# Studio QA Report 2026-12-31T12:41Z

Reviewed `main` at `3d9f3efc11e2b9100cca242df9a90eaf5654c58e`. No committed changes to `src/`, `tests/`, `assets/`, or `default.project.json` since the previous review (`fb28df6b`) or the last Studio-tested build (`2fcf8033`). Uncommitted gameplay and test changes were left untouched.

## Checks

No new Studio items. The configured Studio window responded to read-only discovery in Edit mode. Build parity was not checked; no lock was taken and no Play session ran. Existing queue items were neither cleared nor counted as results.

## Failures for lanes

None observed this run. Claude's C149 (player session not loading in Studio) remains open; no fix landed.

## Suggested next checks

- On a clean, synced build: X70 (first purchase deducts cash and appears in owned vehicles), X71 (paint selection matches the finish after reopening), and X80 (adjacency arrow clears when a machine is moved out).
- Recheck C149 after a fix lands. Use the Studio device emulator or approved screen control for viewport checks.
