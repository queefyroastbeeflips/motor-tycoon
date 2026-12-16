# Decisions Log

Confirmed decisions vs. open questions. Update with dates as things change.

## Confirmed (2026-11-30)

- Platform: Roblox. Code in Luau, synced from files with Rojo, version-controlled in git.
- Game servers are hosted by Roblox. No self-hosting.
- Core loop: Explore → Salvage → Haul → Process → Sell → Expand.
- Server-authoritative state; clients never send amounts or ownership claims.
- Bulk inventory tracked as numbers on the server; limited physical representations.
- MVP before world: see docs/MVP_PLAN.md.

## Proposals (not yet confirmed)

- Replace the draft DataService with ProfileStore once the schema settles.
- Vehicle physics approach (client network ownership vs server-validated) pending prototype.

## Open

See section 20 of MASTER_PLAN.md (name, map, prices, monetization, team, schedule).

## 2026-12-04 (owner)
Light pay-to-win, a rare paid currency (Gold Bolts), season pass, rolls with shown odds, and an auction house where
almost everything trades for coins. Details: DESIGN/ROLLS_AUCTION_PREMIUM.md. Plan first, then build behind flags.

- 2026-12-15 (management, owner wants no blocking): retention = A+C; moderation = Roblox built-in report + in-game mute/block, server-log reports, blocks hide tag. Owner may veto.

- 2026-12-15 (owner): game must not be too easy. Bring truck gets a cost, cooldown and range limits. Guidance beams and arrows become optional (default off or hints only). Prefer discovery: radio clues, bulletin board, wreck stories, rope risk, town reputation. Keep it unique.
- 2026-12-15 (claude, owner may veto): C72 guidance beam is an opt-in toggle, default off, because discovery-first was requested and Settings has only toggle and slider kinds.

- 2026-12-15 (management, owner may veto): schema 16 to 17 bump for vehicle wear approved; migrate and DevQA round trip required.
2026-12-15 (manager, owner may veto): cosmetics (C94) are earned through play only, with no paid path and no randomness, because the owner wants no pay to win and docs/DESIGN/MONETIZATION.md is cosmetic-first.
2026-12-15 (manager, owner may veto): Good Samaritan rescue reward (C91) is paid by the world, not by players, because GAME_BIBLE says never pay from players.
2026-12-17 (claude, owner may veto): Season pass tier 5 coin multiplier 50 to 40 because the Season 1 sim put it at 25.6 percent of weekly income, above the 25 percent runaway line; now 20.5 percent.
2026-12-17 (claude, owner may veto): flag yardCrew stays OFF because at the sim's income the book wages cost 71 percent (tier 3), 398 percent (tier 4) and 2013 percent (tier 5) of tier income, and crew output is not modelled; wages need a re-tune once the Studio crew jobs exist.
2026-12-17 (claude, owner may veto) FLAG REVIEW C125: switched NOTHING on. Every Season 1 flag (seasonPass, storyQuests, legacyStars, legendContract, yardCrew, skillRanks, dustbowl, cosmeticTrack, legendQuest, timeTrials, serverHealth, vehicleWear) has offline tests but no Studio or phone run, and the screens are untested in a real client; none may ship on from tests alone. Closest to ready, turn on first after one Studio session: skillRanks, seasonPass (free track only), serverHealth (clamps only). Keep off with reason: yardCrew (wages too high, C117), legendContract (no wreck model), storyQuests (nothing starts quests), dustbowl and frontier (map not open), telemetry/moveGuard/walletJump (moveGuard and walletJump already on in Studio sessions only). Flag table with defaults: docs/LAUNCH_KIT/PATCH_NOTES_NEXT.md.
2026-12-17 (claude, owner may veto) C128: YardCrew wages T3/T4/T5 now 500/250/120 per crew per 10 min so wages are about 24% of income at every tier (sim). Supersedes the C117 note. Flag stays off until a Studio run.
