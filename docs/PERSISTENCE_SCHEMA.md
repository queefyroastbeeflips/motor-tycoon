# Persistence Schema (draft, 2026-11-30)

DataStore: `PlayerData_v1`, key `Player_<UserId>`. Record wrapper:

```
{ data = PlayerData, lockJobId = string?, lockTime = number }
```

## PlayerData v1 (see src/shared/Types.luau)

| Field | Type | Notes |
|-------|------|-------|
| schemaVersion | number | bump on change, add migration |
| money | number | server-written only |
| inventory | map string->number | materials, plus `machine_<id>` counts |
| unlocks | map string->bool | `owned_<id>`, `tier_N` |
| discoveries | map string->bool | permanent personal finds |
| stats | table | counters |
| plot | table | v2: { placed = { {machineId, cx, cz, rot} } }; cx/cz are 0-indexed min-corner cells on a 12x12 grid of 4-stud cells |
| pendingJobs | list | machine jobs {output, qty, finishAt}; delivered when finishAt passes while the player is online |

## Planned additions

- vehicles: list of owned vehicles with condition and upgrades
- yard: grid placements (machine id, cell, rotation), versioned
- permissions: per-yard roles (Owner, Trusted, Employee, Visitor)
- transactions: ids of applied trades for idempotency

## Rules

1. Load failure or foreign lock means the player is kicked with a retry message. Defaults are never written back.
2. Session lock via UpdateAsync with a 10-minute stale timeout.
3. Autosave every 60s when dirty, save on leave, BindToClose in live servers.
4. Trades (later) apply in one UpdateAsync-style step per player with a shared transaction id; a MemoryStore or MessagingService handshake is needed for cross-server, so MVP restricts trades to same-server.
5. Prefer swapping to ProfileStore before launch. The draft here shows the shape but ProfileStore is battle-tested.

## Known gaps

- Draft code has not been run against a real DataStore.
- Jobs only complete while the player is in a server; offline time counts via finishAt but delivery waits for rejoin.
- Locked-out players get kicked rather than queued.
- No backup/versioned snapshots yet.

## v6 (2026-12-04, V2-8)

`permissions = { allow = {userId}, deny = {userId} }`, at most 50 each. Older saves get two empty lists.

## v7 (2026-12-04, V2-9)

`plot.pieces = { number }`, at most 400. One building piece per number: piece code, cell x, cell z, level and turn packed
together (`Config/Build.encode` / `decode`). A number the game does not know is kept and not built. Older saves get an
empty list. 400 pieces are about 3 KB as JSON.

## v8 (2026-12-04, V2-9)

`plot.pieceParts = { [piece number as text] = PartEntry }`: the car part inside a window, door or garage door. Taking the
piece down moves the entry to the Parts Stash (or lost and found). Older saves get an empty table.

## v13 (2026-12-05, auction house)

`listings = { { i, kind = "part" | "item", e = entry, price, at } }` (escrow, at most 8) and `auctionDue`. Traded
entries carry `h`, their last 10 sales, and parts get an id `u`. Older saves get an empty list and 0.

## v14 (2026-12-08, pinned goal and settings)

`pinnedGoal: string?`: the shop item id the player pinned (LAUNCH_SPECS L7); cleared when bought, ignored when it is
no longer valid. `settings = { [key] = value }`: only the settings the player changed (Config/Settings, LAUNCH_SPECS
L4); missing keys use the defaults. Older saves get no pin and an empty table.
