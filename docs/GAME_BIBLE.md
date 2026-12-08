# MOTOR TYCOON: THE GAME BIBLE

Written 2026-12-08 by the planner at Parker's request: "plan every little detail so every channel knows what it is
going for and how to make the game around how it should be."

## 0. How to use this document (every channel reads this first)

This is the top of the pile. When two documents disagree, the higher one wins:
1. Parker's words in chat (always wins, then gets written here).
2. **This bible.**
3. docs/PLANNER.md "NEXT UP" (the current build order) and docs/READY_TO_RELEASE.md (the release gates).
4. The planner's build specs, in release order: LAUNCH_SPECS, UPDATE1_SPECS, UPDATE2_SPECS, UPDATE25_AND_3_SPECS,
   SEASON1_SPECS, SEASON2_SPECS, ECONOMY_CHECK (with TIMED_RUN), DETAILS_BOOK, SYSTEMS_SPEC, LIVEOPS_CALENDAR. They
   say exactly what to build for each release and were checked against the code on 2026-12-08.
5. The detailed design docs (docs/DESIGN/*, CORE_LOOP, MONEY_AND_FUN, MAP_* docs). They hold the detail; this bible
   holds the intent and the final call on anything they disagree about.
6. Everything older (MASTER_PLAN, MVP_PLAN, ECONOMY, ROADMAP, IDEAS). History, not instructions.

**Starting a run? Read in this order:** this section, section 27 (what ships when), PLANNER.md NEXT UP (what to do
now, including the launch blocker), docs/LANE_WORKLIST.md (your lane's list for each release), then the spec doc for
the release you are building.

How to work (Parker, 2026-12-08: speed and fun over process; keep only the rules that protect players):
- **Build first, ask later.** If something fits the pillars, build it. Do not stop to ask; pick the best option, build
  it, and say what you chose in one line in docs/HANDOFF.md. Questions are only for things only Parker can decide
  (money products, publishing, the game's name).
- If this bible is silent, follow the detailed doc; if that is silent too, use your judgement and keep going.
- If you change a decision recorded here, change it here too.
- Numbers here are targets. The real numbers live in src/shared/Config; tune Config toward the targets.
- The hard rules are the never list in section 14. Everything else in this bible is guidance, not a gate.

---

## 1. What the game is

### One sentence
**Motor Tycoon is Lumber Tycoon 2 for cars: you strip wrecks, haul the parts home on your own truck, process them in
your own yard, and grow from a beat-up pickup into the biggest salvage empire in the county.**

### The fantasy
You show up in a dead junk town with a rusty pickup and an empty dirt lot. Every wreck in the county is money waiting to
be pulled apart. By the end you own a yard full of machines, a garage of trucks, a wall of rare finds, and you know
every back road, barn and ravine on the map.

### Who it is for
- Main player: 10 to 16 year olds who love vehicles, tycoons and Lumber Tycoon 2, Jailbreak, Car Dealership Tycoon,
  A Dusty Trip. Most play on a phone. Sessions of 15 to 45 minutes, a few times a week.
- Second player: older players who want a slow, satisfying build-up and to show off a big yard and rare finds.
- Social shape: mostly solo or with 1 to 3 friends in the same server. Never forced to cooperate. Cooperation pays a
  little more.

### Why people will pick it (the hook on the store page)
1. **Physical hauling.** The load is real. A stacked truck bed, a wreck dragged home on a tow hook, a crate in your hands.
2. **Finds.** Every wreck can hide something rare: a chrome-plated wreck, a glowing night wreck, a buried Cadillac.
3. **Your yard.** Machines you place, cars you restore, trophies on the wall. It is yours and it stays.
4. **A big map with secrets.** Regions that look different from the horizon, NPCs with jokes, plates to find, a story
   for anyone who wants it.

### What it is NOT
- Not a racing game (races exist as side fun only).
- Not a car-dealership clicker (you never sell cars by clicking a counter; you strip, haul and restore them).
- Not an obby, not a fighting game, not a roleplay city.
- Not pay-to-win. Money can buy a little time, never the game (section 11).

---

## 2. The six pillars (every feature must serve at least one and break none)

1. **IT IS PHYSICAL.** Things you earn exist in the world: on your truck, in your hands, in your yard. A number in a
   menu is the fallback, never the goal. If a feature can be a thing you see and touch, make it one.
2. **THE HAUL IS THE HERO.** The best moment in the game is driving home with a full truck. Weight should feel like
   weight (slower, heavier handling), and arriving should feel like a payoff (sound, coins, a pile growing).
3. **THERE IS ALWAYS A NEXT THING IN SIGHT.** At every moment the player can see what to do next and what they are
   saving for: the goal line, a shop window, a gate on the horizon, a glowing wreck. No dead ends, ever.
4. **FINDS FEEL SPECIAL.** Rare things are rare, look rare (glow, colour, sound) and are earned in play. A good find
   makes the player say something out loud.
5. **YOUR YARD IS YOURS.** What you build, place, restore and display saves forever and other players can see it.
   Nothing a player earned is ever taken away by an update.
6. **FAIR.** Your progress is never lost and nobody can steal your stuff. Paying players are a little faster, never
   stronger in a way free players feel.

The tie-breaker when two pillars pull apart: **fun wins.** Pick the more fun option, as long as it does not lose a
player's progress.

---

## 3. The core loop (one way to make money, a ladder to climb)

### The loop, in the order a new player meets it
1. **STRIP.** Hold E on a wreck, crate or appliance. Each hold is one step; the last step drops the loot.
2. **HAUL.** Loot goes into your hands (carry limit) or your truck bed (cargo weight). Weight slows you down.
3. **SELL** at the Local Scrap Dealer, or **PROCESS** in your yard first (sort, press, crush) for about 30% more.
4. **UPGRADE.** Spend on the next rung: a better tool (faster strips, more loot), a bigger truck (more per trip), a
   machine (more value per load), a bigger yard.
5. **CLIMB A TIER.** Lifetime earnings open the next tier: new shop items, new regions, bigger wrecks.
Then repeat with better gear, farther out, for rarer finds.

Everything else (contracts, convoys, events, towing, restoring, building, rolls, auction, races, secrets, story) is a
**side loop**. Side loops pay on top of the core loop. None of them is a different way to start the game, and none of
them is shown to a player in their first 15 minutes (section 4).

### The loop by time scale (each one must have all four of: a verb that feels good, a short lap, visible feedback,
a visible next step; see docs/GAME_LOOPS_AND_FUN.md for the fun rule)
| Scale | Loop | Lap length | The payoff the player sees |
|---|---|---|---|
| 30 s | Strip one object | 3 to 6 holds | sparks, a ding per step, a "Stripped! +loot" toast, loot in hands |
| 2 to 5 min | Fill the truck and sell | one trip | the bed fills up visibly, coin burst and cash sound at the Dealer |
| 10 to 20 min | Buy the next rung | a few trips | the goal line ticks to the next item, the new item is shiny and used at once |
| 30 to 60 min | Reach a tier / open a region | a session | tier banner, a new region on the horizon becomes reachable |
| A week | Collect | several sessions | Codex pages fill, plates found, a restored car, a trophy wall |
| A season | Big goals | 6 to 8 weeks | season pass track, a new region, a new story chapter |

### The main ladder (what the goal line and the Guide marker point at)
Built: Config/ToolLadder.luau, Config/NextUpgrade.luau. Prices are test values; Config is the truth.
| Step | Thing | Where | Price | Tier | Why the player wants it |
|---|---|---|---|---|---|
| 1 | Cutting Torch | Miller's Hardware | 150 | 0 | one step fewer on every wreck (first "I'm faster now" moment) |
| 2 | Utility Trailer | County Trailer Sales | 350 | 0 | double the haul per trip |
| 3 | Sorting Conveyor | Ironworks Equipment | 400 | 0 | first yard machine: sort scrap for more money |
| 4 | Metal Press | Ironworks Equipment | 900 | 0 | bundles (+30%), physical crates in the yard |
| 5 | Plasma Cutter | Miller's Hardware | 2,500 | 1 | +25% common loot |
| 6 | Heavy-Duty Pickup | Westfield Motors | 4,000 | 1 | 1,400 cargo weight |
| 7 | Dismantle Bay / Tow Truck | Ironworks / Motors | 1,500 / 4,500 | 1 | tow a whole wreck home, strip it at +25% |
| 8 | Hydraulic Shear | Miller's Hardware | 40,000 | 2 | 2 steps fewer, +50% loot |
| 9 | Flatbed, Mud Crawler, Forklift | Motors | 50,000 / 9,500 / 5,200 | 2 | specialist trucks for far regions |
| 10 | Demolition Rig | Miller's Hardware | 300,000 | 3 | double loot |
| 11 | Industrial Shredder | Miller's Hardware | 600,000 | 4 | 3 steps fewer, x3 loot |
| 12 | Wrecking Crane | Miller's Hardware | 2,000,000 | 5 | 3 steps fewer, x4.5 loot |
Prices above were read from Config/Shops.luau on 2026-12-08 (CORE_LOOP.md has older numbers; Shops wins).
Rules: the best tool you own counts automatically. Steps never drop below 2. Rare finds are never multiplied by tools.
Each rung must feel different in the hands within 10 seconds of buying it (faster, bigger, louder, shinier).

### Tiers (Config/Progression.luau is the truth: 1,500 / 60,000 / 300,000 / 800,000 / 2,500,000 lifetime earned)
| Tier | Target play time to reach it | What it opens (gameplay, not just stats) |
|---|---|---|
| 0 | start | Westfield, Open Country roadside wrecks, starter field, Scrap Dealer, Torch, Trailer, Conveyor, Press |
| 1 | 10 to 15 min | Heavy Pickup, Off-Road 4x4, Tow Truck, Dismantle Bay, Plasma Cutter, Ironworks locked scrapyard, contracts |
| 2 | about 1 hour | Flatbed, Mud Crawler, Forklift, Hydraulic Shear, Apex Engine, Crusher Quarry, convoys, Pine Ridge deep trails |
| 3 | 3.5 to 4 hours | Demolition Rig, Monster Tires, Old Smokey (toll bridge), restoration projects, Magnate title |
| 4 | about 10 hours | Industrial Shredder, The Dustbowl, heavy recoveries (winch), collector restores |
| 5 | 25 to 30 hours | Wrecking Crane, Bogwater and Whiteout Valley, the legendary chase, the story ending |
After tier 5 the goals are collection, the perfect yard, the full restore hall and the season pass, not more tiers.
**Pacing rule:** a tier should take about 3 times as long as the one before it. Never more than 4 times.
**Region rule:** a new region must pay about 1.5 times the best closer region for the same time spent, after travel,
and never more than 3 times the region before it (docs/MAP_BALANCE_AND_ROBUX.md 3.1, 3.2).

---

## 4. The player journey, minute by minute

The first 15 minutes decide whether a player ever comes back. Roblox ranks games by how many first-time players leave
in the first minute and the first three. Build and test the first session against this table.

### Session 1
| Time | What happens | What the player sees and hears | Rule |
|---|---|---|---|
| 0:00 | Spawn in Westfield next to the starter field | goal line "Hold E on a crate to dismantle it", the Guide arrow, a crate 10 studs away | no menu, no popup, no text wall |
| 0:10 | First strip (2 holds) | sparks, ding per step, "Stripped! +5 Mixed Scrap", objective complete +$25 | the first action must succeed |
| 0:45 | Strip 2 or 3 more objects on foot | carry bar fills ("Carry 40/60") | walking distance under 20 s |
| 1:30 | First sale at the Local Scrap Dealer | coin burst, cash sound, celebration (first sale only) | first sale inside 2 minutes (measured 90 s) |
| 2:00 | Goal line: "Get your free pickup at the Starter Garage" | the pickup spawns with your name on the plate | the truck is the second "wow" |
| 3:00 | Drive to Open Country roadside wrecks, strip a Car Wreck | bigger loot, the bed fills | the first drive is short and safe |
| 5:00 | Second sale, a lot more money | bigger coin burst | the loop is learned |
| 6:00 | Buy the Cutting Torch (150) | the next strip has one fewer step | first upgrade inside 8 minutes |
| 8 to 12 | Trailer or Sorting Conveyor, first yard visit | your yard with your name, place your first machine | the yard is the third "wow" |
| 12 to 15 | Tier 1 banner | new items in the shop windows, a new road on the map | first tier inside 15 minutes |
| 15 to 30 | First contract appears on the board, first event banner | side loops start to show themselves | reveal schedule below |

### Reveal schedule (side loops show up when they are first useful, never as day-one menu items)
| Side loop | First shown when | How it shows |
|---|---|---|
| Codex | first rare or new material | toast "New Codex entry", the button pulses once |
| Paint | first purchase of a truck | button appears next to Yard |
| Contracts | tier 1 | the board lights up, goal line mentions it once |
| Events (spill, pileup, Scrap Rush) | tier 1 or 20 minutes played | banner and a beacon on the horizon |
| Daily streak | second session | small claim window on join, one tap |
| Towing and Dismantle Bay | owning a Tow Truck or tier 1 | goal line step |
| Convoys | tier 2 | the convoy board shows a progress bar |
| Night, storm, ghost, radio wrecks | they just happen in the world | the world itself (glow, weather, a voice on the radio) |
| Story NPCs | walking past them | a "!" over their head, never a forced dialogue |
| Restoration, building, recipes, rolls, auction | tier 2 or later, when their flags turn on | one goal line step each, then they are just there |
| Mastery / skill ranks | after launch (section 16) | not at launch |

### Sessions 2 to 10 (what a returning player should feel)
- **Session 2:** "My stuff is still here." Daily streak claim, machines finished while away (show what they made), goal
  line picks up exactly where it was. First event seen.
- **Sessions 3 to 4:** tier 2. The first region trip that feels like an expedition (Pine Ridge trails or Crusher
  Quarry). First tow home. First rare (blue) find.
- **Sessions 5 to 7:** a yard that looks like a business (3 to 5 machines, a bundle crate stack, a showroom shelf).
  First convoy with strangers. First night or storm wreck.
- **Sessions 8 to 10:** tier 3, Old Smokey, the first restoration project, a title over your head, a Codex group done.
By session 10 the player should have one long goal they chose themselves (a full restore hall, a perfect yard, the
story, the Codex, the leaderboard). The game's job is to offer all of them and let the player pick.

---

## 5. Every system: its job, its state, its rule

State: LIVE = on in the game today. FLAG OFF = built, switched off in src/server/Flags.luau. PLANNED = designed only.
"Launch" says whether it is on for the public release (section 16).
| System | Job in the game | State | Launch | The rule it must keep |
|---|---|---|---|---|
| Salvage (strip steps, rare drops) | the core verb | LIVE | yes | first action always succeeds; rare finds never multiplied |
| Carry and cargo weight | makes the haul physical | LIVE | yes | weight always slows you; over-limit loot is never silently deleted |
| Scrap Dealer, selling | the cash-out | LIVE | yes | coin burst and sound on every sale |
| Tool ladder | the main upgrade path | LIVE | yes | best tool counts; steps never under 2 |
| Trucks and trailer | capacity, the haul | LIVE | yes | nobody else can drive or hook your vehicle |
| Yard plot, machines, chains | your base, value-add | LIVE | yes | placements save; machine jobs finish while you are away |
| Physical bundle crates | hauling feel for processed goods | LIVE | yes | crates never leave the owner; returned to inventory on leave |
| Tiers and progression | long ladder | LIVE | yes | tied to lifetime SALE earnings (bonuses do not count) |
| Objectives, goal line, Guide arrow | always a next thing | LIVE | yes | one line, one arrow, never a list of chores |
| Codex, titles, trophies, showroom wall | collection and status | LIVE | yes | first-time rewards pay once per profile |
| Mutations (Sun-Bleached, Chrome, Flood, Frost) | rare variants of normal wrecks | LIVE | yes | loot lift under 20% overall; never in contracts |
| Weather, day and night | variety, conditions for rares | LIVE | yes | weather never blocks the core loop |
| Night, Storm, Ghost, Radio wrecks, Sinister | special finds | LIVE | yes | per-server salt; payout caps (Sinister 1500 once, then 300, 3 a day) |
| Buried Cadillac, barn find | secrets | LIVE | yes | clue in the world; reward cosmetic or one-time |
| Contracts | direction, steady extra pay | LIVE | yes (tier 1) | pay 1.3 to 1.6 x raw value, never more |
| Convoys | co-op big orders | LIVE | yes (tier 2) | split by delivered weight; offline credit paid on rejoin |
| Events and Scrap Rush | surprise, server moments | LIVE | yes (tier 1) | participation bonus, never a loss for missing it |
| Towing and Dismantle Bay | the "whole tree" haul | LIVE | yes | despawned wrecks free the hook; event wrecks cannot be towed |
| Daily streak | day 1 and day 7 return | LIVE | yes | missing a day pauses, never resets |
| Friends bonus | play with friends | LIVE | yes | +5% sales per friend, max +15% |
| Sprint with stamina | movement feel | LIVE | yes | server speed cap |
| Ledger and anti-cheat flags | every coin logged | LIVE | yes | the only code that changes money |
| Rate limits and validation | exploit safety | LIVE | yes | every remote and prompt wrapped (tools/audit_remotes.ps1) |
| Part rarity and condition (V2-1) | every strip can surprise | FLAG OFF | Update 1 | odds shown in docs; pity, never paid |
| Physical parts (V2-3) | "cars are the trees" | FLAG OFF | Update 1 headline | caps, despawn, no dupes in 30 trials |
| Wreck classes (V2-14) | tree species | FLAG OFF | Update 1 | each class a different look, step count and part list |
| Restoration Bench (V2-10) | long goal: build a car | FLAG OFF | Update 2 | cancel returns parts |
| Building pieces (V2-9) | yard expression | FLAG OFF | Update 2 | own plot only, 400 piece cap |
| Recipes (V2-11) | parts become upgrades | FLAG OFF | Update 3 | consumed once |
| Garage keys (V2-15) | barn and locked garages | FLAG OFF | Update 3 | one per player per respawn window |
| Winch and recovery jobs (V2-12) | solo rescue, open shortcuts | FLAG OFF | Update 3 | solo-first; pay from the world, never from players |
| Plot access lists (V2-8) | friends in your yard | FLAG OFF | Update 2 | trusted players drive only (Q41) |
| Car meshes (C-2) | real-looking trucks | FLAG OFF | as soon as ids exist | falls back to the plain body on any error |
| Tow ratings (C-1) | vehicle choice matters | FLAG OFF | with more tow vehicles | under-rated vehicles refused with a clear reason |
| Gold Bolts and rolls | premium currency, crates | FLAG OFF | after soft launch | odds shown, PolicyService checked |
| Auction house | trading for coins | FLAG OFF | after a 2-account test | dupe-safe order (ROLLS_AUCTION_PREMIUM 4) |
| Season pass, Foreman pass | income for the game | PLANNED | after soft launch | section 11 |
| Story NPCs, Ledger pages, plates | optional story, collection | partly built (map lane) | core NPCs yes, plate hunt held (Q30) | every gate has pay, skill and story keys |
| Frontier regions | big map | behind Flags.frontier | no (seasons) | a region opens only after drive, eye, phone and rescue checks |
| Stunt Park, Speedway | fun with no reward | LIVE (map) | yes | must be fun with zero pay |
| Mastery skill ranks | long-term small perks | parked (branch wip-mastery) | after launch | section 19, decision 1 |

---

## 6. Economy (targets every balance change aims at)

The numbers live in Config. tools/balance_sim.py and tools/economy_v2_sim.py model them; the Ledger and [Pace] logs
measure real play. Tune from real play when it exists; tune from the sims only until then.

### Targets
| Measure | Target | How we check |
|---|---|---|
| First sale | under 2 minutes (hard limit 3) | [Pace] log, stranger test |
| First purchase | under 8 minutes | [Pace] log |
| Tier 1 / 2 / 3 / 4 / 5 | 12 min / 1 h / 3.5 to 4 h / 10 h / 25 to 30 h | balance_sim, then real fresh-profile runs |
| Starter income | 60 to 90 coins per minute in Westfield with bare hands, about 125 with the Cutting Torch | [Pace] log |
| Income curve (one player, good play) | tier 0 ~125, tier 1 ~660, tier 2 ~925, tier 3 ~1,300, tier 4 ~1,800, tier 5 ~2,500 coins per minute (+40% a tier, rule 23.7) | tools/planner/pace_model.py, then [Pace]; see ECONOMY_CHECK.md |
| Side loops vs the core loop | every money path within 2 x of strip-and-sell at the same tier | Ledger totals by kind |
| Rare (blue) finds | 1 to 4 per hour | telemetry rare_found |
| Epic per 3 hours / Legendary per 10 hours | 0 to 2 / 0 to 2 | telemetry |
| Hoarding | a median 20-hour player should never sit on more than about 5 tier-prices with nothing to buy | Ledger balance samples |

### Money in (sources, Ledger kinds)
sell (the backbone, at least 60% of all coins earned), contract, event, codex, objective, barn, sinister, rush,
convoy (as contract), daily. Bonuses (codex, objective, barn, event, daily) never count toward tiers; only sales and
contract/convoy deliveries do.

### Money out (sinks, so coins always mean something)
tools, trucks, trailer, machines (each extra copy costs 25% more), yard expansions, paint and cosmetics bought with
coins, the Old Smokey toll (a choice, never above 15% of a load's value), auction fee (10%, burned), repair after a hard
crash (planned, small and capped), restore costs (planned). Late game: decor, showpieces, the Town Fund only if
hoarding shows up in telemetry.

### Rules
1. The server computes every payout from server state. No client number is ever trusted.
2. No path out-earns strip-and-sell by more than 2 times at the same tier. If one does, it gets tuned down, not the
   others up.
3. Pay comes from the world (wrecks, contracts, events), never from other players, so nothing can be farmed between
   accounts.
4. No visible "daily cap" walls. Limits are natural (respawn timers, travel, truck size). Caps exist only on one-off
   jackpots (Sinister) and they are shown in the toast.
5. Every price change goes in the patch notes "Economy" section with the reason.
6. Never take coins or items away from players to fix a balance mistake. Adjust going forward; give a small make-good
   if needed.

---

## 7. The world

The map lane owns the world (docs/MAP_LANE.md, MAP_STYLE.md, MAP_FUN_PLAN.md, MAP_STORY.md). This section fixes what
each place is FOR so the map, build and art lanes aim at the same thing. **The region list below is the only official
one.** The older 7-zone list in DESIGN/PASS_AND_DAILIES.md and ZONES_AND_PROCESSING.md (Open Country, Docks,
Highlands) is retired; where those docs say "Docks" read Ironworks warehouses, where they say "Highlands" read
Whiteout Valley.

### Regions (in the order a player reaches them)
| Region | Opens at | Its job | Signature look (from far away) | Unique hook | Launch |
|---|---|---|---|---|---|
| Westfield | start | hub: sell, buy, spawn, yards, tutorial | brick shop street, Scrap Dealer junk heap | everything within a 20 s drive | yes |
| Open Country | start | first drive, roadside wrecks | open green fields, fences, power poles | safe, quick wrecks between towns | yes |
| Ironworks District | tier 0 to drive, tier 1 for the locked yard | machines, contracts, the next rung | smokestacks, foundry glow, warehouses | industrial wrecks, locked scrapyard | yes |
| Pine Ridge | tier 0 to drive, best at tier 1 to 2 | first expedition, barns, trails | dark pines, sawmill, fire lookout | barn find, burnt barn clue, merchant clearing | yes |
| Lake Rust | tier 0 to 1 | calm side trip | rusty pier, teal water, reeds | Flood-Soaked finds, island secret | yes |
| Salvage Speedway | any | pure fun: laps, drift | tire walls, arch, stand | lap timer (planned), trophies | yes |
| Stunt Park | any | pure fun: jumps | half pipe, the Big One ramp | best-jump number (planned) | yes |
| Crusher Quarry | tier 2 | heavy wrecks, engine blocks | a huge buff-coloured pit | the Deep Cut | Update 1 (live ops) |
| Old Smokey | tier 3 | late region, volcano cycle | glowing peak, embers, slag | toll bridge (three keys), Slag-Cast finds | Update 2 |
| The Dustbowl | tier 4 | classics, ghost town | tan desert, motel neon | Sun-Baked finds, Ledger page 3 | Season 1 |
| Bogwater | tier 5 | tow work, overgrown rares | green-brown swamp, boardwalk | Granny Mire's tow-outs | Season 2 |
| Whiteout Valley | tier 5 | the ending | white-blue peaks, ski lodge | Frost Key, Marlowe, frozen rares | Season 2 |
A region "opens" by tier for its loot tables; its gate always has three keys (pay, skill, story, MAP_STORY.md).
A region ships only when it passes: drive test with the Starter Pickup and the expected truck, MapAudit ALL PASS, a
by-eye walk, a phone check, and rescue from every drop (Q25, Q26). Until then Flags.frontier keeps its roads closed.

### World rules (every lane)
1. From any decision point you can see a landmark. Nobody gets lost and quits.
2. Every pit, ravine and ramp has a way out (rescue volumes). Nothing traps a truck for good.
3. One small surprise per minute of driving (a sign joke, a train, a balloon, a wreck in a tree).
4. Two ways to do any common trip: a short risky road and a long safe one.
5. Travel is never dead time: radio, roadside salvage, rest stops, scenery. A trip of more than 90 s must have
   something to do or see on the way.
6. A pause place in every region (bench, fire, bleachers) that is worth a screenshot.
7. Map budget: under 30,000 parts, 1,500 per chunk, 40 lights (MapBudget). Phones come first.

### Story (optional, never in the way)
"The Last Haul": the Haulers' Guild fell apart when boss Marlowe Finch vanished with the Master Ledger. You are the
first hauler in years. Five Ledger pages held by NPCs, 40 Guild plates with one-line lore, an ending with a cosmetic
choice. Tone: dry, warm, a little silly. Short lines. Nobody gives a speech. Full cast and text: MAP_STORY.md and
Config/Story.luau. A player who never talks to anyone must lose nothing but the jokes.

---

## 8. Vehicles

### The vehicle triangle
Every vehicle trades **capacity** (cargo weight, bed size), **reach** (speed, off-road, mud) and **work** (tow
rating, special tools). No vehicle is best at all three. A paid or season vehicle is a sidegrade: same total budget as
a free vehicle of its tier, different shape.

### Roster at launch (Config/Vehicles.luau is the truth)
| Vehicle | Tier | Price | Role |
|---|---|---|---|
| Starter Pickup | 0 | free (Starter Garage) | all-rounder, 600 cargo |
| Utility Trailer | 0 | 350 | hitch it, double the haul, slower in turns |
| Heavy-Duty Pickup | 1 | 4,000 | capacity (1,400) |
| Off-Road 4x4 | 1 | 3,200 | reach: mud, trails, Pine Ridge |
| Tow Truck | 1 | 4,500 | work: tows whole wrecks to the Dismantle Bay |
| Flatbed Truck | 2 | 50,000 | capacity plus crates, far regions |
| Mud Crawler | 2 | 9,500 | reach: Bogwater, deep mud (raise to tier 3 when tier 3 to 5 content lands) |
| Forklift | 2 | 5,200 | yard work: crates and bundles, 2,000 lift |
More vehicles (about 55 designed in DESIGN/VEHICLE_ROSTER.md) arrive one or two per update, never ten at once, each
with a reason to exist in the triangle. Real car meshes (C-2, assets/meshes/cars) replace the plain bodies when the
ids are imported; the plain body stays as the fallback forever.

### Driving rules
- Arcade, not simulation: easy to drive on a phone, hard to flip, no fuel.
- Weight matters: a full bed is up to 35% slower; mud is slower unless off-road rated.
- Crashes cost time, never items (a rollover never deletes cargo or the truck). A small repair cost after a hard crash is
  allowed later (R1), capped and cheap.
- Only the owner (and later trusted players, Q41) can drive or hook a vehicle.
- Garage recall: a free way to get your truck back to you, so a lost truck never ends a session.

---

## 9. The yard (your base)

- Every player gets a plot in Westfield's yard ring (Config/Yard), 12 x 12 cells, expandable twice (14, 16).
- Place machines on the grid; neighbouring machines chain (output feeds input, 20% faster). Machine jobs save and finish
  while you are away; on return the player sees what finished.
- Physical bundle crates drop in the yard; carry them, stack them, load them.
- Showroom wall: 4 shelves for rare finds. Barn classic on display after restoration. Trophy pads.
- Building pieces (Update 2) let players add walls, ramps, a garage, signs, up to 400 pieces, own plot only.
- Visitors can walk your yard and look; only you (and trusted players for driving) can use anything (Update 2, PP).
- A player's yard must look like THEIRS from 50 studs away: name sign, paint colour on the sign, their machines, their
  shelf. This is what friends screenshot.
- The yard never resets. No prestige wipe, ever.

---

## 10. Finds, rarity and collection (the "rare woods")

### Rarity ladder (one look for every rare thing in the game)
| Rarity | Colour | Glow and sound | How often |
|---|---|---|---|
| Common | grey | none | most drops |
| Uncommon | green | soft ding | every wreck or two |
| Rare | blue | faint glow, bright ding | 1 to 4 per hour |
| Epic | purple | glow plus sparkle, short fanfare | 0 to 2 per 3 hours |
| Legendary | gold | beam visible from far away, server-wide chime with your name | 0 to 2 per 10 hours |
Every lane uses these colours for anything rare: part glow, toast text colour, Codex rows, auction listings, crate odds.

### What counts as a find
Rare materials (Chrome Trim, Gold Wire, Vintage Badge, Spectral Chrome), mutated wrecks, conditional wrecks (night,
storm, ghost, radio), Sinister grade, barn finds, buried finds, plates, Ledger pages, and with Update 1, part rarity on
every strip. Odds are rolled on the server, seeded per server, with a pity rule (no paid luck, ever).

### Collection
- The Codex: every material, salvage type, mutation, conditional find and secret. First entry pays a small bonus;
  groups pay a milestone; entry counts unlock cosmetics (Collector Gold paint at 10).
- Titles over your head (Hauler, Archivist, Rare Hunter, Insider, Magnate, Last Hauler...).
- Trophies, the showroom wall, the restore hall (Update 2).
- Codex conditions text is shown once known ("Night", "Rain or storm"), so a player learns where to hunt.

---

## 11. Money for the game (Robux)

Parker decided on 2026-12-04: light pay-to-win is OK, a rare paid currency (Gold Bolts), a season pass, rolls with
shown odds, and an auction house. This bible turns that into hard limits so it never ruins the game.

### What can be sold
| Product | What it gives | Limit |
|---|---|---|
| Foreman game pass | machines and restoring 25% faster, truck bed 25% bigger, one extra machine job | never more than 25% on anything |
| Season pass (premium track) | cosmetics, some Gold Bolts, the Season Vehicle (a sidegrade) | everything has a free path, usually slower |
| Gold Bolt packs | Bolts for rolls and cosmetics | Bolts never turn into coins, never trade |
| Rolls (Parts, Paint crates) | one item, odds shown before rolling | PolicyService checked; pity shown with the odds |
| Cosmetics (paint, plates, horns, underglow, yard decor) | looks | no stats |
| Private servers | play with friends | normal price |

### Never sold
2x coins or any coin multiplier, coins for Robux, tier skips, region or gate access, story keys, luck or rare-spawn
boosts, a vehicle that out-earns the best free vehicle of its tier, paid-only zones, paid-only story. If anyone suggests
one of these, the answer is in this line.

### How it is sold
- A Shop button the player opens. No pop-ups that push a sale, no "limited time" countdown on the first day.
- Nothing is for sale until the soft launch gates pass (section 16). Launch ships with no Robux products except
  private servers. The Foreman pass and cosmetics come first, rolls and Bolts later, the auction last (needs a
  two-account test on a published place).
- Parker creates every product in Creator Hub and picks prices. No lane creates products or touches payments.
- Every purchase is granted on the server with a receipt check, logged in the Ledger, and idempotent.
- Before turning rolls on: the Maturity and Compliance questionnaire must say the game has paid random items and trading.

### Why it will still earn
Players show off what other players can see: paint, plates, yard decor, restored cars, titles. Friend groups buy private
servers. The season pass gives a reason to buy every 8 weeks. Roblox Premium payouts grow with playtime, so a game that
keeps players earns even from players who never buy.

---

## 12. Playing with other people

- Solo is always complete. Nothing requires another player.
- Together pays a little more: friends bonus (+5% per friend, max +15%), convoys (split by weight), events
  (participation bonus grows with players), co-op winch later (both get a small bonus, pay from the world).
- Nobody can grief: you cannot take another player's loot, crates, truck or machines. Shared world loot (events) is
  first come, but event bonuses go to everyone who took part.
- Visible status: titles over heads, paint, plates, yards, the showroom wall. The weekly haul board (later).
- Talking: Roblox chat only. No custom free-text anywhere except plate text, which must go through the text filter.
- Trading only through the auction house (when on), never direct player-to-player swaps (scam magnet).

---

## 13. How it should look, sound and feel

### Feel (the "juice" standard, every lane)
Every player action gets, within 0.1 seconds: a sound, something that moves on screen, and a number or word if money
or loot changed. Checklist for any new action:
- Press: the prompt fills, a tool sound plays.
- Success: a ding or thud, particles (sparks for strips, coins for sales, dust for drops), a short toast.
- Money: the money counter counts up, never jumps.
- Big moments (first sale, tier up, rare find, legendary): a bigger celebration, and it happens only for that moment.
- Failure: a short honest reason ("This haul weighs 595 and your truck has room for 56"), never a silent nothing.

### Art (MAP_STYLE.md is the detailed guide)
- Chunky, stylized, low-poly. Big readable shapes, no tiny detail that vanishes on a phone.
- Warm, slightly dirty colours. Nothing pure white or pure black. Wear is colour (rust, soot, hazard stripes), not parts.
- Each region owns a small palette and a silhouette you can name from far away.
- Rare things glow in their rarity colour (section 10). Nothing else in the world glows those exact colours.
- Vehicles: chunky, friendly, slightly cartoon trucks; the art lane's mesh kit (assets/meshes/cars) is the target look.
- Every asset is made by us or comes from a source allowed in docs/ASSET_POLICY.md. No Toolbox scripts. Ever.

### Sound
- Every tool, machine and vehicle has its own sound; trucks rumble louder with a heavier load.
- Sales sound like money (register, coins). Rare finds have a rising sting by rarity.
- Ambient bed per region (town chatter, foundry hum, forest wind, lake water, volcano rumble).
- Volume sliders for music, effects and ambient. Nothing loud plays without a player action except world events.
- Only sounds the owner's account can use (docs/CONTENT/AUDIO_IDS.md). An unapproved id is a bug.

### UI
- Phone first. Every button at least 44 px, nothing over the thumbstick (bottom-left) or jump button (bottom-right).
- Always on screen, and nothing else: money, the goal line (top), carry and truck load (bottom), a small row of
  buttons (Yard, Codex, Paint, Shop when on). Everything else opens from a button and closes with one tap.
- One accent colour per job: green for money and go, yellow for the goal line, blue for info, red only for danger.
  Rarity colours are reserved for rarity.
- Text: short, plain, friendly. Numbers with thousands separators. No jargon, no all-caps sentences.
- Controller: every menu reachable with the D-pad, a visible highlight, stacked prompts reachable (Q27).
- Accessibility: a reduced-motion setting turns off camera shake; colour is never the only signal (icons and words too).

### Voice and writing
Dry, warm, a little silly. Like a tired mechanic who likes you. Short sentences. Jokes about scrap, mud and bad bridges.
No sarcasm at the player, no swearing, nothing scary for a 9-year-old. Plate lines under 120 characters.

---

## 14. The "never" list (stop and ask before doing any of these)

1. Never lose a player's progress. No change ships that can wipe, roll back or overwrite a save. Migrations only add.
2. Never trust the client for an amount, an owner, a position used for pay, or a cooldown.
3. Never sell coins, coin multipliers, luck, access or story (section 11).
4. Never add a remote or prompt without RateLimit and validation (tools/audit_remotes.ps1 must stay OK).
5. Never publish to the live game, release publicly, enter credentials or spend money. Only Parker does that.
6. Never use Toolbox scripts or assets outside ASSET_POLICY.md. Never copy another game's code or art.
7. Never add a feature without a flag in Flags.luau that turns it fully off.
8. Never hard-code a tunable number in a service. It goes in Config.
9. Never reset or wipe yards, tiers or collections for a "prestige" system.
10. Never show a new player more than one goal at a time in their first 15 minutes.
11. Never put a gate in front of the core loop (strip, haul, sell, buy) for any reason.
12. Never claim something works without testing it. HANDOFF says VERIFIED or NOT verified, honestly.
13. Never delete or reset another lane's uncommitted work.
14. Never ship a region before it passes the region checks (section 7).

---

## 15. How the code is built (rules for the build lane and anyone touching src/)

- Rojo, Luau. Run stylua, selene and the build before pushing (they take seconds and CI checks them anyway).
- Services in src/server/Services, pure rules and numbers in src/shared/Config. Keep module names unique (CI keys on
  file names).
- Saves: new data goes in optional fields; bump the schema and add a migration only when a shape really changes.
- Money through Ledger.source/sink, prompts through RateLimit.connectPrompt, remote arguments through Validate. These
  are one-line calls, not extra work.
- Studio-only dev hooks behind RunService:IsStudio().
- Performance: phones first. Aim for 60 fps on a mid phone in Westfield with a full server; cap and despawn loose
  physical objects.

---

## 16. The road to launch and after

### Where we are (2026-12-08)
The core loop and most side loops are built and tested solo in Studio. Release gates (READY_TO_RELEASE.md) are the
blocker: Gate 1 needs a real published-server rejoin test, Gates 2 to 4 need people (a stranger's first 10 minutes,
a real phone and controller, two players), Gate 5 is Parker's admin.

### Priority stack (every lane, every run: do the highest thing you can)
1. Anything that can lose progress or money (save bugs, dupes, exploits).
2. Gate items in READY_TO_RELEASE.md that a lane can do alone.
3. First-15-minutes polish (section 4): clarity, juice, the reveal schedule.
4. Phone and controller fixes.
5. The launch juice pack (decision 6 below).
6. Update 1 work behind flags (physical parts, rarity, wreck classes, Quarry).
7. Everything else in PLANNER.md order.
Feature work that would delay a gate waits.

### Launch (v1.0), the content list
Core loop, tool ladder, trucks to tier 2 plus the Mud Crawler, yard and machines with chains, bundles, towing and the
Dismantle Bay, contracts, convoys, events and Scrap Rush, weather and night, mutations, special wrecks and secrets
(barn, buried Cadillac, ghost car, radio), Codex, titles, trophies, showroom wall, daily streak, friends bonus, sprint.
Regions: Westfield, Open Country, Ironworks, Pine Ridge, Lake Rust, Speedway, Stunt Park.
Robux: private servers only.
Plus the launch items from section 22.11 (combo, full-load stamp, truck feel, personal bests, stats, badges, map,
codes, group perk, performance upgrades, settings, tips).

### Release steps
1. All gates green. 2. Experience Betas (select audience, no Home recommendations) for 1 to 2 weeks.
3. Soft launch checks (LAUNCH.md Phase 3): zero unexplained wallet jumps, save failures under 0.1% of sessions, 60% of
   new players reach their first sale. 4. Public release on a Saturday at 2 PM US Central with a Scrap Rush.

### After launch (one update a week, a big one each season)
**The full, combined list of what goes in each release is section 27 (it adds Update 2.5 and moves later dates by
about a week).**
| When | Headline | Also |
|---|---|---|
| Week 1 | hotfixes only | watch saves, funnel, cash per hour |
| Week 2 | onboarding fixes from the funnel | first economy tuning, patch notes |
| Week 3 to 4 | **Update 1: Cars are the Trees** (part rarity, physical parts, wreck classes, Crusher Quarry) | Foreman pass, cosmetics shop |
| Week 5 to 6 | **Update 2: Build and Restore** (Restoration Bench, building pieces, plot access lists, Old Smokey) | Gold Bolts, Paint and Parts crates |
| Week 7 to 8 | **Update 3: Recovery** (winch and recovery jobs, garage keys, recipes, more tow vehicles) | auction house after the two-account test |
| Season 1 (about week 9) | The Dustbowl, Ledger page 3, season pass 1 | 3 new vehicles, skill ranks (Mastery) |
| Season 2 | Bogwater, Whiteout Valley, the Marlowe ending, Guild Jobs | season pass 2 |
Every week between: a weekly rotation (featured wreck, double Codex, storm weekend), under 2 hours of work.
One week off every 6 to 8 weeks. Hotfixes on weekdays only.

---

## 17. How we know it is working (numbers to watch after launch)

| Measure | Healthy | Worry below |
|---|---|---|
| New players who leave in the first minute | under 20% | over 30% |
| Reach first sale | over 80% | 60% |
| Day 1 return | 25% or more | 15% |
| Day 7 return | 8% or more | 4% |
| Average session | 20 minutes or more | 12 minutes |
| Save failures | under 0.1% of sessions | any wallet jump the Ledger cannot explain |
| Payers (after products are on) | 1 to 3% of players | measure before judging |
Rule: when a number is bad, fix the earliest step of the journey that leaks players first. New content never fixes a
leaky first 10 minutes.

---

## 18. How the channels work together

| Lane | Owns | Never touches |
|---|---|---|
| Planner | this bible, PLANNER.md, QUESTIONS.md answers, DESIGN docs, balance sims, art generation tools | gameplay code on main (except docs and tools) |
| Build | src/server (except World), src/client, src/shared Config (except map configs), tests, HANDOFF.md | world geometry files, map configs |
| Map | src/server/World, Config/Regions, Roads, Landmarks, MapBudget, Story text, MAP_STATUS.md | gameplay services, economy numbers |
| Art | assets/, tools/art, docs/CONTENT | code |
Shared rules:
- Read order at the start of every run: this bible (sections 0, 14, 16 at minimum), then PLANNER.md NEXT UP, the
  newest HANDOFF.md section, open QUESTIONS.md entries for your lane.
- Studio is one-at-a-time: take docs/STUDIO_LOCK.md (commit and push it), release it when done. A lock older than 30
  minutes is stale. Computer-use access expires after 2 hours idle; ask Parker to re-approve, do not work around it.
- Git: pull with rebase before work, small commits, push after each item. Commit messages end with the attribution
  lines from the session.
- Every item ends with a HANDOFF section: Built / VERIFIED / NOT verified / Next. Honest.
- A question that needs Parker goes in QUESTIONS.md with a proposed default; if nobody answers, the default is used and
  the choice is logged.
- Definition of done for any item: built behind a flag, numbers in Config, lint and tests green, tried in Studio with
  the real remotes and prompts where possible, QA_CHECKLIST lines added, HANDOFF written, pushed.

---

## 19. Decisions made in this bible (2026-12-08, planner, Parker said "you decide")

1. **Mastery (wip-mastery branch).** Not at launch. It comes back in Season 1 as **Skill Ranks**: four skills
   (Salvage, Hauling, Processing, Exploring), ranks earned from lifetime counts, each rank gives a title and a badge,
   and small perks capped at 10% total (not 25%). Reason: the tool ladder already is the power ladder; a second power
   ladder at launch muddies "one way to make money". The branch is reference code only; do not merge it as is.
2. **Q52 side activities in the first hour.** Yes, hold them back. The reveal schedule in section 4 is the rule. Build
   order: the next-rung HUD line first, then the reveal schedule.
3. **Q53 loot that is too heavy at high tool tiers.** The final strip step never fails for weight. What does not fit
   in hands or the truck drops as a personal loot pile beside the wreck (only you can take it, loads with F like a
   crate, shows its weight). If left for 10 minutes it goes to your inventory. Nothing is ever lost. A bigger truck is
   still the better way.
4. **Q34 and Q50 pacing.** The targets are section 3 and section 6. Change no numbers until one timed fresh-profile run
   exists ([Pace] log); then tune once, in one commit, toward these targets. Code thresholds stay as they are
   (1,500 / 60,000 / 300,000 / 800,000 / 2,500,000).
5. **Regions.** The section 7 list is official. "Docks" and "Highlands" are retired names. The Dustbowl opens at tier 4,
   Bogwater and Whiteout Valley at tier 5, matching the season plan.
6. **Q54 launch juice pack (in this order):** (a) coin burst and sound on every sale if not already there, (b) HUD
   next-rung line ("Next: Plasma Cutter, $2,500, 64% there"), (c) region arrival banner the first time you enter a
   region, (d) Stunt Park best-jump number, (e) Speedway lap timer. None of them pays money.
7. **"Cars are the trees" (physical parts).** It is the headline of Update 1, not launch. It turns on only when the
   prototype passes its acceptance in the TEST place (MONEY_AND_FUN section 0: a stranger strips, hauls and sells a
   Sedan in under 4 minutes, no dupes in 30 trials, 60 fps on a mid phone with 20 parts).
8. **Convoy credit for players who leave.** Already built (stats.convoyPending, paid on the next join, one order max,
   24 hours). Keep it.
9. **Old open judgement calls (Q36 to Q49).** Their written proposed defaults stand, unless they break a pillar or the
   never list. Lanes do not wait on them.
10. **Robux at launch.** Private servers only. Products come with Updates 1 to 3 (section 16).
11. **Daily streak: missing a day pauses it, it does not restart.** DailyService today restarts the streak at 1 (the
    best is kept). Change it so a missed day keeps the current streak (the next claim continues from it). Reason: never
    punish a day away (PASS_AND_DAILIES rule). Small build item.
12. **Objective order.** Move "Get your free pickup at the Starter Garage" to right after the first sale (step 3 of the
    chain), before the Sorting Conveyor. The truck is the second wow and should land inside 3 minutes (section 4).
13. **Launch comfort gaps (found while writing SYSTEMS_SPEC, not found in the code on 2026-12-08):** a flip-upright
    prompt for a truck on its side, a "Bring my truck" button usable from anywhere (today you walk back to the Starter
    Garage for a fresh truck), and a "While you were away" panel listing
    machine jobs that finished. Small, and each removes a reason to quit. Priority 3 in section 16. If one already
    exists under another name, the build lane notes it in HANDOFF and moves on.
14. **Machines that only matter with parts on (Car Crusher, Shredder, Restoration Bench)** stay out of the shop until
    the flags that make them useful are on (reveal rule).
15. **The region spawner is a launch blocker** (found 2026-12-08, docs/ECONOMY_CHECK.md). Today the only regular
    salvage is 14 small objects and 4 wrecks around the Westfield field; no other region has any, and the whole server
    shares about 184-433 coins a minute. Build the region spawner, region richness and Aluminium before launch
    (priority 2, with Gate 2). Section 23.1's "the world is the progression" depends on it.
16. **Tier thresholds, proposed:** 1,500 / 35,000 / 200,000 / 700,000 / 2,500,000 (ECONOMY_CHECK E4) puts every tier on
    its section 3 target in the model. Decision 4 still holds: change them in one commit only after a timed [Pace] run
    agrees with the model within 25%.

---

## 20. What only Parker can do (kept short; the gates wait on these)

1. Play the first 10 minutes yourself on a phone, and get one friend who has never seen the game to do it too. Write
   down every "what do I do now" moment (Gate 2).
2. Join the TEST place twice in a row (leave, rejoin) and check your money and yard are the same (Gate 1).
3. One 20-minute session with a friend in the TEST place: tow, convoy, crates (Gate 4).
4. A controller check if you have one (Gate 3).
5. Creator Hub admin when the gates are green: maturity questionnaire, icon and thumbnail, game name, and later the
   game pass and products with prices (Gate 5, section 11).
6. Approve computer access when a lane asks, or say no and the lane works without Studio.

---

## 21. Where the detail lives
| Topic | Detailed doc |
|---|---|
| Every system's mechanics in detail | docs/SYSTEMS_SPEC.md (companion to this bible) |
| Exact words, numbers, sounds, screens, badges, daily jobs, edge cases, balance sheet | docs/DETAILS_BOOK.md (the "small stuff" book) |
| Build-ready specs for the launch "must ship" items (files, remotes, numbers, done tests) | docs/LAUNCH_SPECS.md |
| Economy desk check: salvage supply, region spawner, richness, region materials, thresholds (model: tools/planner/pace_model.py) | docs/ECONOMY_CHECK.md |
| How to measure the real pace in Studio (Runs A, B, C and the results table) | docs/TIMED_RUN.md |
| Update 1 "Cars are the Trees": what exists, what is missing, turn-on order, smaller features | docs/UPDATE1_SPECS.md |
| Update 2 "Build and Restore": hands-on restoration, First Start, Yard Builder, likes, Completion % | docs/UPDATE2_SPECS.md |
| Update 2.5 "Friends and Legends" and Update 3 "Recovery": crews, Shared Haul, Legend quest, time trials, Car Show, beacons, winch, happenings, help flare | docs/UPDATE25_AND_3_SPECS.md |
| Season 1 "Desert Heat" (Dustbowl, pass levels, vehicles, Skill Ranks, Yard Crew, Legacy stars, Teardown) and the story quest system | docs/SEASON1_SPECS.md |
| Season 2 "Mud and Frost" (Bogwater, Whiteout Valley, the Marlowe ending, Guild Jobs, Region Stars, pass 2) | docs/SEASON2_SPECS.md |
| Release gates and QA | READY_TO_RELEASE.md, QA_CHECKLIST.md, QA_SESSION.md, TESTER_GUIDE.md |
| Build order | PLANNER.md (NEXT UP), BUILD_QUEUE_V2.md |
| Core loop and ladder | CORE_LOOP.md |
| Money, rarity, routes, pacing | MONEY_AND_FUN.md, DESIGN/PARTS_AND_RARITY.md, DESIGN/ROUTES_AND_RECIPES.md, DESIGN/PROGRESSION_AND_PACING.md, DESIGN/ECONOMY_V2_CALIBRATION.md |
| Vehicles | DESIGN/CARS_AND_GARAGE.md, DESIGN/VEHICLE_ROSTER.md |
| Robux, rolls, auction, pass | DESIGN/ROLLS_AUCTION_PREMIUM.md, DESIGN/PASS_AND_DAILIES.md |
| World and story | MAP_LANE.md, MAP_STYLE.md, MAP_FUN_PLAN.md, MAP_STORY.md, WORLD_LAYOUT.md, GAME_LOOPS_AND_FUN.md |
| Remotes and safety | REMOTES.md, PERSISTENCE_SCHEMA.md |
| Launch and live ops | LAUNCH.md, LAUNCH_KIT/*, LIVEOPS_CALENDAR.md (weeks 1-20, weekly rhythm, the bad-number playbook) |
| Assets | ASSET_POLICY.md, CONTENT/* |

---

## 22. Second pass: what was missing for a fun game (planner, 2026-12-08)

Parker asked for another look: every detail covered, a fun experience, add what is good and missing. These are the
additions. Each has its job, how it works, and when it ships. They follow the pillars; none of them sells power.

### 22.1 Moment-to-moment fun (the 30-second loop must feel great on its own)
| Feature | How it works | When |
|---|---|---|
| **Strip combo** | strip objects within 8 s of each other and a combo counter climbs (x2 ... x10): sparks get bigger, the ding pitch rises, "Combo x6!" pops. Pure feel, no money. Breaks after 8 s idle. | launch juice |
| **Sell Pad show** | park in the Dealer's bay and a magnet crane lifts the load off your bed; each item ticks the total up with a coin pop, ending on a big number and a register "ka-ching". Selling a truck that is 90%+ full adds a "FULL LOAD!" stamp and +5% (the haul is the hero). | Update 1 (with physical parts); the stamp and +5% at launch |
| **Truck feel** | horn (H), headlights (L, auto at night), engine note that drops with load, dust trails on dirt, splash in mud, suspension that visibly squats under a heavy load. | launch polish |
| **Truck radio** | in your truck, a radio button cycles 3 stations: music, Radio Rosa (talk lines, hints, weather), and off. The radio is also where the radio-static secret lives. | Update 1 |
| **Crusher cinematic** | crushing a shell plays a 3 s camera shot of the press coming down, then the cube rolls out. Skippable. | Update 1 |
| **Personal bests** | biggest single sale, heaviest haul, longest jump, best lap: shown on the stats panel with a toast when beaten. | launch juice |

### 22.2 Your truck, your way (garage customization was missing as a system)
The truck is the player's character. They must be able to make it theirs.
- **Already built:** Config/Parts has a 5-slot truck parts system (Tuned/Turbo/Apex engines, All-Terrain/Mud/Monster
  tires, Hauler bed). Extend it; do not build a second upgrade system. Target numbers: DETAILS_BOOK section 7.
- **Performance upgrades** (coin sinks, at the Starter Garage, Config/Parts): engine (top speed +5% per level, 3 levels
  per tier), tires (grip and mud, includes Monster Tires at tier 3), suspension (less tipping with heavy loads), bed
  extender (+10% cargo per level). Each upgrade is a visible change on the truck (bigger tires, lift, longer bed).
  Caps per tier so a tier 1 truck never beats a tier 2 truck.
- **Cosmetics** (coins and some Robux, never stats): paint finishes (gloss, matte, metallic, chrome, rust patina),
  wheels, underglow, horn sounds, exhaust smoke colour, roof racks, light bars, bull bars, decals, plate text (through
  the text filter), trophy mounts (earned only).
- **Per-truck saves:** every owned truck keeps its own upgrades and looks.
- **Garage view:** a turntable camera in the garage to admire the truck. Screenshot-ready.
When: performance upgrades and paint finishes at launch (paint exists), wheels and parts Update 2, Robux cosmetics after
soft launch.

### 22.3 The tycoon fantasy at the top: your Yard Crew (late-game automation)
Every tycoon's endgame is watching your business run itself. Missing until now.
- At tier 3, hire **Yard Crew** NPCs at the Yard Office (a wage every 10 minutes, a coin sink). A crew member runs one
  machine automatically (feeds it from your yard storage, collects the output) or strips a towed wreck on your
  Dismantle Bay at half your speed.
- Up to 2 crew at tier 3, 4 at tier 4, 6 at tier 5. Each has a name, a uniform in your yard colour and a funny line.
- They work only while you are in the server (no offline farming beyond the normal machine jobs), so playing stays the
  best way to earn; the crew lets you go hunting while the yard hums.
- Yard storage (new): a shed in your yard that holds materials the crew can use, sized by yard level.
When: Update 3 or Season 1. This is the reason to keep playing after tier 3.

### 22.4 Goals you can see and show
| Feature | How it works | When |
|---|---|---|
| **Roblox Badges** | badges for first sale, each tier, first Rare/Epic/Legendary, every Codex group, the barn, the Cadillac, the ghost car, the ending. They show on the game page (discoverability) and on profiles. | launch (badges are free to make in Creator Hub; Parker creates them, lanes wire the award calls) |
| **Leaderboards** | in Town Square: weekly kg hauled, weekly best lap, longest jump, Codex count. Weekly ones reset Saturday at Scrap Rush; top 10 get a cosmetic plate frame for the week. | Update 1 |
| **Car Show** (weekly event) | Sunday, 20 minutes: park a restored or customised truck on the show pads in Town Square; players walk around and give a thumbs-up (one per car); top 3 win a show trophy for the yard. Cosmetic only. | Update 2 |
| **Stats panel** | lifetime numbers: wrecks stripped, kg hauled, coins earned, rares by rarity, time played, personal bests. | launch |
| **Photo mode** | free camera, hide the UI, a few filters, so players make thumbnails and clips for us. | Update 1 |
| **Emotes** | wave, point, sit on the tailgate, lean on the truck, victory pose. | Update 1 |

### 22.5 A world that feels alive even with few players
- **NPC traffic:** a few NPC cars and trucks drive the highway loop (no damage, they swerve around you).
- **The Rusty Rascals:** an AI rival scavenger crew (their own beat-up truck) that sometimes races you to an event's
  wrecks. They take one or two wrecks if you are slow. Beat them to a full event and get a title. Makes solo play
  feel competitive.
- **Pip** (the kid rival from MAP_STORY) teaches the first strip by racing you to the first crate, then pops up in
  every region as a gag.
- **Yard dog:** a free companion that follows you, sits in the truck bed, and barks when a Rare or better wreck is
  within 40 studs. Breeds and collars as cosmetics later. Cheap to build and players love pets.
When: NPC traffic and Pip at launch if cheap, Rascals and the dog Update 2.

### 22.6 Getting around a big map
- **Minimap** (corner, phone-sized toggle) and a **full map** with discovered regions, shops, your yard, your truck,
  active events and waypoints you place.
- **Garage Beacons:** visit a region's garage once and you can fast travel there with an empty truck (free). A loaded
  truck must drive, so the haul stays the hero.
- **Waypoint arrow** on the road when you set a destination.
When: minimap and map at launch (the map screen exists; extend it), beacons with the first far region (Update 1).

### 22.7 Coming back (retention)
| Hook | How it works | When |
|---|---|---|
| Daily streak | exists; pauses instead of restarting (decision 11) | launch |
| **Daily jobs** | Mayor Cho's board: 3 small jobs a day ("strip 5 appliances", "tow a wreck", "sell 200 kg of copper"), coins plus pass XP, one free reroll | Update 1 |
| While you were away | machines kept working (8 h cap), a panel shows what they made | launch (decision 13) |
| Weekly rotation | featured wreck, double Codex, storm weekend, Scrap Rush Saturday | launch |
| **Holiday events** | Halloween (ghost car every night, pumpkin wrecks), Winter (snow on Westfield, gift crates in wrecks, a sleigh-trailer cosmetic), Summer Car Show week | first one that falls after launch |
| Codes | codes posted on the group, Discord and X give small rewards (a paint, a little coin, never power) | launch |
| **Roblox group perk** | members of the game's group get a group plate frame | launch |
| Notifications | Roblox experience notifications for "your machines finished" and "Scrap Rush starts in 1 hour", opt-in only | after soft launch |

### 22.8 Playing together
- **Crews:** up to 6 players make a crew (name, colour, banner in each member's yard). Crew convoys get +5% (stacks
  with the friends bonus to the same +15% cap). Crew chat is Roblox chat. Update 2.
- **Help flare:** stuck in mud or a ditch, fire a flare that shows on everyone's map; whoever winches or tows you out
  gets a small "Good Samaritan" reward paid by the world (not by you) and a title after 10 rescues. Update 3 (winch).
- **Join a friend:** the yard sign shows "Visit" for friends; private servers sold at the normal price.

### 22.9 Smaller details that make it feel finished
- A **settings panel** (sound, music, reduced motion, sprint toggle, camera sensitivity, show/hide other players'
  titles) saved in the profile.
- **Replay tutorial** button; returning players skip it automatically.
- **Loading screen** with tips (docs/CONTENT/LOADING_TIPS) and a truck driving across.
- **Server size 8**, matching the 8 yard slots. Raise both together if needed.
- **AFK:** Roblox kicks after 20 idle minutes; a player's yard and machines are saved and freed, nothing lost.
- **Bug report button** in settings (opens a short form; sends text through the filter to a DataStore list).
- **First-time tips** that appear once each (first time near a machine, first time in mud, first rare), never again.
- **Readable money:** "$12,450" with separators, "+$340" floating text on every gain.
- **Night is fun, not dark:** headlights, lamp posts, neon on special wrecks; never so dark a phone cannot see.

### 22.10 The fun check (use it on every new feature, takes 30 seconds)
1. Is there a verb that feels good on its own, with sound and motion?
2. Does a lap take under 90 seconds before something pays off?
3. Can the player SEE the reward (on the truck, in the yard, over their head)?
4. Does it point to a next thing?
5. Would a 12-year-old show it to a friend?
If two answers are no, change the design before building.

### 22.11 Where the additions go in the roadmap
| Release | Added from this section |
|---|---|
| Launch | strip combo, FULL LOAD stamp, truck feel (horn, lights, squat), personal bests, stats panel, badges, minimap and map, codes, group perk, performance upgrades, settings panel, loading tips, first-time tips |
| Update 1 | Sell Pad show, truck radio, crusher cinematic, leaderboards, photo mode, emotes, daily jobs, garage beacons |
| Update 2 | wheels and parts cosmetics, Car Show, Rusty Rascals, yard dog, crews |
| Update 3 | Yard Crew and yard storage, help flare |
| Season 1+ | holiday events as the calendar allows, Robux cosmetics |
| From section 23 | Launch: simple rare wrecks, "time to next rung" estimate and pinned goal, the never-delete rules for dropped loot. Update 1: rare wreck announcements. Update 2: Junkyard Legend quest, Shared Haul, Yard Builder. |

---

## 23. Long but loved: what Lumber Tycoon 2 teaches us (planner, 2026-12-08)

Parker: "Lumber Tycoon can be long and grindy but still kinda fun and a nice experience." That is the target feel for
the mid and late game. MOTOR TYCOON is allowed to be long. It is never allowed to be boring, unfair or lost.

### 23.1 Why Lumber Tycoon 2 works even though it is slow
| What LT2 does | Why it is fun | What we do with it |
|---|---|---|
| **The verb is physical.** Chop, the tree falls, logs go on the truck, the truck bounces home, the sawmill spits planks. | Every lap is a little story with your own hands in it, so the grind is not just a number going up. | Physical parts (Update 1 headline, decision 7) is the most important update after launch. Loot sits in the bed, wobbles, and the bed visibly fills. The drive home is part of the fun, not dead time. |
| **The world is the progression.** Better wood lives farther away (ferry island, snow past the dynamite, the volcano). You earn the trip. | Each new place feels like an expedition and a reward by itself. | Regions are gated by tier and get farther and stranger (Rust Flats → Dustbowl → Bogwater/Whiteout). Far wrecks pay more per lap even with the longer drive. The first visit to a region plays a short title card and badge. Garage Beacons (22.6) let you skip the drive only after your first visit. |
| **The best axe is a secret, not a shop item.** The Rukiryaxe needs items from three different shops, dropped down a hidden hatch in the snow area. | Players talk, guess, share and feel clever. The secret becomes the game's legend. | The Junkyard Legend quest (23.3). |
| **Rare things can appear anywhere.** Spook and Sinister trees show up rarely almost anywhere in October; Phantom wood hides in a cave. | Every trip could be the lucky one. | Rare wreck spawns (23.4). |
| **Your base is your creation.** Players build houses out of planks they cut themselves. | The grind feeds self-expression, so players set their own long goals. | Yard Builder with your own materials (23.5). |
| **No pressure.** No energy bar and no timers; the trees will still be there tomorrow. | It is a chill place to hang out, and that keeps people coming back. | Kept: nothing rots, nothing decays offline, no energy, no "come back or lose it" (the streak pauses, decision 11). |
| **Strangers help each other.** People help haul, show off bases and trade. | Being kind gets you more done. | Convoy, crews, help flare (22.8), plus Shared Haul (23.6). |

### 23.2 What LT2 gets wrong (never copy these)
| LT2 problem | Why players hate it | Our rule |
|---|---|---|
| Logs and trucks lost to physics glitches or the void | Hours of work gone because of a bug | Physics can wobble a load; it never deletes it. A dropped item stays on the road glowing for 5 minutes and anyone can pick it up for its owner; after that it goes to the owner's overflow pile (decision 3). A truck that falls out of the world respawns at the garage with its load. |
| No tutorial: new players wander lost | Most quit in the first 10 minutes | Pip and the first-15-minutes script (DETAILS_BOOK section 1). |
| Strangers can steal your wood | Feels unfair, causes rage | Loot belongs to whoever stripped it. A stranger can't sell it; picking it up just returns it to the owner. Plot access is off by default. |
| Waiting for slow machines with nothing to do | Dead time | A lap stays under 90 seconds before a payout (fun check 22.10). Machines run while you go on the next lap. |
| Secrets you can only find on a wiki | Kids without the wiki miss the best part | Every secret has an in-game hint trail. Radio Rosa drops a clue a week after an update, and a stronger clue a week later. |
| Dupes and exploits wreck the economy | The game feels rigged and value collapses | Server authority (Ledger, Validate) is already the rule; keep it. |

### 23.3 The Junkyard Legend quest (the "Rukiryaxe" of MOTOR TYCOON)
- **What:** a hidden tool, the **Old Rusty Torch**, made from three items bought in three different shops and delivered
  to a hidden spot. It is the best tool for its tier band and is never sold.
- **Stats:** -2 strip steps, ×1.75 loot. That beats the Plasma (-1, ×1.25) and the Shear's loot (×1.5) but is below the
  Rig. It sits between shop rungs the way the Rukiryaxe sits above the shop axes.
- **The recipe (target):** a Spark Plug Tin from Miller's ($3,000), a Brass Gauge from Ironworks ($4,500) and a Hood
  Ornament from the Dealer ($2,500), about $10,000 in total. Players reach that in tier 2.
- **The spot:** a rusted storm drain behind the old Pine Ridge sawmill, marked only by a faded red wrench painted on the
  wall (Pine Ridge is the tier 1-2 expedition, so the quest sits where tier 2 players already go). Carry the three items there (each must ride in your truck bed), drop them in, and a hidden door under the sawmill floor opens. Put each item on its matching plate and the torch appears.
- **Hints:** Pip's offhand line at tier 2 ("Old Rusty had a torch that cut like butter. Never sold it."), the red wrench
  shown on a loading-screen picture, then Radio Rosa clues (see 23.2).
- **Seasonal variant:** at Halloween the same quest gives the **Haunted Torch**: same stats, green ghost flame. A limited
  item is never stronger (pillar 6, FAIR).
- **Badge:** "Junkyard Legend".
- **When:** Update 2. It needs the quest plates and the hidden room at Pine Ridge (map lane).

### 23.4 Rare wreck spawns ("it could be this trip")
- 1 in 40 wreck spawns is a **rare wreck**: a different model with a gold glint (the '57 Classic, Bubble Van or Moon
  Buggy shell). It is worth ×4 and has a guaranteed rare part.
- A server-wide message: "A rare '57 Classic was spotted in Bogwater!" The first player to finish stripping it gets it;
  everyone who helped strip it gets a share. That turns a rare spawn into a race and a meet-up.
- Seasonal rares in October and December (Spook Hearse, Frosted Sleigh-Truck), shown in the codex so collectors chase
  them.
- **When:** launch, as a simple version (a gold glint and ×4); the announcement in Update 1.

### 23.5 Yard Builder: build with what you scrapped (the "house from your own planks" goal)
- Processed materials can be **kept instead of sold**: steel beams (from the Shear), crushed cubes (Crusher), stacked
  tires, sheet metal (Press). Each one is a building block for the yard.
- Grid-snap building in your own yard: walls, towers, arches, ramps, a garage roof, sign letters. Paint them with the
  paints you own.
- The cost is the sale value you gave up, so a big build is a real choice and a real flex. Nothing bought with Robux.
- Visitors can like a yard. "Top yards" on the leaderboard board.
- **This is the long-game goal players set for themselves.** At tier 4-5 many will spend more time building than
  buying tools, just as LT2 veterans do.
- **When:** Update 2 ("Build and Restore", section 16), with the building flag. The plot must be big enough: check Yard.SLOT_COUNT and the plot size
  before starting.

### 23.6 Shared Haul
- A friend in your crew or convoy can load wreck parts into **your** truck bed. When you sell, each helper gets 20% of
  what they loaded as a bonus. It is paid by the game, not taken from you.
- That makes helping strangers worth it and turns one big Bogwater trip into a team trip.
- **When:** Update 2, with crews.

### 23.7 New pacing rule (replaces the "never more than 90 minutes" cap in DETAILS_BOOK section 15)
Long goals are good if three things are true: the lap is fun by itself, there is always a small goal close by, and the
player can see how far away the big goal is.
| Band | Next small goal | Next big rung |
|---|---|---|
| Tier 0-1 | every 1-3 minutes | 5-15 minutes |
| Tier 1-2 | every 5 minutes | 15-30 minutes |
| Tier 2-3 | every 10 minutes | 30-90 minutes |
| Tier 3-4 | every 15-20 minutes | 2-4 hours (the Rig) |
| Tier 4-5 | every 20 minutes | 4-8 hours (Shredder), 8-12 hours (Wrecking Crane: the dream purchase, the "End Times axe" of the game) |
- **Small goals** are: a truck part, a cosmetic, a yard piece, a codex entry, a daily job, a quest step, a badge, a
  new region visit. Config must always have at least two affordable within the time above.
- **Income still grows with each rung.** Every new tool must raise coins per minute by at least 40%, or the grind feels
  like going backwards.
- **Show the distance:** the next-rung HUD shows an estimate from the last 30 minutes of income: "Wrecking Crane: about
  6 h of hauling." Players can **pin a goal**, and it shows on the HUD until bought.
- **Measure:** the [Pace] log on a real run; tune prices last.

### 23.8 The vibe check (add to the fun check in 22.10)
6. Would a player happily do this for an hour with music on and a friend in voice chat?
7. If a bug happens in the middle of it, does the player lose nothing?

---

## 24. More lessons: A Dusty Trip, Car Dealership Tycoon, Refinery Caves (planner, 2026-12-08)

These are the three Roblox games closest to ours: building a car by hand from scavenged parts, cars as identity, and
Lumber Tycoon-style hauling with base building.

### 24.1 What each one teaches
| Game | What players love | What we take |
|---|---|---|
| **A Dusty Trip** | You fix a broken car by carrying each part to it by hand (4 tires, doors, engine, radiator, fuel). The road trip is the adventure; groups of up to 4. | Restoration is done with your hands, not in a menu (24.2). The First Start moment. Group trips (Shared Haul, 23.6). |
| **Car Dealership Tycoon** | Your cars are your identity; checkpoint races; seasonal collectibles hidden around the map (for example 40 golden turkeys); season tasks like "Drive 15 miles". | Time trials (24.3), Golden Hubcap hunts (24.4), "drive X miles" daily jobs. We do NOT copy money for simply driving or idle money from parked cars: in our game you earn by hauling (pillar 1). |
| **Refinery Caves 2** | Built openly on the Lumber Tycoon 2 formula: gather, process, then build a base with an extended building system. | Proof that building is the long-term heart of the genre. Yard Builder (23.5) is a must-have for Update 2, not a nice extra. |

### 24.2 Hands-on restoration (upgrade to SYSTEMS_SPEC section 41)
- The frame sits on the bench with **glowing ghost outlines** where each missing part goes (wheels, hood, doors, engine,
  radiator, seats, glass).
- Carry a matching part from your truck bed or stash to its outline and hold E (2 s, wrench sound, sparks). The part
  bolts on and stays visible. The bench list becomes a checklist that ticks off; it is not where you do the work.
- **The car changes as you work:** first a rusty frame, then a rolling chassis, then a body with mismatched panels, then
  a finished car. Mismatched colours are fine; a paint step at the end makes it match.
- **First Start:** when the last part goes on, the player gets in and turns the key. Two coughs and smoke, then a roar,
  the headlights flash, confetti, and Pip: "She LIVES!" The stars (1-5) appear over the car. This is the best moment in
  the game, so make it the best.
- A rare engine is visible under an open hood at the Car Show, so rare parts are a flex even inside a car.
- A friend can bolt on parts for you (same Shared Haul rules: the parts still come from your stash).
- Cancel still returns every part (unchanged).

### 24.3 Time trials (joy of driving, no grind)
- Three routes at launch of Update 2: **Pine Ridge Trail** (dirt, jumps), **Ironworks Loop** (tight streets),
  **Lake Rust Shore** (fast, splashy). Bogwater Mud Run and Whiteout Ice Run come with those regions.
- Start at a flag post; ring checkpoints; a ghost of your best run drives with you.
- Medals: bronze, silver, gold. The first gold on each route pays a one-time 2,000 × tier and a badge. Repeat runs pay
  nothing; they are for leaderboards and bragging.
- Any truck works, but medal times are set so the starter pickup can get gold with skill. Upgrades help but are not
  required.

### 24.4 Golden Hubcap hunts (seasonal collectibles)
- Each event hides 25 golden hubcaps around the map (rooftops, under bridges, in the lake shallows, on top of the
  junk heap). A hidden one has a faint shine and a tiny chime when you are close.
- Rewards: 5 found = a paint finish, 15 = a horn sound, 25 = a trophy mount and badge. Cosmetic only; they never come
  back as the same item (the trophy names the event and year).
- A codex page counts them. Radio Rosa gives one hint a day for the trickiest three.
- Events: Halloween (pumpkin hubcaps), Winter (snowflake hubcaps), Summer (beach-ball hubcaps). Calendar in DETAILS_BOOK
  section 11.

### 24.5 Road happenings (keep long drives alive)
About every 8-12 minutes of driving, the server may spawn one small happening near the player (not for everyone at
once). Each is short, optional and fun.
| Happening | What you do | Reward |
|---|---|---|
| Broken-down NPC car | tow it to the garage | small tip (50 × tier) and a thank-you line |
| Runaway tire | chase it down a hill and grab it | a tire part |
| Spilled scrap | a dropped load on the road; scoop it up | free loot |
| Storm rolling in | the sky darkens; wrecks in the storm get rarer loot for 3 minutes | rarity bump (Storm Chaser badge) |
| Pip's dare | "Bet you can't jump that ramp." | a toast and a personal best |
Rules: never block the road, never chase the player, gone after 3 minutes if ignored.

### 24.6 Every tier adds a new verb or place, not only bigger numbers
The grind can be continuous; it must not be repetitive. Check list (match section 3 and SYSTEMS_SPEC):
| Tier | New verb or place |
|---|---|
| 1 | process (machines in the yard), contracts |
| 2 | tow and trailer, Pine Ridge expedition, the Junkyard Legend quest, time trials |
| 3 | the first full restoration by hand (the bench opens at tier 2), Old Smokey, off-road on Monster Tires |
| 4 | The Dustbowl, heavy winch recoveries, collector restores |
| 5 | Bogwater and Whiteout Valley, the Wrecking Crane lifts whole cars |
If a tier only adds a stronger tool, add a verb before shipping it.

### 24.7 Welcome back (long games lose people who take a break)
- A player back after 7+ days: the "while you were away" panel (decision 13) adds Pip's 3-line recap of what is new,
  and the next three sales pay +25% ("Welcome back bonus"). Nothing was lost while they were gone.
- The goal line shows exactly where they left off: "You were saving for: Demolition Rig (62%)."

### 24.8 Roadmap placement
| Release | From section 24 |
|---|---|
| Launch | "drive X miles" daily jobs (when daily jobs ship), welcome back bonus and recap |
| Update 1 | road happenings (tow, runaway tire, spilled scrap) |
| Update 2 | hands-on restoration and First Start, time trials (3 routes), first Golden Hubcap hunt (the next holiday) |
| Update 3+ | storm happening with rarity bump, Bogwater and Whiteout time trials |

---

## 25. The endgame and the 100-hour player (planner, 2026-12-08)

Lumber Tycoon 2 veterans still play years later because there is always something to build, find, help with or show.
Section 3 says "after tier 5 the goals are collection, the perfect yard, the full restore hall and the season pass".
This section says exactly what that means.

### 25.1 The dream purchase must feel like one: the Wrecking Crane
- In code it is the last ToolLadder rung, sold at Miller's at tier 5 (-3 steps, ×4.5; Config/Progression and
  NextUpgrade already name it). Keep that. This section is about how it must FEEL.
- **Using it:** strip a wreck with the Crane and a crane arm with a magnet swings in over the wreck, lifts the whole
  shell, shakes it, and the loot rains down into your bed or a pile. Each strip step is one big lift-and-shake with a
  heavy clank and camera shake. It works on Bus and Industrial wrecks too.
- **Your yard shows it:** owning it puts a tall yellow tower crane in your yard (decor, slowly swinging), visible from
  far away, so everyone can see who owns one.
- **Buying it:** a short cinematic (5 s, skippable): a delivery truck brings the crane into your yard in pieces and it
  unfolds. Server-wide message: "Parker just bought a Wrecking Crane!" Badge.
- **Why it is worth 8-12 hours:** it changes the game from "strip by hand" to "run a scrapyard". The player becomes
  the boss of the yard. That is the tycoon fantasy paying off.

### 25.2 Legacy stars (prestige without losing anything)
- No rebirth or reset, ever (never list: a player never loses progress).
- After 2,500,000 lifetime earned, every extra 2,500,000 earns one **Legacy star**. There is no cap.
- Stars show on your nameplate, your yard sign and the leaderboard. At 5, 10, 25 and 50 stars you unlock a nameplate
  colour, a crane paint, a yard gate and a gold title. Cosmetic only.
- Players always have a number to chase, and nothing resets.

### 25.3 Legend Contracts (group jobs for tier 5)
- Big jobs on the contract board, once per day each: **Clear the Bogwater Bus Graveyard** (6 buses), **Whiteout
  Pile-up** (10 cars on ice), **The Ironworks Teardown** (one huge industrial wreck that takes four players).
- Made for 2-4 players with Shared Haul (23.6). Solo is possible but slow.
- Pay: a big coin reward plus a guaranteed Epic part for each helper, and a crew trophy for the yard.
- About 15-20 minutes each. This is what late-game friends do together on a Friday night.

### 25.4 Mentors (veterans help new players)
- Tier 4+ players who answer a help flare (22.8) from a tier 0-2 player earn Mentor points when the new player
  finishes the job.
- Mentor ranks give a wrench badge on the nameplate and a special horn. Cosmetic only.
- New players feel welcome; veterans get a reason to come back to the starting areas.

### 25.5 The full collection list (what a completionist chases)
| Collection | Size | Where it lives |
|---|---|---|
| Codex parts and finds | every part × rarity | Codex (live) |
| Restore Hall | every restorable model at 5 stars | the yard's restore hall |
| Plates and secrets | barn, buried Cadillac, ghost car, radio static, Junkyard Legend | Codex "Secrets" page |
| Time trial golds | 3 at Update 2, then 5 | stats panel |
| Golden Hubcaps | 25 per event | Codex event pages |
| Badges | DETAILS_BOOK section 5 | Roblox badges |
| Legacy stars | no cap | nameplate |
A "Completion %" on the stats panel adds them up (Legacy stars excluded). 100% gets a title: "The Whole Yard".

### 25.6 Roadmap placement
Wrecking Crane with cinematic: when tier 5 ships. Legacy stars: same release. Legend Contracts and Mentors: Update 3.
Completion %: Update 2, with the restore hall.

---

## 26. Phone first (most Roblox players are on a phone)

Section 13 has the UI rules and Gate 3 tests a real phone. These are the specific rules for each screen.

### 26.1 Controls
- Left thumb: the move joystick. Right thumb: **one big context button** that changes with what you look at (Strip,
  Load, Sell, Place, Bolt on). It sits above and to the left of Roblox's jump button, never on top of it
  (SYSTEMS_SPEC section 54 keeps the jump area free). The hold ring fills inside the button. There is no separate E button.
- In a truck: the default throttle and brake buttons, plus small **Horn** and **Flip** buttons that only show while
  driving. Flip appears only when the truck is tipped.
- The camera follows the truck by itself when driving; a drag on the screen still turns it.
- Sprint: a toggle (in settings), on by default on phones.
- Nothing needs two thumbs at once except driving.

### 26.2 Screens
- Every tap target is at least 44 × 44 pt, with 8 pt gaps. Text is at least 14 pt on phones.
- Panels (Shop, Codex, Garage) open full screen on phones with a big X at the top right; on PC they open as windows.
- No information is shown only on hover. Long-press shows the tooltip on phones.
- The goal line and next-rung bar sit in the bottom bar with money and carry (the UI overhaul, docs/UI_OVERHAUL.md) and
  never overlap the joystick or the context button.
- The minimap is smaller on phones and can be tapped to open the full map.

### 26.3 Performance (target: a three-year-old mid-range phone at 60 fps, never under 30)
- Low graphics level: fewer sparks and debris, no dust trails, a shorter draw distance.
- Loose parts in a bed: up to 20 simulated, the rest merge into a visual pile (SYSTEMS_SPEC already says 20 parts at
  60 fps).
- Use streaming for far regions. Wrecks far from every player sleep.
- Check: the build lane logs the fps on the phone test (Gate 3) and posts it in HANDOFF.

### 26.4 Phone-first checks before any feature ships
1. Can it be done with one thumb on the right side?
2. Does the button sit away from the joystick and the jump button?
3. Is every word readable without zooming?
4. Does it hold 30 fps with 8 players in the hub?

---

## 27. The one roadmap (every addition from sections 16 and 22-26, by release)

Sections 22-26 each placed their features on the roadmap separately, and Update 2 ended up far too big for two weeks.
**This table replaces 22.11, 23's row, 24.8 and 25.6**, and adds detail to the section 16 table. The headlines
are the same; the later dates move by about a week (27.4). The Robux "Also" items in section 16 (Foreman pass,
cosmetics shop, Gold Bolts, crates, auction) stay where section 16 puts them, subject to section 11. Lanes build in
this order.

### 27.1 Scope rule
- The launch list is **frozen**. A new idea goes to DETAILS_BOOK section 18 (backlog) or a later row here, unless it
  is polish on something already in the launch list.
- Each update has at most **one headline plus 3-5 smaller things**. If a row grows past that, the extra moves down.
- Small fun items with no new systems (radio, emotes, a yard dog) go into **weekly drops** between updates.

### 27.2 Releases
| Release | Headline | Smaller things | Needs first |
|---|---|---|---|
| **Launch** | the section 16 content list | **Must ship:** strip combo, FULL LOAD stamp, truck feel (horn, lights, squat), settings panel, minimap and map, badges, performance upgrades (Config/Parts), next-rung estimate and pinned goal, the never-delete rules for dropped loot, the comfort gaps (decision 13). **Ship if ready, otherwise week 2:** personal bests, stats panel, codes, group perk, loading and first-time tips, rare wreck glint (×4). | gates green |
| **Week 2** | onboarding fixes from the funnel | anything that slipped from launch, welcome back bonus and recap (24.7) | launch data |
| **Update 1** (wk 3-4) "Cars are the Trees" | physical parts, part rarity, wreck classes, Crusher Quarry | Sell Pad show, crusher cinematic, daily jobs (with "drive X miles"), leaderboards, rare wreck announcements | flags partRarity, physicalParts, wreckClasses |
| **Update 2** (wk 5-6) "Build and Restore" | hands-on restoration and First Start (24.2) | building pieces and Yard Builder (23.5), plot access lists, Old Smokey, Completion % (25.5), story quests with Ledger pages 1-2 (SEASON1_SPECS section Q) | flags restore, building, plotAccess |
| **Update 2.5** (wk 7) "Friends and Legends" | crews and Shared Haul (23.6) | Junkyard Legend quest (23.3), time trials (3 routes, 24.3), Car Show, garage beacons | crews built; the hidden room at Pine Ridge (map lane) |
| **Update 3** (wk 8-9) "Recovery" | winch and recovery jobs | garage keys, recipes, more tow vehicles, road happenings (24.5), help flare and Mentors (25.4) | flags winch, barnKeys, recipes |
| **Season 1** (about wk 10) | The Dustbowl, Ledger page 3, season pass 1 | 3 new vehicles, Skill Ranks, Yard Crew and yard storage (22.3), Legacy stars (25.2). The Ironworks Teardown Legend Contract follows as a weekly drop 2 weeks into the season | Update 3 live and stable; built during weeks 8-10; the week off comes after it ships |
| **Season 2** | Bogwater, Whiteout Valley, the Marlowe ending, Guild Jobs | season pass 2, Legend Contracts (Bus Graveyard, Whiteout Pile-up), storm happening, Mud Run and Ice Run trials, Region Stars; released over 4 weeks (SEASON2_SPECS T8) | regions from the map lane |

### 27.3 Weekly drops (one small thing a week between updates, under 2 hours each)
Truck radio and Radio Rosa, photo mode, emotes, Rusty Rascals, yard dog, wheel and horn cosmetics, one new road
happening, a featured wreck, double Codex weekend, a storm weekend. Holiday hunts (Golden Hubcaps, 24.4) go in when a
holiday lands, from Update 2 onward.

### 27.4 What moved, and why
- Section 16 put Update 3 at weeks 7-8 and Season 1 at about week 9. Inserting Update 2.5 pushes Update 3 to weeks 8-9
  and Season 1 to about week 10.
- Crews, Shared Haul, time trials, the Legend quest and Car Show moved from Update 2 to **Update 2.5**: restoration and
  building are already a full update.
- Yard Crew moved from Update 3 to **Season 1**: it is late-game, and few players are at tier 3+ before then.
- Road happenings moved to **Update 3**: they need the wreck classes and tow jobs to be worth it.
- Legacy stars moved to **Season 1**: before that almost nobody reaches 2,500,000 lifetime.
- Story quests (Ledger pages 1-2) were missing from every update; they join **Update 2** with Old Smokey (SEASON1_SPECS
  section Q). The Ironworks Teardown moved to a weekly drop 2 weeks into Season 1 to keep Season 1 inside the scope rule.
