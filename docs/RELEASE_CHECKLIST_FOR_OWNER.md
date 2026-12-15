# Release checklist for the owner

Plain list. Written by the Claude lane 2026-12-15. Nothing here has been done for you: I never publish.

## 1. Before you publish
- [ ] `git pull`, then `python tools/run_tests.py --require-types` and `stylua --check src` pass on `main`. CI on the latest main commit is green.
- [ ] Open `src/server/Flags.luau` and read the list once. Flags you switched on today: `moderation`, `retention`, `recallFee`, `townRep`, `wreckStories`, `radioClues`, `ropeStrain`.
- [ ] Flags that must stay OFF for this release unless you decide otherwise: `trading`, `auction`, `moveGuard`, `walletJump`, `weeklyRescue`, `weeklyHaul`, `winchTiers`, `frontier`.
- [ ] `tradingKill` is false (trading and auction are already off; the kill switch is only for later).
- [ ] Tuning numbers you may want to look at: Bring truck fee (`Config/TruckHelp`: 25 + 10 per 100 studs, max 400, 120 s cooldown), storm rope strain (`Config/Winch.STRAIN_MULT`: rain 1.15, storm 1.3), come-back bonus (`Config/DailyRetention`: 3 days away, double pay).
- [ ] Studio checks queued in `docs/tickets/MANAGER_READY.md` under "Studio QA" were run (the new flags have not been tried in a live session yet).

## 2. Order to publish
1. Publish to a PRIVATE test place or a private copy first (never the live place as staging). Check the audience is private.
2. Join alone. Walk the first ten minutes: spawn, first wreck, first sale, first tow. Rejoin and check money and parts came back.
3. Join with a second account. Check two players in one server, then leave and rejoin.
4. Only then publish to the live place, in a quiet hour.

## 3. First hour after publishing (watch these)
- Output / server logs: lines starting `[Ledger]` (a flag line means money changed without the Ledger), `[Flags]`, and any red error from `DataService` (save failures).
- Players stuck at the first objective (check `docs/tickets/studio/LATEST.md` and what players say).
- Bring truck complaints (fee too high or truck never arriving).
- Cash climbing too fast: if players reach Tier 2 in the first hour, tell me and I will change numbers in Config.
- Do not edit data by hand and do not test migrations on live player records.

## 4. How to roll back
- Quick stop for one feature: set that flag to `false` in `src/server/Flags.luau`, commit, publish. Saves keep working because flags never change the save format. The one exception: if you later accept the C65 wear save, that will need a schema bump and a rollback note then.
- Stop all trading in one step: set `tradingKill = true` (turns off trading AND the auction house with a "switched off for now" message).
- Whole build: in Roblox Creator Hub open the place, Version History, and restore the previous published version. In Git, `git revert <commit>` for the bad change and push (no reset, no force-push).
- If saves look wrong: stop publishing, do not wipe stores, tell the lead. The server never overwrites a record with defaults after a failed read.
- Studio only (testing): flip a flag without publishing with the `DevFlag` BindableEvent in ServerStorage.

## 5. Decisions waiting on you
- Tier pacing (C14 option B or C17 v2). Flatbed buff. Whether blocks should be saved across sessions. Schema bump 16 to 17 for vehicle wear (C65). Whether winch cables can be paid for with salvage. Rare double pay on radio finds.
