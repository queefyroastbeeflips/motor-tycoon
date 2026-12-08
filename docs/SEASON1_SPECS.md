# SEASON1_SPECS: "Desert Heat", build-ready (planner, 2026-12-08)

READ FIRST: GAME_BIBLE.md is the source of truth (section 27.2: Season 1 = The Dustbowl, Ledger page 3, season pass 1,
3 new vehicles, Skill Ranks, Yard Crew and yard storage, Legacy stars, Legend Contract "the Ironworks Teardown").
Design sources: bible 11 (Robux limits), 22.3 (Yard Crew), 25.2-25.3, decision 1 (Skill Ranks), DESIGN/PASS_AND_DAILIES.md
(pass rules; its tier table is old, use bible section 3), MAP_STORY.md, DESIGN/VEHICLE_ROSTER.md, DETAILS_BOOK 8.
Code checked 2026-12-08. Same rules as LAUNCH_SPECS. All numbers are targets to tune with the [Pace] log.

This doc also holds **section Q, the story quest system**, which ships earlier (Update 2), because no update spec
had it and Season 1's Ledger page 3 needs it.

---

## Q. Story quests (ships in Update 2, with Old Smokey)

**Exists:** World/Npcs.luau places NPCs with a "Talk" prompt that shows the next line of Config/Story as a toast.
Config/Story.quests holds 9 quests as data: GusWeights, PeteHeatTest, TessaRig, BirchStranded, HollisHeavy, ReedBell,
DustyNeon, GrannyTow, PeteSlag. Step kinds used: `find`, `talk`, `survive`, `haul`. No quest state, no dialogue UI
(QUESTIONS.md Q9).

**Build: QuestService (server) + DialogueUi (client)**
- **Dialogue UI:** talking opens a speech bubble panel at the bottom (portrait, name, line, "Next" button). Phone: the
  panel takes the lower third; tap anywhere for next. Lines come from Config/Story as now. If the NPC gives a quest,
  the last line offers **"Sure, I'll help"** / **"Not now"**.
- **State:** `quests = { [questId] = { step = n, count = c, done = bool, startedAt } }` (schema bump). Several quests
  may be active at once.
- **Step kinds (server counts them):**
  | Kind | Counted when | Source |
  |---|---|---|
  | find | the player touches/uses a quest object `target` (a tagged part the map lane places, prompt "Pick up") | QuestService |
  | talk | the player talks to NPC `target` | Npcs prompt |
  | haul | the player sells or delivers `count` of part/material `target` at the quest giver's drop spot | Sell path / PartWorldService |
  | survive | event `target` happens while the player stays in the zone (e.g. Old Smokey's Rumble) | EventService / the region |
- **Tracking:** the active quest's current step shows under the goal line in smaller text, with a guide marker when
  the step has a place. One quest can be "tracked" at a time (tap to switch).
- **Rewards:** the `reward` text in Config/Story is flavour; the real reward is in a new `Config/QuestRewards`
  (coins via Ledger kind "quest", unlocks, Ledger pages, badges). Ledger pages go into the Codex "Ledger" page.
- **Never:** a quest blocks the main ladder (bible 7: story is optional). Every gate a quest opens also has a pay
  route or a skill route (MAP_STORY "every gate has three keys").
- **Release order:**
  | Release | Quests |
  |---|---|
  | Update 2 | GusWeights, PeteHeatTest, PeteSlag (Ledger page 2) at Old Smokey; HollisHeavy (Ledger page 1) at the Quarry |
  | weekly drop after Update 2 | ReedBell (Ledger page 4) at Lake Rust |
  | Season 1 | TessaRig (Widowmaker Pass), DustyNeon (Ledger page 3) |
  | Season 2 | BirchStranded, GrannyTow (Ledger page 5), the Marlowe ending |
- **Done when:** each step kind counts on the server; quitting mid-quest keeps the step; "Not now" can be undone by
  talking again; finishing pays once and adds the Ledger page to the Codex.

---

## S0. What exists for Season 1
| Thing | Code | State |
|---|---|---|
| The Dustbowl | World/Dustbowl, DustbowlDetail (Widowmaker Pass, ghost town, chapel, water tower, windmill) | built, behind the frontier list |
| Dusty, Tessa (NPCs and lines) | Config/Story, World/Npcs | data exists |
| Season pass | nothing (PASS_AND_DAILIES PS-2 is design only) | not built |
| New vehicles | Config/Vehicles has 8 | none of the Season 1 picks |
| Skill Ranks | branch `wip-mastery` (reference only, decision 1) | not on main |
| Yard Crew, yard storage | nothing | not built |
| Legacy stars, Legend Contracts | nothing | not built |
Clean-up found while checking: **Config/Vehicles still has old `price` fields** (Heavy-Duty Pickup 1,800, Flatbed
7,000) while Config/Shops charges 4,000 and 50,000. Shops is the truth. Remove the Vehicles price fields or make them
match, and check no UI reads them (small build task, any time).

## S1. The Dustbowl opens
- Open with the per-area list (UPDATE1_SPECS U6). Tier 4 to enter (bible decision 5): a sign at the foot of
  Widowmaker Pass, "Tier 4 and up. The desert eats beginners." Lower tiers can drive up and look but the ghost town's
  wrecks and shops stay locked for them.
- **Widowmaker Pass (three keys, MAP_STORY):** any truck can climb it slowly in low gear; the **Pass Rig** truck part
  (TessaRig quest reward: haul 12 engine blocks from the Quarry) makes the climb easy (+grip on rock and sand); the
  long way round via the dry Ford also works (4 more minutes). Pass Rig is a Config/Parts entry in the tires slot,
  equal in value to Mud Tires (sidegrade: great on sand and rock, worse in mud).
- **Loot:** RegionLoot.Dustbowl: classics more often (the Dustbowl is "classics, ghost town"), Sun-Baked mutation
  (bible region table) on 15% of wrecks: paint faded, value ×1.3, a tan glint.
- **Dusty's quest DustyNeon (Ledger page 3):** find the three lost neon letters of the motel sign around the ghost
  town, bring them back; the sign lights up for that player and stays lit in their world forever (per-player visual).
- **Beacon** at the motel (UPDATE25_AND_3_SPECS A6). Region card: DETAILS_BOOK 12.
- **Dust storm weather** (new Config/Weather entry for the Dustbowl only): visibility drops, rare finds +1 step for
  3 minutes (same shape as the storm happening), every 30-45 minutes.

## S2. Season pass 1 "Desert Heat"
**Rules (bible 11, PASS_AND_DAILIES):** everything has a free path; the Season Vehicle is a sidegrade; no coin
multipliers; Parker creates the product and sets the price; server receipt checks, idempotent, Ledger logged; kill
switch flag `pass`.
- **Length:** 8 weeks. 40 levels.
- **XP per level:** 300 + 10 × level (level 1 = 310, level 40 = 700; 20,200 XP in total).
- **XP sources (server):** strip finished 5, sale 10 (FULL LOAD sale 20), contract 25, daily job 60, convoy
  contribution 15, restoration finished 150, quest step 40, time trial medal 50, Car Show entry 50. Normal play gives
  about 400 XP an hour.
- **Weekly cap:** 3,000 XP (about 7.5 hours of play); the cap resets Monday 00:00 UTC. Unused cap does NOT roll over,
  but a player who joins late in the season gets a catch-up: the cap is 3,000 × weeks since the season started, minus
  what they earned. So nobody is locked out by starting late.
- **Coin rewards are tier-scaled** (base × 1, 3, 8, 20, 50 like daily jobs), so they matter at every tier.

| Levels | Free track | Premium track |
|---|---|---|
| 1 | coin bag (base 200) | Pass Starter (retro pickup, same stats as the Starter Pickup, its own look) |
| 2-4 | Desert Tan paint, coin bag, 10 Gold Bolts | sand-camo wrap, cactus antenna topper, 50 Bolts |
| 5 | horn "Rattlesnake" | underglow "Sunset" |
| 6-9 | coin bags, tumbleweed yard decor | bull bar "Longhorn", rim set "Sand Spoke", 50 Bolts |
| 10 | title "Sand Rat" | Parts crate (odds shown) |
| 11-14 | coin bags, 10 Bolts | exhaust smoke "Dust Devil", plate frame "Route 66-ish", 50 Bolts |
| 15 | yard sign "Ghost Town Salvage" | mud flaps "Rattler" |
| 16-19 | coin bags, cow-skull decor | decal pack "Desert Heat", 50 Bolts |
| 20 | Parts crate (odds shown) | trophy mount "Golden Cactus" |
| 21-24 | coin bags, 10 Bolts | paint finish "Sun-Bleached Chrome", 50 Bolts |
| 25 | emote "Wipe brow" | emote "Heat wave" |
| 26-29 | coin bags, windmill yard decor | light bar "High Noon", 50 Bolts |
| 30 | title "Desert Hauler" | horn "Steam Whistle" |
| 31-34 | coin bags, 10 Bolts | wheel set "Dune Paddle", 50 Bolts |
| 35 | Parts crate (odds shown) | yard gate "Ghost Town Arch" |
| 36-39 | coin bags | crate, 50 Bolts |
| 40 | title "Dustbowl Legend" and the Golden Tumbleweed trophy | **Season Vehicle: the Sunchaser** |
- Totals: free about 50 Bolts, premium about 450 Bolts (a buyer earns back a little of the next pass, as is normal).
- **The Sunchaser (Season Vehicle):** a long, low desert hauler with a covered bed. Sidegrade: the biggest bed at
  tier 3 (Flatbed-sized cargo) but slower (top speed -15% against the Flatbed) and poor in mud. It never out-earns the
  best free vehicle of its tier (rule). After Season 1 it becomes a **free restore project**: a sand-buried Sunchaser
  frame appears in the Dustbowl for anyone at tier 4, restorable on the bench like any car (bible PASS rule 2).
- **UI:** a Pass tab in the HUD dock; a level bar; "Claim all" button; premium items show a lock and "Premium" for
  free players, never a pop-up.

## S3. Three new vehicles (from DESIGN/VEHICLE_ROSTER.md, picked for the desert and the late game)
| Vehicle | Tier | Price (target: about 45 minutes of that tier's income) | Job in the triangle | Weakness |
|---|---|---|---|---|
| Rollback Wrecker | 2 | 60,000 | work: slides a whole wreck onto its bed (no rope swing), any class up to Van | tiny cargo (2 / 400) |
| Dump Truck | 3 | 180,000 | capacity: 12 / 2,600 bulk, tips the whole load into yard storage in one go (S5) | slow (40), poor off-road |
| Dune Buggy | 4 | 350,000 | reach: flies over sand and rock, best on Widowmaker Pass | 1 / 150 cargo, no tow |
Prices go in Config/Shops (the truth). Meshes: the art lane's car kit; plain bodies are fine first.
**Plus the Heavy Trailer** (tier 4, 2,400 kg, County Trailer Sales, about 250,000): a trailer, not one of the three
vehicles. ECONOMY_CHECK E5 needs it so late trips carry about 5,000 kg. Catalytic Converters (ECONOMY_CHECK E3) arrive
with the Dustbowl.

## S4. Skill Ranks (decision 1)
- Four skills, ranks from lifetime counts (stats already saved), 5 ranks each:
  | Skill | Counts | Rank thresholds | Perk per rank (max at rank 5) |
  |---|---|---|---|
  | Salvage | strips finished | 50, 250, 1,000, 4,000, 12,000 | strip hold time -0.5% (−2.5%) |
  | Hauling | kg sold | 5,000, 50,000, 250,000, 1,000,000, 4,000,000 | bed capacity +0.5% (+2.5%) |
  | Processing | machine batches | 50, 300, 1,500, 6,000, 20,000 | machine speed +0.5% (+2.5%) |
  | Exploring | regions, secrets, plates, hubcaps found | 5, 15, 30, 50, 80 | truck top speed off-road +0.5% (+2.5%) |
- All four at max = 10% in total spread over four different things (decision 1 cap).
- Each rank: a title ("Salvager III"), a badge at rank 5, a toast and a small celebration. Shown on the Stats panel
  with progress bars.
- Existing players get their ranks at once from their saved stats when Season 1 starts (a nice surprise).
- The `wip-mastery` branch is reference only; build fresh on main.

## S5. Yard Crew and yard storage (bible 22.3, DETAILS_BOOK 8)
- **Yard storage shed:** placed like a machine. Holds materials (not parts) up to: tier 3 5,000 kg, tier 4 15,000 kg,
  tier 5 40,000 kg. "Store" moves materials from hands or truck into it; the Dump Truck tips straight into it.
- **Hire** at the Yard Office: slots, hire fees and wages exactly as DETAILS_BOOK 8 (tier 3: 2 slots, 25,000 hire,
  1,500 per 10 min; tier 4: 4, 80,000, 4,000; tier 5: 6, 250,000, 10,000).
- **Jobs:** Machine operator (keeps one machine fed from storage, moves output back to storage) or Bay stripper
  (strips a towed wreck on your Dismantle Bay at 50% of your speed; loot goes to storage, parts to the stash).
- **Rules:** they work only while the owner is in the server; a crew member never sells (selling stays the player's
  trip); wages are a Ledger sink every 10 minutes, and if the owner cannot pay, crew stop and say "We'll wait." (no
  debt). Target: a full crew adds 30-50% to that tier's income per hour, never more; tune the wage if it does.
- Each crew member: a name from a list ("Big Lou", "Tess", "Moose", "Dot"...), the owner's yard colour on the uniform,
  a greeting line when the owner arrives, and they visibly carry scrap between storage and machines.
- Performance: crew are simple animated models walking fixed paths between pads (no pathfinding), max 6 per yard.

## S6. Legacy stars (bible 25.2)
- From ProgressionService's lifetime earned: stars = floor((lifetime - 2,500,000) / 2,500,000) once lifetime ≥
  5,000,000. No save needed beyond lifetime (already saved).
- Shown on the nameplate (a small star and number), the yard sign and leaderboards. Unlocks at 5, 10, 25, 50 stars
  (bible 25.2). Badge for the first star.

## S7. Legend Contract: the Ironworks Teardown (bible 25.3)
- Once a day per server at a random time between 18:00 and 22:00 UTC (announced 10 minutes before): a huge
  industrial wreck (a dead factory press) appears in the Ironworks scrapyard.
- 60 strip steps in total; each player's steps are counted. It needs a Hydraulic Shear or better. Any number of
  players can join; 4 is the sweet spot (about 15 minutes).
- Pay when done: a big pool (base 20,000 × the average tier of helpers) split by steps done, plus a guaranteed Epic
  part for everyone who did at least 5 steps, and a crew trophy for crews with 3+ members taking part.
- Leaves after 30 minutes if not finished; partial pay at 50% for the steps done.

## S8. Season launch
- Dates: about week 10 after launch (section 27). Built during weeks 8-10 next to Update 3 polish. The planned week
  off (section 16, every 6-8 weeks) comes right after Season 1 ships, not before.
- Launch weekend: "Dust Storm Weekend": dust storms every 20 minutes in the Dustbowl, double pass XP for the first
  48 hours (pass XP only, never coins).
- Patch notes and a trailer clip: the Sunchaser climbing Widowmaker Pass in a dust storm.
- Checks before release: two-account pass test (free never gets premium; buying mid-season grants all premium
  rewards up to the current level once); refund or revoked pass removes only future grants; crew wages can never go
  negative; Skill Ranks from saved stats are correct for three real old profiles.
