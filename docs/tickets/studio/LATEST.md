# Studio QA Report 2026-12-30T18:41Z

- **Scheduled run:** 2026-12-30 12:40 CST.
- **Main reviewed:** `2a71f3a0`. No committed gameplay, test, asset, or Rojo project changes since the prior review (`3db8d9d8`) or the last Studio-tested gameplay revision (`2fcf8033`).
- **Studio build:** The expected place was listed in Edit mode. Build parity was not verified; the shared checkout still contains uncommitted client and test changes. No lock taken or Play session started.

## Checks

No new Studio items. No checks run; existing queue entries were preserved.

## Failures for lanes

None newly observed. C149 remains open from the prior Studio save/rejoin failure (`DataService.get()` returned nil); no fix landed and it was not retested.

## Suggested next checks

- On a clean, synced build, verify the queued first-purchase (X70), paint (X71), and machine-adjacency (X80) flows.
- After C149 lands, check that a fresh profile loads and retains earned cash and a vehicle purchase across Stop and Play in Studio's test store. Actual server shutdown and real client rejoin require a separately verified private test universe.
- Use the Studio device emulator or approved screen control for phone layout checks; MCP viewport readings cannot establish phone clearance.
