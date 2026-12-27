# Studio QA Report 2026-12-27T09:40Z

- **Run:** 2026-12-27 03:40 CST.
- **Main checked:** `ad262e59a7b4e828c5942cc3389ba040fde44212`. No commits under `src/`, `tests/`, or `assets/` since `2fcf8033f5451bb485925bcf7fd7e00badc3b7e4` (G175, 2026-12-25T17:17Z). Uncommitted working-tree edits (FxPlayer.luau, PassUi.client.luau, SeasonPassUi.client.luau, WorldArt.client.luau, test_ui_contracts.luau) are not part of a build and were not checked.
- **Studio:** No Play session. Lock not taken. Skipped per "Skip when nothing changed" rule.

## Checks

No Studio items for a new build. Unchanged-build skip: 0 verified, 0 failed, 0 attempted.

The queued Studio QA items (X70, X71, X80, Gemini G55–G88 UI checks) remain pending from Dec 23–24 Gemini work. They will be attempted on the next run after a src/tests/assets commit lands.

## Failures for lanes

None this run.

## Suggested next checks

When a new gameplay build lands (committed src/tests/assets change), run DevQA first, then work through the queued items in MANAGER_READY.md ## Studio QA in order:
1. X70 — first purchase cash deduction + vehicle list
2. X71 — paint selection UI sync on reopen
3. X80 — adjacent placement no stale arrows
4. Startup audio preload triage (uiClick/toggle/celebrate/impact warnings)
5. Season 1 Badges + GaragePanel at 360x640/640x360/1920x1080

Use screen control or the Studio device emulator for size checks; source inspection does not count as viewport evidence. The 5 uncommitted client files (FxPlayer, PassUi, SeasonPassUi, WorldArt, test_ui_contracts) should be committed or stashed before the next QA run so their state is captured in the build hash.
