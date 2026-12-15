# First week after launch (planner, 2026-12-02). Only starts after the soft-launch gates in docs/LAUNCH.md Phase 3 pass.
Day 0: launch. Watch the Creator Dashboard live: concurrent players, session length, and the onboarding funnel events. Stay in Discord.
Day 1: read save_failed and any cash flags. Zero unexplained wallet jumps is the gate. If there is a duplication bug, turn the feature off before anything else: set `tradingKill = true` in src/server/Flags.luau for trading and the auction, or the feature's own flag for the rest. Log lines to read: `[Ledger] FLAG`, `[MoveGuard]` (flags `moveGuard`, `walletJump`) and `[Telemetry]` (flag `telemetry`). All are log only.
Day 2 to 3: read funnel drop-offs (join, first strip, first sale, first purchase, first contract). The step with the biggest drop is the next fix. Do not add content yet.
Day 4: hotfix week. One small balance fix at most.
Day 5: check D1 retention (target 30 percent or better), average session (target 20+ minutes), first-play bounce.
Day 6: prepare Saturday notes. Pick one headline feature with a real clip.
Day 7 (Saturday 2 PM Central): first weekly update plus Scrap Rush. Post patch notes with an Economy section.
Decide at the end of the week: ads yes or no (only if D1 and D7 look healthy), and which one feature gets built next from the player requests.
Burnout rule: if you worked 6 days in a row, take the 7th off. The weekly slot is small on purpose.

## Automatic checks
.github/workflows/check.yml runs StyLua, Selene, a Rojo build, a rate-limit check on every OnServerEvent file and a no-money-outside-the-Ledger check on every push. Not yet seen running on GitHub (the planner could only run Rojo and StyLua locally: both pass, StyLua flags src/server/init.server.luau formatting; Selene needs network to download its Roblox definitions).
