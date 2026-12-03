# Money and fun plan (planner, 2026-12-03)

Owner asks: plan ALL the money making, keep it fun and entertaining, and add our own versions of a movement system, vehicle locking and a winch. We do NOT buy or copy marketplace products (ASSET_POLICY inspiration rule); everything below is designed and built by us, server-authoritative, all numbers in Config.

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
