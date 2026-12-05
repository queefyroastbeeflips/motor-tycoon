# Map Balance, Retention and Robux (map lane, 2026-12-02)

> Replaced in part by DESIGN/ROLLS_AUCTION_PREMIUM.md (owner, 2026-12-04): light pay-to-win, paid rolls and trading are now wanted.

Owner direction (11:50): make it balanced, make people keep wanting to play, add ways to earn Robux that do not ruin the game, add a reward for the Marlowe ending if it is balanced, and feel free to change, optimize and add NPCs.

Status: PLAN. Every number is a placeholder to be playtested (docs/ECONOMY.md says the same about its own table). Where this file disagrees with PLANNER.md rules, the planner rules win and this file changes. Robux itself stays OFF until the core is validated (MASTER_PLAN section 19); this plan only makes sure the map leaves room for it.

## 1. The rules every choice below follows

From PLANNER.md, RESEARCH.md and MASTER_PLAN.md, restated so nothing here drifts:
1. Robux sells style, convenience and support. It never sells income, capacity, speed, region access, gate keys, luck, or rare spawns.
2. All gates stay open to free play by three routes (pay coins, skill, story). Robux is not a fourth route and never replaces one.
3. No tradeable rares. No paid random items.
4. Income per minute at any tier is at most about 3x the previous tier (planner guardrail), and rarity comes from conditions, not big numbers.
5. First sale in under 3 minutes. Something new every week beats one big drop.
6. No region goes obsolete. Nothing a player earned is ever undone.

## 2. Why people keep playing: the loops

| Loop | Length | What pulls you back | Built from |
|---|---|---|---|
| Haul | 2 to 5 min | Dismantle, load, sell, a satisfying ding | Core, already in |
| Run | 10 to 20 min | A full trip to a region, the drive is part of the fun | Regions, roads, radio, stops |
| Goal | 30 to 90 min | Next tier, next vehicle, next machine, next gate | Progression, shops, gates |
| Daily | 5 to 10 min | The Guild Board has three jobs and a bonus region for the day | Mayor's board (below) |
| Weekly | One session | Weekly headline: an event, a race challenge, volcano season, a plate hunt week | Newsie NPC (below), Events |
| Season | 6 to 8 weeks | A new chapter of the story, a new region, a cosmetic track | Chapters (section 7) |
| Forever | Months | Plates, Ledger pages, region stars, yard showpiece, trophies, Mastery | Collectibles, Codex, Mastery |
| Social | Any | Convoys, the toll bridge you split with friends, races, yard visits, meetups | Speedway, toll rule, plates |

The most important design rule for retention: at any moment the player can SEE a next thing. The volcano glow on the horizon, a blank square on the map, a plate count that says 17 of 40, an NPC with a "!" over their head, the weekly headline. Never a dead end where the game says nothing.

## 3. Balancing the map

### 3.1 Region curve (placeholders)
Income index is salvage value per minute of hauling relative to starter Westfield (1.0), after typical travel time, for a player with the vehicle the region expects. The rule: each step up is at most 3x the previous, and mostly comes from rarity and unique mutations, not from bigger base numbers.

| Region | Expected tier | Expected vehicle | Travel from town | Income index | Its unique hook |
|---|---|---|---|---|---|
| Westfield | 0 | Starter pickup | 0 | 1.0 | Safe, tutorial, everything nearby |
| Speedway | 0 | Anything | 20 s | 0 (fun) | Races, trophies, hangout |
| Lake Rust | 0 to 1 | Pickup | 30 s | 1.4 | Flood-Soaked copper, island secret |
| Crusher Quarry | 1 | Heavy pickup | 25 s | 2.0 | Heavy wrecks, engine blocks, Deep Cut |
| Ironworks | 1 to 2 | Heavy pickup, flatbed | 35 s | 2.5 | Industrial, contracts, locked scrapyard (tier 3) |
| Pine Ridge | 1 to 2 | 4x4 | 40 s | 2.5 | Barn finds, burnt, clue chains |
| Old Smokey | 3 | 4x4, flatbed | 45 s plus toll | 4.5 | Slag-Cast, volcano cycle |
| Dustbowl | 2 to 3 | 4x4 | 50 s plus pass | 4.5 | Classics, ghost town, Sun-Baked |
| Bogwater | 2 to 3 | Mud crawler | 60 s | 5.0 | Overgrown rares, tow work |
| Whiteout Valley | 3 | 4x4 plus key | 70 s plus chain | 6.0 | Frozen rares, hidden shop, the ending |

Check: Ironworks to Smokey is 1.6x, Smokey to Whiteout 1.5x. Under the 3x rule. The jump from town to the first two regions is under 2x so the first trip always feels fair.

### 3.2 A trip must pay for itself
Rule of thumb for tuning: a full load from a region must be worth at least 1.5x the same time spent hauling the best closer region, after the toll or fuel-like costs. If a trip is not worth it, either the loot table is too weak, the travel is too long, or the toll is too high. The audit side of this is simple: MapDrive already times roads, so each region gets a "round trip seconds" number in MAP_STATUS, and the build lane's loot tables must be checked against it.

### 3.3 The toll
- Formula direction: toll = base + a share of the cargo weight, tuned so a normal full load pays about 10 to 15 percent of what that load will sell for. Never more than 15 percent (the model in tools/balance_sim.py fails the 1.5x rule above that).
- The story key (Gus Penny's weights) makes it permanent, the Ford and Jump make it free, so the toll is a choice and not a wall.
- Splitting: one payment opens the gate for everyone for 20 seconds, so groups chip in or take turns. It is a social moment, not a tax.
- Toll is coins only. It is a coin sink, not a Robux door.

### 3.4 No region goes obsolete
- Every region has one mutation or item that exists nowhere else (flood-soaked, slag-cast, frozen, sun-baked, overgrown, mud-caked, burnt, barn-fresh), and contracts and Codex entries ask for them by name.
- Region Stars: each region has a 5 star checklist (first visit, landmarks, plates, an NPC favor, a mastery item). Stars give cosmetic rewards and a title, never income.
- Late players still return to Westfield for the Guild Board, Speedway, and Town Square.

### 3.5 Travel is not dead time
- The radio (Rosa) plays between regions, props mark the route every 200 to 300 studs, and rest stops have a small salvage object and a hint sign.
- Garage Beacons: a free fast travel point you unlock by visiting each frontier hub once. Sending only the empty truck back to Westfield is free. The beacon never carries a loaded cargo, so the trip out still matters. (HOOK, build lane.) This is the main cure for travel tedium on a big map and it stays free.
- Frontier hubs (a small garage and a sell point) so a far trip is not a wasted trip: Smokey base, Dustbowl garage, Valley lodge.

### 3.6 Fairness of shared things
- The volcano cycle runs on the server clock. Rare loot appears in Quiet for everyone, with per-player claim so a fast player cannot take it all from a small group.
- The Toll Bridge opening for 20 s is for everyone, so nobody is blocked by another player.
- Personal discoveries (plates, pages, stars) are per profile and permanent. No one can steal them.

## 4. More NPCs (they all add something)

| NPC | Where | Job in the game |
|---|---|---|
| Mayor Delphine Cho | Town Square, Westfield | Runs the Guild Board: 3 daily jobs, a bonus region of the day. Also the Town Fund coin sink (below). |
| Nell the Newsie | Town Square | Reads the weekly headline: current event, race challenge, volcano season, plate hunt. This is the weekly cadence made visible. |
| Pip | Westfield starter field | Kid scrapper and friendly rival. Teaches the first dismantle, races you to the first object, shows up later in each region as a gag. Fixes first-10-minute onboarding. |
| Dr. Hattie Bloom | Ironworks lab | Codex curator. Hand in discovered items for small rewards and titles. Gives Codex a face. |
| Vesper Quill | Wanders (Traveling Merchant event) | Named merchant, rotating stock, location hinted by Radio Rosa and Nell. |
| Moth | Near Old Smokey at night only | Appears only at night. Sells night wreck hints, ties to the night-only wrecks idea. |
| Inspector Oddly | Scrap Exchange vault | Vault riddles, the S1 vault secret. |
| The Rusty Rascals | AI trucks | A rival crew that races players to events (planner idea 7). Contested events without needing more players. |

All of these are optional. The Town Fund: players spend coins sponsoring visible town upgrades (lamp strings, a grandstand, banner sets). It is a coin sink with a visible, cosmetic result and a name plaque, and it keeps late-game coins meaningful without selling power.

## 5. The Marlowe ending reward (balanced)

Design: finishing the Ledger gives a reward that is prestige, a small social perk, and a repeatable activity. It does not give income power, and it does not close the game.
- Both endings, free, forever: a Guild Hauler livery for any owned truck, the Guild plate frame (earned only, never sold), the title "Last Hauler", a yard trophy.
- Restore the Guild: a crew banner, and a small, capped social perk: +10 percent shared salvage value in convoys with 2 or more players holding the Guild plate. It only matters in groups.
- Let it go: a lantern prop and a small, capped perk: 10 percent off tolls and one free extra beacon use per day (the old +5 percent landmark pay was worth about 22 coins, so it was dropped).
- You can switch once per season at Marlowe. No regret, and it gives a reason to return.
- Unlocks "Guild Jobs": repeatable, tier-scaled contracts with story flavor (Marlowe's old routes). This is the endgame loop and keeps the story alive after the ending.
- Reward items are cosmetic, and the real income effect of the perks measures under about 3 percent (docs/MAP_LAUNCH_PLAN.md 4.3), within the planner's prestige rule.

## 6. Robux: how it can earn without ruining anything

Principle: players should be glad they bought something, never feel they had to. A free player and a paying player sit in the same convoy, drive the same roads, and cross the same gates.

### 6.1 What we sell (all cosmetic or convenience, all placeholders until the core is validated)
1. Paint packs and finishes: metallics, matte, chrome, color-shift. Never new stats.
2. Plate frames and custom plate text (a plate with your name). The earned Guild frames are never sold, so earning stays special.
3. Yard decor sets: Neon Garage, Old West, Winter, Guild Hall. Placed on pads, no income effect.
4. Truck cosmetics: horns, underglow, hood ornaments, exhaust flames, trophy mounts.
5. Emotes and titles that are not story ones.
6. Convenience that saves tedium and does not earn: more saved loadouts, extra garage visual slots (cosmetic display cars, not working capacity), a private server.
7. Supporter pass ("Guild Patron"): a chat tag, a name color, a plate frame, a banner, a photo mode with more tools. Cosmetic only.
8. Seasonal pass: a free track and a premium track of cosmetics, same for everyone on the free track including coins and non-power items. Old season items return later or are earnable, so nobody feels punished for joining late.

### 6.2 What we never sell
Income boosts, capacity, vehicle speed, offroad, tier skips, region or gate access, Frost Key, extra volcano loot, rare spawn boosts, random crates. If someone suggests a "2x coins" pass, the answer is in this section.

### 6.3 Why this can still make money (reasoning, not a forecast)
- Cosmetic volume: a vehicle game with 16 yard slots invites showing off. Plates, paint and yard decor are visible to everyone in the same server.
- The seasonal pass gives a regular reason to buy that is tied to the story chapters.
- Private servers suit the friend groups the toll and convoys create.
- Roblox Premium engagement payouts grow with time played, so retention and monetization point the same way.
- No numbers are promised. Targets (buyer percentage, average spend) should be set after the first playtests, not guessed now.

### 6.4 What the map must provide so Robux works later (map lane does this now, costs nothing)
- Plate props with a PlateId tag and a frame slot. TrophyPad parts in the Westfield car meet lot. Yard decor attachment points exist in the yard (build lane).
- A "photo spot" at each landmark and a few free camera-friendly vistas (Smokey summit, lighthouse, Valley lodge). Cosmetics are only worth buying where people take pictures.
- A Town Square meetup place and the Speedway grandstand, so cosmetics are seen.
- A gate-safe design review: no map object ever needs a paid item to pass.
Policy note: before launch, check the current Roblox rules on paid items, odds disclosure and pass content (RESEARCH.md has the links). If paid random items are ever added, show all odds totalling 100 percent (planner rule). The recommendation is to never add them.

## 7. Release in chapters, not all at once

Building every region before shipping anything is the biggest risk. Release as seasons, which also gives the cadence from the research:
- Launch: core, Speedway, Crusher Quarry, Lake Rust, and the Old Smokey frontier (toll bridge, volcano). Story: Ledger pages 1, 2 and 4, first Guild plates.
- Season 1: Dustbowl and Widowmaker Pass. Ledger page 3. First seasonal cosmetic track.
- Season 2: Bogwater, Whiteout Valley, the Marlowe ending, Guild Jobs. Page 5.
- Then: a new chapter every season, a weekly headline every week.
The plan in MAP_FUN_PLAN.md keeps its order of work, and the launch scope is now clear: everything through Old Smokey.

## 8. What to measure in playtests (so we balance on facts)

Time to first sale (goal under 3 minutes), time to first region 2 visit (guess: 20 to 40 minutes, verify), toll usage by route (pay, Ford, Jump, story key), percent who finish the Quarry in their first session, plates found per session, how often the volcano cycle is watched, session length, return next day and next week, and the three coins-per-minute earning paths staying within 2x (ECONOMY.md). The map lane adds a DevMapStats hook that prints round-trip times per region and the grade of each road.

## 9. What changed in the plan because of this pass

- Launch scope trimmed to core plus Smokey, with Dustbowl, Bogwater and Whiteout as seasons, so there is something to ship and a reason to come back.
- Added 8 NPCs: Mayor Delphine Cho, Nell the Newsie, Pip, Dr. Hattie Bloom, Vesper Quill, Moth, Inspector Oddly, the Rusty Rascals.
- Added Garage Beacons (free fast travel for the empty truck), Region Stars, the Town Fund, Guild Jobs, and the ending reward above.
- Added the rule that Robux never touches gates, income, capacity or luck.

## 10. Open decisions for the owner and planner

1. Is launch scope through Old Smokey right, or do you want more at launch?
2. Is 5 percent the right size for the ending perks, or should both be purely cosmetic?
3. Do you want a seasonal pass at all, or only direct cosmetic sales and private servers?
4. Should the Town Fund (coin sponsoring) exist, or is it too much like a tax?

## 11. Update after the model pass (2026-12-02, supersedes sections 4, 5, 7 and 10 where they differ)

The owner answered: seasonal pass yes, daily login maybe, Town Fund only if balanced, earliest release first. I ran a model (tools/balance_sim.py) and wrote docs/MAP_LAUNCH_PLAN.md. What changed here:
- Smokey and Dustbowl income index 4.5 (4.0 failed the 1.5x trip rule), toll cap 15 percent.
- Ending perks 10 percent, capped. Real income effect under about 3 percent.
- Launch scope is the soft launch map (Westfield, Ironworks, Pine Ridge, Lake Rust, Speedway, landmarks, plates, NPC hubs). Quarry and Old Smokey are live ops, Dustbowl season 1, Bogwater and Whiteout Valley season 2.
- Seasonal pass yes, daily login yes (mostly non-coin, streak pauses, about 5 percent of a casual week).
- Town Fund not at launch. A coin cosmetics shop and late items are the sinks. Build the Town Fund only if telemetry shows hoarding (median 20-hour player over 100,000 coins with nothing to buy).
