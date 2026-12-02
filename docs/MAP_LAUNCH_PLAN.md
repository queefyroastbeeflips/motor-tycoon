# Map Launch Plan: fastest release, balanced by the numbers (map lane, 2026-12-02)

Owner direction (11:57): pick what gets us to an early release fastest, check the percentages by actually balancing, a seasonal pass is good, daily login rewards maybe, and skip the town fund unless it is balanced and a real money sink.

Status: PLAN with a real model behind it. The model is tools/balance_sim.py (run it with python3, it prints every table below). It uses the real prices from Config (Vehicles, Machines, Shops) and the placeholder income from ECONOMY.md (about 75 coins per minute at the start). It is NOT a playtest. When the numbers disagree with a real session, the session wins.

## 1. The big finding: the map is not what decides the release date

LAUNCH.md says what blocks a release: a private test experience, real DataStore and session lock tests, forced-leave tests, remote validation, mobile pass, thumbnails. None of those are map work. The map lane can finish a soft-launch map in four work sessions. After that, more map work belongs in the live ops calendar, which already has a "new region or tier" slot in week 8.

So the fastest honest path is: ship a smaller, polished map, then add regions on the calendar. Nothing in the soft launch needs the height system or the big ground, which are the two riskiest pieces of the plan.

## 2. Soft launch map (what ships first) and why it is flat

Everything here sits at y = 0, which the road and ground system already supports.

| Session | Work | Why it is quick |
|---|---|---|
| A | M5 landmarks (9), item Z loot tables as data in Config/Regions.luau, the NPC builder, first 15 plates | Props and data, no new systems |
| B | Westfield Town Square, NPCs (Mayor Delphine Cho, Nell the Newsie, Pip, Dave), Salvage Speedway with a flat Stunt Park (ramps are plain wedge Parts) | Flat oval, hand-placed ramps |
| C | Lake Rust (water as a Part, pier, lighthouse, island, shore road), Dustbowl-lite is NOT in this session | A lake is flat; the island and lighthouse are the wow |
| D | M7 atmosphere (per-region color and fog, lamps, road signs), M8 mobile and streaming pass, screenshots, MAP_STATUS numbers, release candidate audit | Polish and proof |

The soft launch map is then: Westfield, Ironworks, Pine Ridge, Lake Rust, Speedway, nine landmarks, plates, three story NPC hubs. That is the content tier 0 to 2 players need for their first ten hours (section 4).

## 3. Live ops map schedule (fits the LAUNCH.md calendar)

| Calendar slot | Map work |
|---|---|
| Week 3 | Plates 16 to 40 and region stars. Cheap, props only. |
| Week 5 | Height spike: sloped roads in the road system and the bot. Crusher Quarry as the showcase. |
| Week 8 (new region or tier) | Old Smokey: volcano, Slag Gorge, Rusty Mile Toll Bridge (the deck is flat, the gorge is a hole in the ground plus cliff Parts), Ford and Jump ramps, Foundry interior, Cinder Pete and Gus Penny. This also introduces tier 3 and the toll. Needs Ground v2. |
| Season 1 | Dustbowl, Widowmaker Pass, Ledger pages |
| Season 2 | Bogwater, Whiteout Valley, Marlowe ending, Guild Jobs |

Trick that makes Old Smokey cheap: the first version of the volcano is a huge cone shell (visible from far away, the big wow) with the Foundry as a lit interior at ground level behind a tunnel mouth. The switchback road to the summit comes later, after the height work. Nobody needs to drive up it for the volcano to feel real.

## 4. Balance results (real model output)

### 4.1 The toll breaks my own rule at 4.0, and 20 percent is too high
Rule: a trip to a far region must beat the best closer region by 1.5x after the toll.
- Old Smokey at income index 4.0 fails at every toll (1.28x at 20 percent, 1.41x at 12 percent). Fix: Smokey and Dustbowl go to 4.5.
- With 4.5: 1.62x at a 10 percent toll, 1.58x at 12, 1.53x at 15, 1.44x at 20. So the toll cap is 15 percent, not 20.
- Whiteout Valley at 6.0 against Smokey after a 12 percent toll is 1.52x. Passes.

### 4.2 Today's prices run out in about 3 hours, which is too fast
With the current prices and tier thresholds (1,500 and 6,000, plus a proposed 20,000 for tier 3), a player reaches tier 2 after about 0.7 hours, tier 3 after about 1.9 hours, and owns all current content after about 3.1 hours. After 50 hours the model player has 835,000 coins banked.

Tuned version (scenario C in the script): tiers at 1,500, 10,000 and 40,000; items from tier 2 up cost 2.5 times today; six late items from the backlog at 15,000 to 80,000.
- Tier 1 at 0.2 h, tier 2 at 1.0 h, tier 3 at 3.7 h, all content at about 19.6 hours. Total content cost about 324,000 coins.
- A casual player (2 hours a week) reaches tier 3 in about two weeks, which fits the week 8 Smokey slot, and still has most of the content ahead.
These are config numbers (Progression.luau, Vehicles.luau, Shops.luau), build-lane files. They are changes of numbers, not of systems, and I put them in Q11.

### 4.3 Marlowe ending perk
Measured: a +5 percent convoy bonus is worth 0.25 percent of total income at 5 percent convoy time, 0.75 percent at 15, 1.5 percent at 30. It is safe, and too small to feel. The "+5 percent landmark pay" alternative is worth about 22 coins in total across nine landmarks, which is pointless.
New numbers:
- Restore the Guild: +10 percent shared salvage in convoys with 2 or more Guild plate holders. Real effect at most about 3 percent of income even for convoy-heavy players.
- Let it go: 10 percent off tolls and one extra free beacon use per day. About 1.2 percent of income, and it feels useful because tolls are visible.
Both stay cosmetic first, capped, and inside the planner's 2 to 5 percent prestige rule when measured as real income effect.

### 4.4 Daily login
Measured: my first draft (about 14 minutes of income per week) is 11.7 percent of a casual week, too generous. Target is 5 percent of a casual week, about 6 minutes of current income.
Design (login value is mostly NOT coins, so it never inflates the economy):
| Day | Coins | Also |
|---|---|---|
| 1 | 0.5 min of income | 50 season XP |
| 2 | 0.5 min | a paint chip |
| 3 | 0.5 min | 100 season XP |
| 4 | 0.5 min | a plate decal |
| 5 | 0.5 min | 100 season XP |
| 6 | 0.5 min | a paint chip |
| 7 | 3 min | 300 season XP and a fixed (not random) cosmetic |
- Coins scale with your tier ("minutes of your current income"), so it always feels the same size.
- Missing a day pauses the streak, it does not reset it. Robux never restores a streak (no pressure to pay).
- Day 28 gives a monthly exclusive cosmetic that can only be earned.
- Server-validated, once per UTC day, stored in the profile. HOOK (build lane), in Q11.

### 4.5 Seasonal pass (yes)
- 8 weeks, 50 tiers, season XP from hauls, daily and weekly jobs, plates, region stars, races and events (never from spending).
- Free track: paint, a plate frame, small coin amounts, emotes. Premium track: cosmetics only (liveries, effects, yard sets, horns). No power items on either track.
- Late joiners earn catch-up XP. Items return in a rotating Vault or can be bought with coins later, so nobody is punished for joining late. Earned story items are never in the pass.
- The Robux price is decided at launch after checking comparable Roblox games, not guessed here.
- Each season maps to a story chapter (Seasons 1 and 2 in section 3).

### 4.6 Town Fund: not at launch, and here is the test for later
The model shows the real problem is hoarding. Even with the tuned prices, a player who owns all content at about 20 hours earns about 17,800 coins an hour and has 520,000 banked by hour 50. A coin sink for veterans is genuinely needed, but not on day one.
Priority of sinks, best first:
1. Coin cosmetics shop (paint, plates with text, yard decor). 20 items averaging 3,000 coins is 60,000 coins, about 3.4 hours of late income. Players want this, it is visible, and it never competes with Robux items because Robux sells separate exclusive styles.
2. Late vehicles and machines (the six late items above, 15,000 to 80,000).
3. Tolls (10 to 15 percent of a far trip, a built-in drain).
4. Yard expansions and a third expansion.
5. Town Fund, only if the first four are not enough.
Rule for when to build the Town Fund: if telemetry shows the median 20-hour player with more than 100,000 coins and nothing left to buy, add it in Season 1. Design if triggered: five sponsorships at 25,000, 60,000, 120,000, 250,000 and 500,000 coins, each giving a permanent named plaque and a visible cosmetic effect in the player's own yard (and a shared one in town). Total about 955,000 coins, roughly 54 hours of late income, which is the right size for the heaviest players. It never gives income or power.

## 5. What this changes in earlier docs

- MAP_BALANCE_AND_ROBUX.md: Smokey and Dustbowl income index 4.5, toll cap 15 percent, ending perks 10 percent, launch scope replaced by the soft launch map above, Town Fund moved to "only if hoarding".
- MAP_FUN_PLAN.md order of work: flat things first (landmarks, Square, Speedway, Lake), height later (Quarry), Smokey at the week 8 slot.
- QUESTIONS.md: Q11 holds the number changes and hooks for the build lane.

## 6. Decisions I made so you do not have to (change any of them)

1. Ship the flat soft launch map first, put height and gated regions in live ops.
2. Seasonal pass yes, daily login yes (mostly non-coin rewards, streak pauses).
3. Town Fund no for now, replaced by a coin cosmetics shop plus late items, revisited by a clear telemetry rule.
4. Ending perks 10 percent, capped.
5. Tier thresholds 1,500, 10,000, 40,000 and tier 2+ prices at 2.5 times, to be playtested.

## 7. What I will do next

Start session A (landmarks, item Z data, NPC builder, plates) as soon as you say go, or right away if you do not answer. Session A needs the Studio lock for the audit and screenshots at the end.
