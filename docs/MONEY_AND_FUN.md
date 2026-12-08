> READ FIRST (2026-12-08): docs/GAME_BIBLE.md is the top plan for every lane (vision, pillars, rules, decisions) and docs/SYSTEMS_SPEC.md says how every system works. Where this file disagrees with the bible, the bible wins.

# Money and fun plan (planner, 2026-12-03)

> Replaced in part by DESIGN/ROLLS_AUCTION_PREMIUM.md (owner, 2026-12-04): light pay-to-win, paid rolls and trading are now wanted.

Owner asks: plan ALL the money making, keep it fun and entertaining, and add our own versions of a movement system, vehicle locking and a winch. We do NOT buy or copy marketplace products (ASSET_POLICY inspiration rule); everything below is designed and built by us, server-authoritative, all numbers in Config.

## 0. MAIN LOOP v2: "cars are the trees" (owner 2026-12-03, planner proposal, needs owner yes)
Lumber Tycoon works because the wood is PHYSICAL: you cut a tree, a log falls, you drag it, stack it on a truck, drive to the mill, watch it saw, and get paid. Today our loop is mostly numbers in an inventory. v2 makes the wreck the tree and the part a physical thing.

| Lumber Tycoon | Motor Tycoon |
|---|---|
| Tree species (oak, rare woods) | Wreck classes: Compact, Sedan, SUV, Van, Pickup, Bus, Classic, Industrial. Hidden finds like the Buried Tailfin are the rare woods. Mutations (already built) are the rare tree variants. |
| Axe, then better axes | Cutting Torch (built), then Saw, Impact Wrench, Magnet Crane. Better tools = faster strips, more yield, heavier lifts. |
| Chop, log falls | Strip a wreck: each step drops a PHYSICAL part you can see: door, hood, engine block, wheels, bumper, scrap chunks. Rare parts glow. |
| Drag logs, load the truck | Grab a part (hold E, one at a time on foot, heavier slows you), load it on a truck bed or trailer by hand or with the crane. A full, stacked bed is the image of the game. |
| Sawmill | The Yard: Shredder for chunks, Press for sheets and bundles, and a CAR CRUSHER that squashes a whole towed wreck into a metal cube (very satisfying; the cube is physical and stackable). |
| Sell wood, buy land, build | Sell by weight and grade at the Scrapyard, or KEEP parts to build: restore a car from collected parts, upgrade your trucks, build your yard with metal blocks. |
| Whole tree on a big truck | Tow a whole wreck home (TowService, built): the big log. |

Cars take part in four ways: (1) wrecks are the resource, (2) towing a whole wreck is the biggest haul, (3) restoration turns collected parts into a drivable car you sell for big money or keep, (4) your truck's bed and trailer ARE your carrying capacity.

Why this is the right main loop: it already has the right bones (SalvageService, CargoService, TowService, Dismantle Bay, machines, mutations, rare drops). v2 changes how the middle feels, not what the game is.

Risks (honest):
- Physical parts cost performance and open exploits (dragging parts through walls, duplicating, flinging). Mitigation: cap parts in the world and per player (about 12), despawn after 5 minutes, the server owns each part's id and value, a carried part must stay within range of its carrier, sell by server-side tally in the crusher/sell zone, Ledger logs every sale.
- It touches the core loop and saves, so it must not break Gate 1 (no lost progress). Build it behind a Flag (Flags.luau) so the old numeric loop stays as a fallback until v2 is tested.
- Phone and controller: one-tap carry/drop, auto-load into a bed in range, 44 px buttons. Dragging with a mouse cannot be the only way.

PROTOTYPE SLICE (smallest thing that proves the fun, ONE wreck class, after Gates 1 to 3 are green):
1. Strip one Sedan wreck: each torch step drops one physical part (door, hood, engine, scrap) with a name label and weight.
2. Carry one part at a time (slows you), drop it on a truck bed or trailer to load; show the load stacking.
3. Drive to the yard; a Sell Pad tallies parts by grade and pays, with a coin-burst and a sound per part.
4. A Car Crusher accepts a towed Sedan and outputs one metal cube worth by class.
Acceptance: a stranger strips, hauls and sells a Sedan in under 4 minutes with no tutorial text beyond prompts; no part duplicates across 30 trials; the same pay as the numeric loop within 20 percent; 20 parts on the map hold 60 fps on a mid phone; flag off returns the old loop unchanged.
Owner decision needed: yes or no on v2 as the main loop, and whether to prototype before or after the release gates (planner recommends AFTER, behind a flag, so nothing risks saved progress).

## 0b. Sources, rarity and what you do with it (owner 2026-12-03)
Idea: like Lumber Tycoon, the world is full of different "trees", some rarer than others, and once you have the material YOU choose what it becomes: cash, base, car, or upgrade.

### Sources (the trees)
| Source | Rarity of what it gives | Notes |
|---|---|---|
| Roadside wrecks, scrap piles, appliances | Common | everywhere, safe, the starter loop |
| Junkyard rows, depots | Common to Uncommon | clusters, fast stripping, good for beginners |
| Industrial yards (trucks, buses, machinery) | Uncommon to Rare | heavy parts, needs tow or crane |
| Night, storm, ghost, radio wrecks | Rare | event-timed (built), mutations lift yield |
| Barn finds and locked garages | Rare to Epic | hidden, key or puzzle, whole classic cars |
| Ravine, pond and ledge wrecks (winch) | Rare to Epic | need the winch (WN) |
| Cargo spills and pileups | Uncommon to Rare | event, contested |
| Unique finds (Buried Tailfin etc) | Legendary, one-of | codex entry, trophy |
Rarity tiers: Common (grey), Uncommon (green), Rare (blue), Epic (purple), Legendary (gold). Rarity also applies to each wreck class and to each part inside it (same sedan can hide a Rare engine), so every strip has a small chance to be exciting. Condition grades on parts (Rusty, Worn, Good, Mint) set value and what a part can be used for.

### What you do with it (the part Lumber Tycoon gets right: choices)
| Route | What it is | Best for |
|---|---|---|
| SELL | Scrapyard buys by weight and grade, instant cash. The Car Crusher turns a whole wreck into a cube that sells at a premium. | Common stuff, early money |
| REFINE | Sort, press, bundle, smelt into sheets, bundles and ingots (machines are built). Worth more raw and used as building material. | Metal in bulk |
| BUILD | Use refined metal, glass, doors and panels as building pieces for your yard and base (walls, garage, ramps, signs). Rusty parts give a rusty look, mint parts a clean one. | Self expression, plot goal |
| RESTORE | Assemble a drivable car from collected parts (body, engine, wheels, glass). Part quality sets the car's quality. Sell at the Showroom or keep it. | Rare and Epic parts, big payoffs |
| UPGRADE | Parts are ingredients for truck mods and tools (winch cable, Apex engine, bigger bed, torch). | Power progression |
| CONTRACTS | Deliver specific parts or grades for a premium (Contracts, Convoys built). | Direction, steady pay |
| COLLECT | Display rare finds in the Showroom or yard, fill the Codex, earn trophies and titles. | Bragging, long goals |
The decision that keeps it fun: the same part can go several ways and the UI shows them side by side ("Sell 40 / Refine 62 / Needed for: Restore Sedan, Upgrade Winch"). Common parts lean to sell and refine; rare parts lean to restore, build and collect. Selling now versus investing is the tension.

### What is already built that we reuse
Machines (Sorting Conveyor, Metal Press), Decor and plot grid, Showroom, Barn finds, Codex and Trophies, Contracts and Convoys, tool shop (Torch, Hand Cart), Mutations (rare variants), Regions and RegionLoot. New work is: rarity and condition on parts, the Car Crusher, building pieces (BUILD), restoration assembly (RESTORE), recipes (UPGRADE), and the side-by-side route panel.

### Order after the gates
1. Rarity and condition on parts, route panel (read-only first).
2. Car Crusher and physical parts prototype (section 0).
3. BUILD pieces, then RESTORE, then UPGRADE recipes.
Owner questions: which route should be the main goal after hour 1, BUILD or RESTORE? Should building pieces be saved per player plot only? (planner assumes yes).

## 1. What already earns (built) and the gap
| Loop | Where | Feel | Gap |
|---|---|---|---|
| Salvage wrecks (dismantle steps, rare finds) | SalvageService, WorldService | core, tactile | fine |
| Haul and sell (weight slows truck) | CargoService, EconomyService | Lumber Tycoon feel | needs a risk (see 3) |
| Process (sort, press, bundles +30%) | MachineService | planning | adjacency chains not built |
| Contracts and Convoys (x1.3 to 1.6, convoy x1.8) | ContractService, ConvoyService | direction | repeat fatigue |
| Tow wrecks to a Dismantle Bay (+25%) | TowService | big payoff | only one tow tool |
| Events (Cargo Spill, Pileup, Scrap Rush, night, storm, ghost, radio) | EventService etc | surprise | shared rewards |
| Daily streak, titles, trophies, codex, paint | Daily, Title, Codex | long goals | fine |
Biggest gap: rescue and cooperation (no reason to help another player), and no dependable "another thing to do" once a player owns the tier-2 truck.

## 2. Fun rules (every new money source must pass these)
1. Within 2x of the other paths in coins per minute (measure with tools/balance_sim.py and Ledger, never guess).
2. A decision every 30 seconds: what to grab, which route, when to stop and sell. No pure waiting for more than 10 s; waiting has an animation or a mini action.
3. Variable reward, never random paid reward: rare finds are earned in play. Robux is style and convenience only.
4. Risk that is fun, not punishing: heavier loads handle worse, mud and storms cost time, a rollover drops some cargo (never the truck, never saved items).
5. Cooperation pays more than solo (convoy, rescue, event) but solo is never blocked.
6. Every payout is computed on the server from server state (Ledger records source and amount). No client number is ever trusted.
7. Anti-farm: pay comes from world supply (respawning sites, contracts) and server-checked effort, never from other players, so there is nothing to farm. No visible cap walls; limits are natural (supply, respawn timers, tool wear). Ledger flags still catch odd rates.
8. Short goal ladder always visible (Objectives), long goals (restoration, titles, trophies, yard layout) for after hour 1.

## 3. New systems (our own versions). Build ONLY after Gates 1 to 3 are green.
### WN: Winch and recovery (SOLO FIRST, owner rethink 2026-12-03)
Design rule: this is a simulator you can play alone. Nothing needs another player. No pay per player rescued and no pair caps. Other players can help, but the money comes from the WORLD, so there is nothing to farm.
- The winch is a tool with a drum, a cable and a tension meter. You pick an anchor (tagged "WinchAnchor": big trees, posts, boulders, your own other vehicle), clip on, then drive or reel in. Pull along the line to win; pull at a bad angle or past the cable rating and it groans, then snaps (cable lost, cheap to replace). Tiers: rope, steel cable, heavy winch (money sink and progression).
- Solo uses: (a) mud or a ditch no longer ends a run, you winch out; (b) pull a heavy wreck out of a ravine, pond or ledge for premium loot; (c) clear fallen trees, rockfall and barricades to open shortcuts and new areas for good (permanent progress, Pathfinder title); (d) chain two anchors to cross a gap or climb a slope.
- Money: Recovery Dispatch. A radio and board in town post call-outs (stranded NPC trucks, sunk cars, blocked road jobs). Pay by difficulty, distance and cable used, tuned to sit within 2x of salvage and haul. Jobs come from a pool of world sites with respawn timers, so the natural limit is supply and effort, not a counter. A harder site always pays more than an easy one.
- Fun hooks: tension minigame (feel the line), stranded NPCs with a line of story and a thank-you, rare finds in sunken or ledge wrecks, a Recovery Log (codex page), titles (Mudlark, Cable Boss), weather makes mud bigger and jobs better.
- Co-op (optional bonus, never required): a second player's truck can be the anchor, or both can pull. Both get a share bonus. Because pay comes from the site and not from the other player, friends cannot farm each other and no cap is needed.
- Safety: force and cable length capped, server RopeConstraint, rope breaks at 60 studs, rate limit on the prompt (RateLimit.connectPrompt), anchors validated server side, everything resets if it leaves the map.
- Acceptance: a solo player gets out of Mud with the winch in under 30 s; a ravine wreck can be pulled up with one anchor and pays more than a road wreck; overloading snaps the cable and a new one can be bought; a blocked-road job opens its shortcut permanently; no vehicle is launched above 60 studs; QA entries added.
### PP: Plot permissions (whitelist, blacklist, vehicle lock; Lumber Tycoon style, owner 2026-12-03)
Replaces the earlier VL idea; the vehicle lock is part of this.
- Three kinds of player, per owner: Visitor (default), Whitelisted, Blacklisted.
  - Visitor: can walk anywhere, even across your plot. Cannot interact with anything on it: no doors or gates, no machines, no taking items or loot, no driving or hooking your vehicles.
  - Whitelisted: full access on your plot. Doors, machines, items, the Dismantle Bay, and your vehicles (drive and hook). The owner is warned when adding someone: they can use and take everything on your plot.
  - Blacklisted: cannot enter your plot at all. The server moves them out of the plot bounds (nearest outside point, same for a vehicle they drive) and shows them "No entry"; they also cannot interact from outside it. Whitelist and blacklist never overlap (adding to one removes from the other).
- Vehicles follow the owner's lists: Visitors cannot sit in or hook your truck anywhere on the map; Whitelisted can; Blacklisted get "Locked".
- Management: a Yard Office panel with a list, search by name, an add-friend shortcut, remove, and clear all. Max 50 names per list (keeps the save small). Stored as user ids in the profile (new field, needs a migration for old saves and a test).
- Server rules: every door, prompt, pickup and seat checks Permissions.canUse(owner, user); never trust the client; rate limit list edits; nobody is kicked, only moved; the lists are saved when the owner leaves; the owner always has access.
- Acceptance: a Visitor walks across the plot and every interaction is refused with a clear message; adding that player to the whitelist lets them use a door, a machine and take an item; blacklisting moves them out within 1 s and they cannot re-enter in a truck; lists survive rejoin and an old save loads with empty lists; a Visitor cannot start or hook the owner's truck; QA entries for each.
### MV: Movement (feel)
- MV1 Sprint with stamina: hold to sprint (phone toggle button), stamina bar drains, carrying heavy objects lowers top speed (Lumber Tycoon weight feel). Server sets WalkSpeed and a speed monitor flags anything above cap plus 15 percent.
- MV2 (optional later) low mantle and short slide for small obstacles so the world does not snag a player on wrecks.
- Acceptance: sprint speed cap verified on server, no speed gain by spamming the button, works on keyboard, phone and gamepad, and a ReducedMotion setting turns off camera shake.
All three: no copied code; read nothing from the marketplace listings (I could not open them anyway).

## 4. Money pacing and sinks
- Targets from balance_sim: tier 2 near 1 hour, tier 3 near 3.7 hours. Keep tier 3 to 4 close to 3 to 4 sessions, not weeks.
- Sinks so money keeps meaning something: tier gear, decor and paint, repairs after big crashes (small), yard expansions, finish packs (cosmetic).
- Late loops: Restoration project (barn-find chassis in stages), Rival scavengers (AI trucks racing to events), Weekly haul leaderboard, Ironworks second yard.
- Watch for: press loops out-earning freight, rescue pay out-earning salvage, contract repetition. Ledger flags and the 30 minute session check are the gate.

## 5. Order of work
1. Gates 1 to 4 first (tests, phone, friend).
2. PP (plot permissions) first, then WN, then MV1. Each is its own Q entry with acceptance tests; I will write them when the build lane finishes the gates.
3. Telemetry: first sale time, first purchase, coins per minute per loop, rescues per hour.
