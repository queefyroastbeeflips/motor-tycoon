# Studio QA Report 2026-12-28T21:40Z

- **Scheduled run:** 2026-12-28 15:40 CST.
- **Main reviewed:** `1246a240d539ceb277cee53a7d423409053537d9`. No commits under `src/`, `tests/`, or `assets/` since the previous QA report or the last gameplay baseline (`2fcf8033`).
- **Studio build:** Not checked. No lock was taken and no Play session was started.

## Checks

No gameplay checks attempted. Per the skip rule: no player-facing changes since the last QA report (last src/tests/assets commit is `2fcf8033`, G175, 2026-12-25). The Studio QA queue is unchanged.

**Still pending:** C149 (`DataService.get()` returns nil throughout Play) has not been merged. All Studio checks are deferred until C149 is fixed and a new src commit lands.

## Failures for lanes

None newly observed. The Claude lane's existing C149 task is still open; `DataService.luau` has not changed since that failure was recorded.

## Suggested next checks

Once Claude merges C149 (DataService session-load fix):
1. Run `game.ServerStorage.DevQA:Invoke()` in Studio Command Bar (server context) — expect 17/17 PASS.
2. Confirm `DataService.get(Players:GetPlayers()[1])` returns non-nil within 30s of Play start.
3. Run the save/rejoin round trip: Play, earn cash, buy something, stop, Play again, confirm cash and vehicles persisted.
4. Test a fresh profile via `ServerStorage.FreshProfile` attribute.
5. Verify X70 (first purchase: cash deducted, vehicle in owned list), X71 (paint persists on reopen), X80 (no stale adjacency arrows after move).

## Needs screen control

Mobile layout checks (G55, G66, G90–G91, G141–G148, G157–G164 `360x640` / `640x360` pixel verification) require real viewport evidence — list for Parker's next screen-control session.

