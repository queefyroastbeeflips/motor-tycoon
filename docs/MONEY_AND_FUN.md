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
7. Anti-farm: per source per hour caps, per player-pair caps, diminishing repeat contracts, no pay for self-made situations.
8. Short goal ladder always visible (Objectives), long goals (restoration, titles, trophies, yard layout) for after hour 1.

## 3. New systems (our own versions). Build ONLY after Gates 1 to 3 are green.
### WN: Winch and rescue jobs (money maker and social role)
- Winch tool on the Off-Road 4x4 and Tow Truck (Parts or Tools entry, tier 2). A server RopeConstraint (like TowService) between the winch and a target or a fixed anchor point (tagged "WinchAnchor": strong trees, posts, boulders).
- Three uses: (a) pull your own stuck truck out of mud/ditch using an anchor, (b) pull ANOTHER player's stuck truck, (c) pull a hard-to-reach wreck (gully, cliff ledge) up to the road for premium loot.
- Money: Rescue Call-outs. Stranded NPC cars spawn in mud and ditches (MudService regions) with a radio call on the map. Pull it to the yard or a tow shop: pay by distance and difficulty. Player-to-player rescue pays the rescuer from the system (never takes coins from the victim, no griefing) with a per-pair cap (3 per hour) and a cooldown so friends cannot farm each other.
- Safety: pull force and rope length capped, only the owner (or an allowed friend) can attach, rope breaks at 60 studs, target reset if it leaves the map, rate limit on the prompt (RateLimit.connectPrompt).
- Acceptance: pull a stuck truck out of Mud in under 30 s; a second player's rescue pays once and a repeat for the same pair inside the hour pays 0; two players cannot attach to the same truck; rope never launches a vehicle above 60 studs; QA entries added for both.
### VL: Vehicle lock
- States per vehicle: Locked (owner only), Friends (owner and Roblox friends), Open. Default Locked. Toggle with one button (phone 44 px) and a key. Server enforces on seat entry (DriverSeat) and on tow/hook prompts.
- Why: in a shared world a stranger taking your loaded truck ends the fun. Also stops pushing a loaded truck away.
- Acceptance: a second player cannot sit in or hook a Locked truck, can in Open; setting persists while the truck is out, resets on respawn to Locked; locked trucks still can be hit by physics (we do not freeze them).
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
2. VL (small), then WN, then MV1. Each is its own Q entry with acceptance tests; I will write them when the build lane finishes the gates.
3. Telemetry: first sale time, first purchase, coins per minute per loop, rescues per hour.
