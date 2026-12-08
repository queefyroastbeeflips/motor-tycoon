> READ FIRST (2026-12-08): docs/GAME_BIBLE.md is the top plan for every lane (vision, pillars, rules, decisions) and docs/SYSTEMS_SPEC.md says how every system works. Where this file disagrees with the bible, the bible wins.

MOTOR TYCOON — Master Plan & AI Development Handoff

Project date: November 30, 2026
Project status: Concept and design planning — no game implementation has been completed yet.
Working title: MOTOR TYCOON
Platform: Roblox
Genre: Multiplayer vehicle recovery, physical salvage, industrial processing, transportation, restoration, and sandbox tycoon.

⸻

1. Project vision

MOTOR TYCOON is a multiplayer Roblox sandbox where players explore a shared world, discover salvage, recover vehicles and machinery, transport cargo, process materials, restore valuable vehicles, and build their own industrial operations.

The game takes inspiration from:

* Lumber Tycoon 2: Physical resource collection, transportation, processing, property ownership, exploration, and player freedom.
* Retail Tycoon 2: Supply chains, purchasing, logistics, and operational decisions.
* Theme Park Tycoon 2: Personal creative ownership and player-built spaces.
* Existing automotive salvage games: Vehicle dismantling, recovery, and processing.

MOTOR TYCOON must have its own identity. It should not be a Lumber Tycoon reskin or simply another car dismantling simulator.

Core identity

Explore → Salvage → Haul → Process → Sell → Expand

Players should be excited about discovering opportunities, buying equipment, building their yards, operating machinery, finding rare vehicles, and improving their businesses.

The game should be understandable and approachable without sacrificing depth.

2. Design principles

1. Fun should happen quickly. Target a meaningful first activity within the first five minutes.
2. Physical interactions should be satisfying but not tedious.
3. Vehicles must unlock new gameplay capabilities, not just higher stats.
4. Players should have multiple viable ways to earn money.
5. Processing should be rewarding but optional.
6. Exploration and secrets should create memorable discoveries.
7. Player-owned properties should become personal creative projects.
8. Solo gameplay must remain viable; multiplayer should enhance it.
9. PC, mobile, and controller support must be considered from the beginning.
10. Every persistent asset and legitimate progression item must survive disconnects and server changes.
11. Avoid unnecessary complexity, excessive grinding, and features that do not improve gameplay.
12. Build and test the core loop before expanding content.

3. Resource catalog

Common loose salvage

* Mixed scrap
* Metal sheets
* Wheels and tires
* Copper wire
* Used batteries
* Small motors
* Metal containers

Breakable salvage

* Appliances
* Metal crates
* Electrical cabinets
* Small machinery
* Large scrap structures

Players can dismantle these in stages. Objects visibly change as work progresses. The server tracks object state and rewards; individual screws and tiny pieces do not need to be simulated.

Reusable vehicle components

* Engines
* Transmissions
* Alternators
* Starters
* Batteries
* Wheels and tires
* Body panels

Components have condition states such as damaged, worn, good, and excellent. Players can sell, clean, repair, restore, or recycle them.

Complete vehicles and machinery

* Cars
* Trucks
* Forklifts
* Generators
* Trailers
* Industrial machinery
* Construction equipment

Players choose whether to sell whole, dismantle, repair, or restore.

Rare discoveries

* Vintage vehicle badges
* Old manuals and photographs
* Prototype components
* Machine blueprints
* Hidden tools
* Special license plates
* Unusual vehicle accessories

Rare discoveries should provide exploration, collection, and progression rewards, not become mandatory income sources.

4. Production chains

Chain A: Metal recycling

Mixed scrap → sorting conveyor → material categories → metal press → compressed bundles → storage and transportation → industrial buyer.

Chain B: Vehicle components

Recover vehicle → inspect condition → remove components → clean/grade/repair → sell or reuse.

Restoration path

Find vehicle → recover → inspect → acquire replacement parts → repair major components → repaint/customize → test → sell or keep.

Restoration should use major component slots and condition states, not bolt-by-bolt simulation.

Initial machines

1. Sorting conveyor.
2. Metal press.
3. Component workbench.
4. Vehicle lift.

Future possibilities:

* Shredder.
* Hydraulic shear.
* Vehicle crusher.
* Parts washer.
* Larger forklifts.
* Automated sorting line.
* Furnace only if a later production chain justifies it.

Machines should have physical input/output areas, visible state-driven animations, sounds, and server-managed processing.

5. Buyers and contracts

* Local Scrap Dealer: common scrap and basic materials.
* Industrial Materials Buyer: sorted and processed products.
* Automotive Parts Dealer: reusable components.
* Vehicle Collector: unusual vehicles and classic parts.
* Freight and Industrial Contracts: cargo, machinery, and material deliveries.

Contracts provide direction but never replace free play. Players must always be able to collect, process, and sell independently.

Contracts can rotate and offer bonuses, but must not create mandatory login schedules.

6. Vehicle system

Proposed vehicle progression

1. Starter pickup.
2. Utility trailer.
3. Heavy-duty pickup.
4. Off-road 4x4.
5. Flatbed truck.
6. Tow truck.
7. Forklift.
8. Dump truck.
9. Semi-truck and lowboy trailer.

This is capability progression, not a required purchase sequence.

Vehicle design requirements

* Each vehicle must have a distinct use.
* Smaller vehicles remain useful in tight spaces.
* Driving should be accessible simcade rather than hardcore simulation.
* Cargo weight should influence handling.
* Road, dirt, and mud should feel different.
* Damage and fuel must not become chores.
* Vehicles support cosmetic and functional upgrades.
* Include trailers, winches, racks, recovery equipment, and compatible attachments.

Rare vehicles

Hidden classic cars, utility trucks, vintage tow trucks, industrial prototypes, and unusual off-road vehicles.

Vehicle physics

Prototype conventional network ownership versus server-authoritative/predicted approaches before committing.

Test:

* Pickup and trailer.
* Off-road vehicle.
* Cargo attachment.
* Winch/tow connections.
* Multiplayer synchronization.
* Mobile performance.
* Latency and disconnect behavior.

The server must validate valuable actions and ownership. Never blindly trust client-reported physics.

7. Cargo and transportation

Cargo properties:

* Weight.
* Size.
* Category.
* Condition.
* Handling requirements.
* Transport restrictions.

Interaction methods:

* Manual carry for small objects.
* Snap placement for ordinary cargo.
* Forklift loading for pallets.
* Winch and tow connections for vehicles.
* Bulk loading zones for materials.

Do not simulate hundreds of independent physics objects. Track bulk inventory and quantities on the server, using a limited number of physical representations.

8. World and map

Launch regions

Westfield Town

* Starter yards.
* Dealerships.
* Hardware and auto parts stores.
* Fuel stations.
* Mechanics.
* Property office.
* Basic salvage and delivery opportunities.

Ironworks District

* Scrapyards.
* Industrial warehouses.
* Loading docks.
* Heavy machinery.
* Valuable components.
* Industrial equipment suppliers.

Pine Ridge

* Forest roads.
* Off-road recovery.
* Abandoned garages.
* Barn finds.
* Hidden merchants.
* Remote equipment and vehicle discoveries.

Keep the map compact and dense. Design roads and landmarks around gameplay opportunities rather than empty scenery.

Future regions

* Redstone Quarry: excavation and heavy hauling.
* Old Harbor: shipping, containers, cranes, and cargo recovery.
* The Badlands: difficult terrain and valuable recovery.
* Restricted Zone: advanced equipment, prototypes, and rare discoveries.

Do not build future regions until launch gameplay is proven.

9. Shops and merchants

Westfield

* Westfield Motors.
* Westfield Auto Parts.
* Miller’s Hardware.
* County Trailer Sales.
* Westfield Fuel.
* Dave’s Garage.
* Property Office.
* Custom Works.

Ironworks

* Ironworks Equipment.
* Recovery Supply.
* Industrial Machinery Depot.
* Heavy Haul Supply.
* Industrial Parts Exchange.

Pine Ridge

* Backroad Mechanic.
* Old Collector.
* Junkyard Dealer.
* Salvage Merchant.

Shop inventory categories:

* Standard: always available.
* Restricted: unlocked through progression.
* Rare: rotating stock or special discovery.

Use reusable server-side shop catalog configurations rather than individually coded shop systems.

10. Exploration and secrets

Examples:

* Classic car hidden in a barn.
* Old utility truck behind a locked garage.
* Forgotten tow truck in an abandoned depot.
* Experimental vehicle in a restricted facility.
* Underground workshop.
* Old collector’s garage.
* Hidden machinery and blueprints.

Multi-stage discovery example:

1. Find photograph.
2. Identify location.
3. Explore region.
4. Find locked garage.
5. Discover key.
6. Unlock vehicle.
7. Restore, sell, or keep it.

Discovery categories:

* Personal permanent collectibles.
* Personal permanent secret discoveries.
* Shared temporary world events.
* Ordinary respawning salvage.

Never allow another player to permanently erase a player’s individual discovery.

11. Dynamic events

Proposed events:

* Abandoned convoy.
* Cargo spill.
* Machinery breakdown.
* Storm-damaged salvage site.
* Special industrial delivery.
* Traveling merchant.
* Night recovery.
* Warehouse clearance.

Start with abandoned convoy, cargo spill, and traveling merchant.

Events must have readable clues, sensible availability windows, optional participation, fair rewards, and no destruction of player-owned assets.

12. Player properties

Every player owns a persistent customizable yard.

Initial areas:

* Vehicle parking.
* Unloading zone.
* Processing area.
* Storage.
* Workshop.

Later expansions:

* Restoration garage.
* Larger warehouse.
* Heavy-equipment loading area.
* Display garage.
* Additional machine foundations.

Use grid-snapped placement with rotation and flexible layouts initially. Avoid full freeform building complexity.

Property permissions:

* Owner.
* Trusted friend.
* Employee.
* Visitor.

The server validates machine use, storage access, vehicle use, and building changes.

13. Economy

Multiple connected earning paths:

1. Scrap collection and processing.
2. Vehicle recovery and restoration.
3. Industrial freight and transportation.

Raw sale should remain viable. Processing should produce a worthwhile premium without making raw sales pointless.

Example prices and payouts discussed during planning are illustrative test values only. They are not finalized.

Balance earnings against:

* Time.
* Travel distance.
* Equipment costs.
* Risk.
* Processing effort.
* Unlock progression.

Avoid dominant exploits, forced grind, obsolete vehicles, mandatory contracts, and pay-to-win advantages.

14. Multiplayer

* Shared world.
* Individual persistent player yards.
* 12–16 player eventual server target, subject to performance testing.
* Begin testing with 2–4 players.
* Friends can recover vehicles, operate machines, load cargo, and transport goods.
* Solo gameplay remains viable.
* Transparent cooperative reward splits.
* Safe direct trading later, with both parties confirming exact items and currency.
* Atomic server-side trade execution.
* Property roles and permissions.

15. Persistence and technical architecture

Persistent data includes:

* Money.
* Vehicles.
* Vehicle upgrades and condition.
* Cargo and inventory.
* Property layouts.
* Machines.
* Equipment.
* Discoveries.
* Collectibles.
* Trades.
* Company records.

Requirements:

* Server-authoritative state.
* DataStores.
* Session locking.
* Periodic and critical saves.
* Safe transaction handling.
* Idempotency and recovery of interrupted operations.
* Anti-duplication protections.
* Never overwrite valid saves with default data after a failed read.
* Correct handling of disconnects, crashes, shutdowns, and server changes.

Keep physical simulation limited. Use state-driven machinery and controlled cargo representations.

16. PC, mobile, and controller

Use shared gameplay actions with device-specific input mappings.

PC:

* Keyboard driving.
* Contextual interaction keys.
* Mouse interface.

Controller:

* Analog steering.
* Trigger acceleration/braking.
* Contextual interaction.
* Equipment controls.

Mobile:

* Large driving controls.
* Context-sensitive interaction.
* Simplified equipment controls.
* Adjustable sensitivity.

No core activity should require precise mouse aiming or excessive tiny buttons.

17. MVP / first playable prototype

Build this before the large world:

1. Small shared salvage area.
2. Several salvage object types.
3. Starter pickup and utility trailer.
4. Physical cargo loading and transport.
5. Individual player yard.
6. Sorting conveyor and metal press.
7. Local scrap buyer.
8. Basic equipment shop.
9. Two to four simultaneous players.
10. Save, disconnect, rejoin, and persistence tests.

Validate repeated-session enjoyment, not just technical functionality.

Example initial 30-minute progression:

* First five minutes: understand collection and selling.
* Minutes 5–10: first salvage run.
* Minutes 10–15: purchase trailer or tool.
* Minutes 15–20: explore farther.
* Minutes 20–25: acquire first processing machine.
* Minutes 25–30: process and sell, work toward next vehicle.

These are pacing targets, not guaranteed outcomes.

18. Research and design lessons

Research comparisons have included Lumber Tycoon 2, Disassemble Car Tycoon, Retail Tycoon 2, Theme Park Tycoon 2, and Roblox Creator Hub documentation.

Key lessons:

* Connected physical resource loops create understandable gameplay.
* Transportation and supply chains can be gameplay rather than background mechanics.
* Player-owned creative spaces create investment and social sharing.
* Existing car dismantling games mean MOTOR TYCOON needs a broader identity.
* Get players to meaningful gameplay quickly.
* Give short-, medium-, and long-term goals.
* Measure onboarding completion, retention, session time, progression, and monetization.
* Excessive physics assemblies can hurt performance.
* Prototype difficult technical systems before expanding content.

19. Monetization direction

Not finalized.

Preferred direction:

* Cosmetic vehicle customization.
* Paint, decals, visual accessories.
* Property themes and decorative items.
* Optional convenience that does not undermine progression.
* Possibly premium customization options.

Avoid selling superior gameplay power, exclusive income multipliers that distort the economy, or loot-box-dependent rare discoveries.

Monetization should be designed after the core gameplay and retention are validated.

20. Current status and open decisions

Established project direction: Physical salvage, vehicle recovery, hauling, processing, restoration, exploration, personal yards, multiplayer, and persistent progression.

Current proposed designs: Exact resource lists, machines, vehicle roster, three launch regions, shops, event types, prices, progression costs, and property layout.

Not yet finalized:

* Final game name.
* Exact map dimensions and road layout.
* Vehicle models and handling implementation.
* Exact resource and vehicle prices.
* Final shop catalogs.
* Final monetization.
* Final server capacity.
* Final save schema.
* Development team size, budget, and schedule.

No game code, assets, prototype, or Roblox experience has been implemented as part of this planning conversation.

21. Next work priorities

Continue in this order:

1. Detailed world layout and road network.
2. Exact shop catalog, item prices, and unlocks.
3. Hidden locations, clue chains, and event rules.
4. Vehicle and resource economy balancing.
5. Property and multiplayer permission specifications.
6. Persistence schema and transaction recovery design.
7. Roblox Studio project architecture.
8. MVP implementation breakdown and acceptance tests.
9. Production budget and realistic schedule.
10. Monetization and launch strategy.

⸻

Instructions for Claude or a future ChatGPT conversation

You are assisting with the ongoing MOTOR TYCOON Roblox game project.

Treat this document as the current project handoff. Continue planning from the latest section rather than restarting the concept or replacing established decisions.

Your responsibilities:

1. Think like a Roblox game designer, technical architect, gameplay programmer, and production planner.
2. Research successful Roblox games and current Roblox Creator Hub documentation when it improves a decision.
3. Evaluate ideas based on player appeal, replayability, retention, implementation feasibility, multiplayer performance, mobile support, persistence, and development cost.
4. Do not blindly agree with every feature. Identify weak ideas, unnecessary complexity, technical risks, and scope creep.
5. Explain how proposed features can actually be implemented in Roblox Studio and Luau.
6. Distinguish confirmed decisions from proposals and unresolved questions.
7. Never claim that code, systems, or prototypes exist unless they have actually been created and verified.
8. Preserve the project’s continuity and update the master plan and dated handoff as decisions change.
9. Prefer practical development steps and testable acceptance criteria.
10. Do not confuse MOTOR TYCOON with WESTHAVEN or STREET EMPIRE.

Immediate task: Continue with the detailed world layout, shop catalog, exploration progression, secrets, and world events. Then move toward complete economy, technical architecture, MVP development, and production planning.

The goal is to create a distinctive, genuinely enjoyable Roblox multiplayer sandbox that is technically achievable and has long-term player appeal.