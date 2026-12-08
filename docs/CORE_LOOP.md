> READ FIRST (2026-12-08): docs/GAME_BIBLE.md is the top plan for every lane (vision, pillars, rules, decisions) and docs/SYSTEMS_SPEC.md says how every system works. Where this file disagrees with the bible, the bible wins.

# Core loop: one way to make money, a ladder to climb (build lane, 2026-12-05)

Owner, 2026-12-05: "We should make the money making make sense and not too many different random ways and you should
also probably have tools and different tiers you can work up towards etc"

## The loop a new player should see
1. STRIP wrecks and scrap (the only thing you do at the start).
2. SELL the load at the Scrap Dealer. Optional: PRESS it in your yard for about 30% more.
3. SPEND on the next rung: a better stripping tool, a bigger truck, a machine.
4. TIERS (lifetime earnings 1,500 / 60,000 / 300,000) open the next rung and bigger wrecks.
Everything else is a side activity that pays on top, not another way to start.

## The ladder (built 2026-12-05, Config/ToolLadder.luau, Miller's Hardware)
| Rung | Needs | Price | Effect on wrecks and appliances |
|---|---|---|---|
| Bare hands | start | free | every step |
| Cutting Torch | none | 150 | 1 step fewer |
| Plasma Cutter | tier 1 | 1,200 | 1 step fewer, 25% more common material |
| Hydraulic Shear | tier 2 | 5,000 | 2 steps fewer, 50% more |
| Demolition Rig | tier 3 | 30,000 | 2 steps fewer, double |
The best tool you own counts. Steps never drop below 2. Rare finds are never multiplied. All numbers are test values.
Trucks climb beside it: Starter Pickup, Heavy Pickup (tier 1), Flatbed (tier 2), and the trailer for bulk.

## Side activities (what to keep out of the first hour)
Contracts, events and Scrap Rush, auction, rolls, barn keys, restoration, towing, winch recoveries, decor, daily streak.
They all exist and are tested. Proposal (needs owner or planner yes, see QUESTIONS Q52): the goal line and the Guide
only point at the main loop until tier 1; a side activity shows up the first time it is relevant (a contract board
sign, an event banner), never as a menu item on day one.

## Not built yet
- A "next rung" line in the HUD (what to save for, how far away it is).
- Tier gates on wreck classes (Bus and Industrial wrecks only strip with a Shear or better).
- Machine tiers (Press Mk2). Truck bed upgrades as a ladder.

## What a player sees today (checked in Flags.luau, 2026-12-05)
OFF by default: partRarity, physicalParts, wreckClasses, recipes, building, restore, barnKeys, rolls, winch, auction, plotAccess,
friendsBonus, frontier. So the live game is already narrow: crates and wrecks, sell, machines, contracts, events, towing,
convoys, daily, sprint. Class gates for Bus and Industrial wrecks do nothing until wreckClasses is on, so they are not built.
The goal line and the Guide marker now follow the upgrade ladder once the starter goals are done (v124).
