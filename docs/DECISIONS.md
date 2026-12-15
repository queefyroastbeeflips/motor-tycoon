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
