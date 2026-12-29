# Studio QA Report 2026-12-29T06:41Z

- **Scheduled run:** 2026-12-29 00:40 CST.
- **Main reviewed:** `9c82000e8ce621215290d7cf556a112c7c16a43c`. No commits under `src/`, `tests/`, or `assets/` since the previous QA report. Latest gameplay commit remains `2fcf8033` (G175). Uncommitted changes in the shared checkout were excluded.
- **Studio build:** Not checked. No lock was taken and no Play session was started.

## Checks

No player-facing changes since the last QA report. No checks attempted; the Studio QA queue was left unchanged.

## Failures for lanes

None newly observed. The existing Claude lane blocker, C149 (`DataService.get()` stayed nil during Play), has no subsequent `DataService.luau` commit on main.

## Suggested next checks

After C149 lands, confirm Studio is synced to main. Invoke `game.ServerStorage.DevQA:Invoke()` in server Play, confirm the player profile loads, then run the Studio test-store save/rejoin and fresh-profile checks. Follow with X70 (purchase deducts cash and adds the vehicle), X71 (paint matches when the panel reopens), and X80 (adjacency arrows clear after a move).

## Needs screen control

Verify queued mobile panel layouts at `360x640` and `640x360` with the device emulator; script-only viewport evidence does not verify layout.
