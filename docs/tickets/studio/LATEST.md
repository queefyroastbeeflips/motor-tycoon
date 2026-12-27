# Studio QA Report 2026-12-27T18:40Z

- **Scheduled run:** 2026-12-27 12:40 CST.
- **Main reviewed:** `48db96b35a07590cd3f74218c172234b0f17716e`. No commits under `src/`, `tests/`, or `assets/` since the previous QA report.
- **Studio build:** Not verified against main. Rojo was running on port 34880, but the shared checkout had uncommitted edits in four client scripts and one test file. Studio was left in Edit; no lock was taken and no Play session ran.

## Checks

No gameplay checks attempted. The existing Studio QA queue is unchanged.

## Failures for lanes

None observed; no checks ran.

## Suggested next checks

Confirm Studio is synced to a clean, committed gameplay build and run DevQA first. Then verify X70 (cash deducted and vehicle appears after purchase), X71 (paint selection and vehicle finish persist on reopen), and X80 (adjacency arrows clear when a part moves out of range). Device layout checks still require real viewport evidence.
