# Play-test session: QA 55 to 78 (planner, 2026-12-04)

Parker agreed on 2026-12-04: **no new features until this is run.** Bug fixes found here are fine.
The steps are in docs/QA_CHECKLIST.md; this file only gives the order, so each setup is done once.
Follow docs/STUDIO_LOCK.md. Do not publish.

## Setup
Command bar, **Server** view, after pressing Play:

    local S = game.ServerStorage
    local p = game.Players:GetPlayers()[1]

| Need | Command |
|---|---|
| Money, tier | `S.DevVehicles:Fire(p, "money", 20000)`, `S.DevVehicles:Fire(p, "tier", 2)` |
| Materials | `S.DevGrant:Fire(p, "MixedScrap", 200)` |
| Truck | `S.DevSpawnPickup:Fire(p)` |
| Load / unload | `S.DevCargo:Fire(p, "load")`, `S.DevCargo:Fire(p, "unload")` |
| Place a machine | `S.DevChain:Fire(p, "place", "SortingConveyor", 0, 0, 0)` |
| Bundle crates | `S.DevBundle:Fire(p, "deliver", "SteelBundle", 6)`, `S.DevBundle:Fire(p, "timeout", 5)` |
| Parts on | `S.DevFlag:Fire("partRarity", true)`, `S.DevFlag:Fire("physicalParts", true)` |
| Sprint, permissions, friends | `S.DevFlag:Fire("sprint", true)`, `"plotAccess"`, `"friendsBonus"` |
| Recipes (QA 81, 82) | `S.DevFlag:Fire("recipes", true)`, `S.DevRecipe:Fire(p, "BigBed")` |

Flags reset every Play, so switch them on again. These commands skip the real prompts: where a step is about a
prompt or button, press it for real.

## Order
| Block | Players | Steps | What it covers |
|---|---|---|---|
| A | 1 | 55, 56 | one job per machine, chains |
| B | 1 | 60, 61, 62, 64, 65 | loaded truck: unload, sell, use in place, HUD, crates |
| C | 1, stop and start | 57, 63 | truck load survives restart and rejoin |
| D | 1 | 69 | yard teleports from the seat |
| E | 1, parts on | 66, 67, 68 | Shredder |
| F | 1, parts and towing on | 73, 74, 75 | Car Crusher |
| G | 1, sprint on | 70, 71 | sprint and carry speed |
| H | Test tab, 2 players | 58, 76, 77, 78 | convoy leaver, block, trust, rejoin |
| I | phone emulator | 72, 78 | RUN button and permissions panel layout |

Do C and H first if time is short: they touch saves and other players, where a bug costs most.

## Known limits of a local test
- 59 (friends sell for more) needs two real accounts that are Roblox friends. Studio test players are not. Leave it
  unticked and say so.
- C and 68 and 78 need a profile that really saves (the TEST place with API access), not the in-memory one.
- The save format is now v6, so also repeat the Gate 1 rejoin checks (QA 32 to 38).
- Q40 (Shift and shift lock): note how it feels during G.

## Report
In HANDOFF: each step passed, failed (with what you saw) or not run. Do not tick a step driven only by a hook when
the step is about the prompt.
