# World Layout (proposal, 2026-11-30)

Status: PROPOSAL. Dimensions are starting targets to be adjusted after driving tests in Studio.

## Scale targets

- Whole launch map about 2.5 km x 2.5 km (roughly 9,000 x 9,000 studs at ~0.28 m/stud). Starter pickup top speed ~60 studs/s, so edge to edge is about 2.5 minutes of driving. Small enough to feel dense, big enough that the trailer matters.
- Westfield sits at the center-south, Ironworks to the northeast, Pine Ridge to the northwest. One loop highway ties them together; each region also has a dirt shortcut.

```
            N
   Pine Ridge ----- (forest highway) ----- Ironworks
       |  \                                   |
   dirt trails      Quarry road (future)      |
       |                                      |
       +------------- Westfield --------------+
                    (spawn, yards)
```

## Westfield Town (spawn region, ~600 x 600 studs)

- Main Street with Westfield Motors, Westfield Auto Parts, Miller's Hardware, County Trailer Sales, Westfield Fuel, Dave's Garage, Custom Works, Property Office.
- Player yards on the south edge, one short drive from spawn. Plot count equals server cap (16), arranged in a ring road so every plot is within 20 seconds of Main Street.
- Starter salvage field 150 studs from spawn: appliances, metal crates, a few loose wheels. First sale must be reachable on foot in under 2 minutes.
- Local Scrap Dealer at the field edge, so minutes 0-5 need no vehicle.

## Ironworks District (~900 x 700 studs)

- Gate road, two scrapyards (one open, one locked until tier 1), warehouse row with loading docks, Industrial Materials Buyer, equipment suppliers.
- Cargo Spill event anchor: the gate road.
- Wide roads for the flatbed and later semi.

## Pine Ridge (~1000 x 1000 studs)

- Forest highway, then branching dirt and mud trails. Narrow, so smaller vehicles stay useful.
- Barn finds, abandoned garage cluster, hidden merchant clearing, junkyard dealer.
- Abandoned Convoy event anchor: the long forest road.

## Road network rules

- Highways: 2 lanes, gentle curves, no sharp grades (trailer-safe).
- Dirt roads: lower grip, used for off-road rating to matter.
- Mud: small patches in Pine Ridge only. Never on the route to a shop.
- Every landmark must give a reason to stop: salvage, a shop, a clue, or an event anchor.

## Build order in Studio

1. Westfield starter field + scrap dealer + player yard plots (gray-box with Parts).
2. Test loop with 2 players.
3. Ironworks gate road + equipment shop.
4. Pine Ridge only after the loop is fun.

## Concrete layout, M1 (map lane, 2026-12-02)

Status: BUILT IN CODE, not yet verified in Studio (see docs/MAP_STATUS.md). This replaces the scale targets above for the first build: the launch map is 3000 x 3000 studs (x -1500..1500, z -500..2500), flat ground at y = 0. +X is east, +Z is north.

| Region | Centre (x, z) | Size (x by z) | Ground |
|---|---|---|---|
| Westfield | (0, -20) | 640 x 640 | light green grass |
| Ironworks | (900, 1300) | 900 x 700 | gray concrete |
| Pine Ridge | (-850, 1350) | 1000 x 1000 | dark green grass |

Roads (data in src/shared/Config/Roads.luau, 20 wide for highways, 14 for dirt):
- Main Street: one straight at z = -84 from x -320 to 320. North of the player yards (pads end at z -96), south of the hubs (z -55 to 22).
- Loop highway: east gate (320,-84) to the Ironworks south gate (780,1020), across the forest highway at z about 1350 into Pine Ridge, down the west side and back to the west gate (-320,-84). About 4,620 studs, sharpest turn 19 degrees.
- Dirt shortcuts: GateCutoff (Main Street east end to the Ironworks gate) and LoggersTrail (Main Street west end to Pine Ridge). Both cut across the inside of the loop.
- Mud (Config/Terrain) stays north of the hubs at x -157..105 and z 30..317 even at storm size, far from every road.
- Full loop with Main Street is about 5,260 studs, about 96 s at the 55 stud/s top speed.
