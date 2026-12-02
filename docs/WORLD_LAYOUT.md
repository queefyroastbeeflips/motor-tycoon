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

## Concrete layout, M3 (Ironworks, code written, not yet seen in Studio)
All streets are straight, asphalt, built from Config/Roads:
- GateFeeder (14 wide): leaves the loop highway at the gate checkpoint (780,1020) and runs to (880,1050).
- IronworksAvenue (16): x 880, z 1050 to 1420. An arch with the "IRONWORKS DISTRICT" sign spans it at z 1066, the gate house stands beside the feeder at (809,1048).
- FoundryRoad (12): z 1180, x 880 to 1130, between the two scrapyards (4 studs clear of each fence), ends at the foundry.
- DockRoad (14): z 1420, x 640 to 1300, with the warehouse row on its north side. DockConnector (14) runs from the loop highway at about (568,1292) down to the road's west end through three gentle bends, (564,1370), (578,1404), (606,1420), so the district is a loop and not a dead end. (DockRoad now starts at x 640; the first version had a square 90 degree join that the test truck could not take.)
Buildings (all Atomic Models under Map.Buildings, attribute Region = "Ironworks"):
- Scrapyard OPEN x 896..996, z 1090..1170: fenced, 30 wide gate gap on the avenue side, crushed car stacks, two scrap heaps, crane, site shed.
- Scrapyard LOCKED x 896..996, z 1190..1270: fully fenced, gate part "LockedGate" with attribute RequiresTier = 1 (also on the model). The planner's wave notes call the second scrapyard tier 3, see Q6.
- Six warehouses centered at x 670, 770, 900, 1000, 1100 and 1200, 90 wide and 64 deep (z 1440..1504), three roller doors each, a raised loading dock (z 1432..1440, 5 studs off the dock road so a truck can swing wide) with bumpers and a "WAREHOUSE n" sign. The gate arch pillars sit at x 856 and 904.
- Container yard x 1054..1114, z 1337..1367 (18 containers, some stacked two high).
- Foundry x 1145..1285, z 1140..1250: glowing furnace openings on the west face, two smokestacks with a slow smoke emitter each.
- Industrial Materials Buyer office x 813..853, z 1310..1340 (a facade for the buyer shop the build lane adds later; no hub exists yet).
- Twelve lamp posts (avenue west side and dock road south side) share the 40 light budget with Westfield, 27 in use.

## Concrete layout, M4 (Pine Ridge and the barn trails, code written, not yet seen in Studio)
Narrow dirt roads (Config/Roads, kind Dirt; their tops sit 0.05 under the asphalt so a trail meeting a highway goes under it):
- RidgeTrail (9 wide, spline): continues LoggersTrail from the Pine Ridge checkpoint (-720,1150) through the lumber camp (-896,1372) to the barn clearing at (-1118,1716). About 695 studs, sharpest turn 8 degrees.
- OldGarageRoad (9, straight): off the forest highway at (-452,1320) north to (-470,1500), ends 26 studs short of the garages.
- HiddenPath (6, straight): off RidgeTrail at (-958,1500) to the merchant clearing at (-1150,1345).
- BarnTrailEast (9): Main Street (214,-84) north to (214,160). BarnTrailWest (9): Main Street (-263,-84) north to (-263,76). The south barn spot is already 9 studs from the yard ring.
Places (Atomic Models, attribute Region = "PineRidge"):
- Lumber camp: sawmill x -880..-856, z 1364..1388 (door and "PINE RIDGE LUMBER" sign face the trail), two log piles in the yard behind it.
- Abandoned garages x -510..-430, z 1526..1546: three weathered garages with sagging roofs, one door gone, one hanging, a faded "GAR  GE" sign, a rusted truck, a gravel lot.
- Burnt barn x -1165..-1139, z 1730..1752: three charred walls, a collapsed roof, scorched ground, and the clue sign on two posts at (-1100,1726): "NOT THIS BARN. THE RED ONE WAITS WHERE THE TRAIL RUNS OUT OF ROAD." (PineRidge.CLUE_TEXT, change the text there).
- Merchant clearing at (-1160,1330): ring of eight rocks, a stump counter, crates, a lantern, and an invisible part named MerchantSpot (tag "MerchantSpot", attribute SpotId = "PineRidgeMerchant"). Empty for now.
- "PINE RIDGE" entrance sign on two posts at (-352,1368), facing traffic that arrives from the east.
- Forest: about 575 trees in Map.Forest, one Atomic Model per 125 x 125 studs. Each tree is three parts (trunk cylinder that collides, two stacked crown cylinders that do not). Trees stay 12 studs off every road (4 off HiddenPath) and out of every clearing. Seeded, so every server has the same forest.
