# Roadmap

Status labels: DONE = built and tested in solo Studio. TODO = not built.

## Phase 1: Core loop (mostly DONE)
Explore, salvage, haul (pickup + trailer), process (yard machines), sell. All DONE except the items under "Phase 1 gaps".

Phase 1 gaps: machine animations and physical input/output bins; real vehicle models; two-player test; real DataStore test on a published test place (the owner must publish it, never automatic).

## Phase 2: Onboarding and feel
- DONE: 7-step objective chain with a HUD line, saved in `tutorial.done` (schema v3). Steps 1 and 2 verified in Studio; steps 3-7 hooked up but not yet walked through.
- DONE (unverified): top speed drops up to 35% as the hold fills.
- DONE: day/night cycle (24 real minutes per day).
- TODO: sounds, particles on dismantle, mobile/controller layout pass.

## Phase 3: Depth
Second world event, vehicle tiers (Heavy Pickup), machine upgrades with price scaling, plot expansion, trading between players.

## Pacing script (to check by hand)
Checked against the configs: crate about 9 coins, appliance about 28, electrical cabinet about 35, average about 24 per object. With the +$100 from the first two goals, one pass over the 14 ring objects reaches the $400 conveyor. A Sorting Conveyor costs 400, so about 17 objects, about 6-10 minutes. If the first purchase takes much longer or shorter, tune Config/SalvageObjects and Machines.

## Risks
- Public starter stations still compete with yard machines.
- Cargo Spill loot is quick money.
- Cargo is lost if the server shuts down mid-haul.
