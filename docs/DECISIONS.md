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
