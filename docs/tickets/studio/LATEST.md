# Studio QA Report 2026-12-27T21:40Z

- **Scheduled run:** 2026-12-27 15:40 CST.
- **Main reviewed:** `825d08f90861675fbf20d2797e001619833c15de`. No commits under `src/`, `tests/`, or `assets/` since the previous QA report's baseline (`48db96b35a07590cd3f74218c172234b0f17716e`).
- **Studio build:** Not checked. The shared Rojo source checkout still has uncommitted edits in `FxPlayer`, `PassUi`, `SeasonPassUi`, `WorldArt`, and `test_ui_contracts`. A Play session from that checkout would not verify committed `main`. No lock was taken and Studio was not opened or changed.

## Checks

No gameplay checks attempted; the existing Studio QA queue is unchanged.

## Failures for lanes

None observed; no checks ran.

## Suggested next checks

Once Studio can be verified against a clean, committed gameplay build, run DevQA first. Then verify X70 (cash deducted and vehicle appears after purchase), X71 (paint selection and vehicle finish persist on reopen), and X80 (adjacency arrows clear when a part moves out of range). Device layout checks still require real viewport evidence.
