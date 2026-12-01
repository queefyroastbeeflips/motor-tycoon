# Exploration, Secrets, and Events (proposal, 2026-11-30)

## Discovery rules

- Personal discoveries (collectibles, secret finds, clue progress) are stored per player and are permanent. No other player can consume or erase them.
- Shared events are temporary and optional.
- Ordinary salvage respawns on timers.

Implementation: each discovery has a string id in `PlayerData.discoveries`. The server grants it on a validated interaction and the client only shows the personal state. Physical objects are visible to all, but a "found" flag is per player.

## Launch clue chains (3)

### Chain 1: The Barn Find (Pine Ridge)
1. Westfield Old Collector gives an old photograph (reward for first Pine Ridge visit).
2. Photograph shows a red barn with a distinctive water tower; player must match it to a Pine Ridge location.
3. Barn is locked. A rusty key is in the abandoned garage cluster nearby.
4. Unlock reveals a classic car (rare vehicle, personal permanent unlock).
Reward: classic car to restore, sell, or keep.

### Chain 2: The Locked Depot (Ironworks)
1. A manual in a scrapyard office has a handwritten depot code.
2. Code opens the depot gate near the back docks.
3. Forgotten vintage tow truck inside.
Reward: vintage tow truck.

### Chain 3: Dave's Workshop (Westfield)
1. Dave's Garage owner hints about a basement.
2. Three blueprint pages hidden around Westfield.
3. Collected pages unlock the underground workshop door.
Reward: machine blueprint (cosmetic variant plus small bonus, not income-critical).

## Events (launch set)

| Event | Window | Cooldown | Notes |
|-------|--------|----------|-------|
| Abandoned Convoy | 20 min | 40 min | Several vehicles on a Pine Ridge road, shared salvage, fair split |
| Cargo Spill | 10 min | 25 min | Crates at Ironworks gate, quick haul reward |
| Traveling Merchant | 15 min | 50 min | Rare stock rotates, appears in a hinted location |

Rules: telegraphed by a readable clue, optional, rewards fair for latecomers, no player assets harmed, one active event per type per server. Configs are in `src/shared/Config/Events.luau`.

## Implementation notes

- EventService (not written yet) runs a scheduler per server using the cooldowns, picks a spawn anchor Part tagged `EventAnchor_<EventId>`, announces the clue, spawns content, cleans up on expiry.
- Server clocks are independent, so events differ per server. That is fine.
