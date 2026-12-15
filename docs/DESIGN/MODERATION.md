# Moderation and reporting design (claude C20, 2026-12-15)
Design plus a pure rules module (`src/shared/Config/Moderation.luau`, tested by `tests/test_moderation.luau`). Nothing is wired in: no remote, flag or UI. Not verified in Studio.

## Roblox already provides (do not rebuild)
Text filtering, the in-experience Report Abuse menu, platform block and mute, and chat. We use those for anything free-form. The game has no custom chat, so there is no text for us to filter.

## What we add (game-specific only)
- A player report for game behaviour: reasons are a fixed list (scam, harassment, griefing, cheating, other). No free text, so nothing to filter or abuse.
- Server-side limits (`Moderation.canReport`): 30 s cooldown, 5 per hour, one report per target per day, no self reports, target must be a positive whole UserId.
- Auto-hide: 3 distinct reporters in a day hide the target's trade and auction offers pending review (`shouldHide`). Repeat reporters count once, so one person cannot hide someone alone. Hiding only hides; it never removes items or cash.
- In-game block list (max 50): blocked is mutual for trade requests and yard visits (`blocked`). The yard already has a per-yard "blocked" role in PermissionService; this is the player-level version and should reuse the same check.
- Reports go to the server log for the owner; nobody gets automatic punishment from reports alone.

## Rules the server must enforce when wired
1. Remote `ReportPlayer(targetUserId, reasonId)`: rate limit key, validate with `canReport`, store only ids and time. Never trust client for the reporter id.
2. Trade/auction start refuses when either side blocked the other (same message for both so a block is not revealed).
3. Hidden offers stay hidden until review or the 24 h window passes.
4. Off by default behind a new flag.

## Test hooks
Offline now: all rules above except the remote. Needs a Studio check once wired: report menu UI, a hidden offer actually missing from the auction list, block refusing a trade request.

## Open questions for the owner
Whether to rely only on Roblox's report tool and skip the in-game report; how reports reach you (log, Discord webhook); whether blocks should also hide a player's tag.
