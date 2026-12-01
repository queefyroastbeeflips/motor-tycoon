# MOTOR TYCOON

Roblox multiplayer vehicle recovery, salvage, processing, and restoration sandbox.
Explore → Salvage → Haul → Process → Sell → Expand.

Full design: [docs/MASTER_PLAN.md](docs/MASTER_PLAN.md)
MVP breakdown: [docs/MVP_PLAN.md](docs/MVP_PLAN.md)
World: [docs/WORLD_LAYOUT.md](docs/WORLD_LAYOUT.md) · Economy: [docs/ECONOMY.md](docs/ECONOMY.md) · Exploration/events: [docs/EXPLORATION_AND_EVENTS.md](docs/EXPLORATION_AND_EVENTS.md) · Persistence: [docs/PERSISTENCE_SCHEMA.md](docs/PERSISTENCE_SCHEMA.md)
Decisions: [docs/DECISIONS.md](docs/DECISIONS.md)

## Status

Early scaffold. The code in `src/` is a first draft and has **not** been run in Roblox Studio yet.

## Setup

Roblox hosts the game servers. Nothing here needs to run on a dedicated PC.
You need Roblox Studio (Windows or Mac) plus:

- [Rojo](https://rojo.space) to sync `src/` into Studio
- StyLua (format) and Selene (lint)

```
rojo build -o MotorTycoon.rbxl     # build a place file
rojo serve                         # live-sync into Studio (install the Rojo plugin)
stylua src
selene src
```

## Layout

```
src/shared   ReplicatedStorage.Shared   types, config catalogs
src/server   ServerScriptService.Server services (data, economy, salvage)
src/client   StarterPlayerScripts.Client input and UI
docs/        master plan, MVP plan, decisions
```
