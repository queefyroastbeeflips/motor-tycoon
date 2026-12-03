# Economy v2 calibration (planner, 2026-12-03)
Tool: tools/economy_v2_sim.py (python3, no dependencies). It models one trip = drive out, strip, drive back, sell, by zone and vehicle, using the tables in the other DESIGN docs, then a progression run where the player upgrades. Everything is a TEST VALUE; real play data (Ledger, first sale time, coins per minute) replaces it later. Not playtested.

## What the sim found (and what changed because of it)
1. **Base income matched the old game.** Strip-and-sell in the starter zone pays about 70 coins per minute with the table values, in line with docs/ECONOMY.md (60 to 90). With a global value scale of 1.25 (VALUE_SCALE in the sim) it is about 88, which fits the tier 1 timing.
2. **Zone 2 was no better than zone 1** (x0.92). Fixed by a bigger roadside cluster (3 wrecks) and a mix with SUVs: now x1.1. Recommendation: Open Country gets richness 1.15 (or one more wreck per cluster) so going farther always pays.
3. **Docks paid x3.9 of the starter zone, too much of a cliff.** Target ladder (best vehicle, coins per minute relative to zone 1): 1.0, 1.2, 1.5, 2.0, 2.0, 2.8. Recommendation: give the Docks richness 0.8 and keep Quarry near x2 (the sim shows 1.9 with richness 1.1).
4. **Vehicle choice matters where it should.** Near zones all vehicles are within 5 percent (nothing to agonize over early). Farther out the Flatbed and Cargo Van win big clusters (Ironworks 120 to 127 vs 96 for a Starter Pickup, Quarry 157 to 166 vs 86), the Hatchback loses where clusters are large (80 vs 96, it only fits one wreck), and the Heavy Pickup wins Pine Ridge (178 vs 150). That is the trade-off the owner asked for.
5. **Bed capacity unit problem (needs a fix before building).** Config/Vehicles cargoSlots is 4 for the Starter Pickup, but a Sedan strip makes about 8 parts, so a pickup would carry half a car. In v2 define bed cells = 6 x cargoSlots (Starter Pickup 24, Heavy Pickup 36, Flatbed 60, Hatchback 18) with part sizes (small 1 cell, door or glass 1, hood or seats 2, engine 2, wheel set 3) and keep maxCargoWeight. The sim uses parts per bed = those numbers and averages 8 to 11 parts per wreck. Update docs/DESIGN/PHYSICAL_PARTS_TECH.md when building V2-4.
6. **Timers versus trips.** A Starter Pickup trip is 2.2 to 3.4 minutes in zones 1 to 3, 4.3 to 6 minutes in zones 4 to 6. A 5 minute Normal batch therefore leaves 95 to 170 seconds of idle waiting in the early zones and about zero later. Recommendation: early tiers use shorter timers (tier 0 to 1: Quick 1 min, Normal 2 to 3, Big 4; tier 2: 2, 4, 6; tier 3: 3, 6, 10), so the median wait at the base stays under 30 seconds. The table in ZONES_AND_PROCESSING.md is the late-game upper end.
7. **Crusher cubes are a bonus, not a replacement.** A shell cube is worth about 80 percent of the stripped parts at tier A (Sedan 60 vs 75) and much less than a barn find, so stripping first stays the main income and crushing is the extra for the leftover shell.

## Progression sim (strip-and-sell plus the other loops, player upgrades vehicle and zone as allowed)
    Progression sim (upgrades vehicle and zone as allowed), other loops x1.35:
      current thresholds 1500/10000/40000: tier 1 at    10 min, tier 2 at    57 min, tier 3 at   170 min
      proposed 1500/8000/30000: tier 1 at    10 min, tier 2 at    46 min, tier 3 at   129 min
Sensitivity (the biggest unknown is how much extra the other loops add):
| Other loops multiplier | Tier 1 | Tier 2 | Tier 3 at 40,000 | Tier 3 at 55,000 |
|---|---|---|---|---|
| 1.0 (strip only) | 14 min | 77 min | 230 min | 306 min |
| 1.35 (assumed) | 10 min | 57 min | 170 min | 227 min |
| 1.7 | 8 min | 46 min | 136 min | 180 min |
Targets: tier 2 near 60 minutes, tier 3 near 3.7 hours (222 minutes), from the older balance sim. Tier 2 at 10,000 fits at 1.35 (57 min). Recommendation: **raise tier 3 from 40,000 to 55,000 earned** so tier 3 lands near 3.7 hours, and re-check with real data after the first playtests (Config/Progression is one line). Do not change tier 1 or tier 2.

## Recommended changes (config only, apply when building the V2 items)
- PartCatalog base values multiplied by 1.25 (or VALUE_SCALE in code).
- Zone richness: Westfield 1.0, Open Country 1.15, Ironworks 1.0, Pine Ridge 1.0, Quarry 1.1, Docks 0.8 (or drop the Docks tier to C/D mix).
- Timer table scaled by tier as in item 6.
- Progression tier 3 at 55,000.
- Bed cells = 6 x cargoSlots with part cell sizes.

## Honest limits
The model ignores traffic, crashes, upgrade purchases other than vehicles, contracts and convoy payouts (lumped as a multiplier), the Torch beyond -20 percent strip time, towing and crusher time, weather and events. Zones are placed at estimated distances, not measured in the map. Use it to compare options, not to predict real play.

Re-run: python3 tools/economy_v2_sim.py
