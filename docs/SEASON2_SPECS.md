# SEASON2_SPECS: "Mud and Frost", build-ready (planner, 2026-12-08)

READ FIRST: GAME_BIBLE.md is the source of truth (section 27.2: Season 2 = Bogwater, Whiteout Valley, the Marlowe
ending, Guild Jobs; plus season pass 2, Legend Contracts Bus Graveyard and Whiteout Pile-up, the storm happening, the
Mud Run and Ice Run trials). Design sources: MAP_STORY.md (Birch, Granny Mire, the ending), MAP_BALANCE_AND_ROBUX.md
section 5 (ending rewards) and 3.4 (Region Stars), ECONOMY_CHECK.md (Battery Cells, richness), SEASON1_SPECS (quest
system, pass rules). Code checked 2026-12-08. Same rules as LAUNCH_SPECS.

## T0. What exists
| Thing | Code | State |
|---|---|---|
| Bogwater | World/Bogwater (BogRoad, boardwalk grid, mud off the planks with Surface = "Mud", shack, fireflies) | built, behind the frontier list |
| Whiteout Valley | World/WhiteoutValley (secret ColdRoad and FrostRoad, Frost Gate tag `FrostGate`, icy lake `IcePad`, lodge) | built, hidden |
| Mud | MudService | live (trucks get stuck; winch from Update 3) |
| Quests BirchStranded, GrannyTow; NPCs Birch, Granny Mire, Marlowe Finch, Radio Rosa | Config/Story | data only; the quest system ships in Update 2 |
| Marlowe ending, Guild Jobs, Region Stars | none | design only (MAP_BALANCE_AND_ROBUX) |

## T1. Bogwater opens (tier 5)
- Per-area list: Bogwater open. Tier 5 to strip and shop there (bible decision 5); anyone may drive the boardwalk.
- **Three keys (MAP_STORY):** drive the plank road (skill); the Mud Crawler or Monster Tires (gear); Granny Mire tows
  you out for a fee that rises with how deep you sank (pay, her voice line says so). Raise the Mud Crawler to tier 3
  as the launch roster table says, now that tier 3-5 content exists.
- **Loot:** RegionLoot.Bogwater, richness 0.9, Battery Cells and Catalytic Converters (ECONOMY_CHECK E3). Swamp
  wrecks are half-sunk: the first strip step is "Pull it out of the muck" (any winch; without one, two players pulling
  together).
- **Granny's quest GrannyTow (Ledger page 5):** tow her stuck delivery truck out of the deep mud (Heavy Winch or the
  Heavy Wrecker). Reward: page 5 and the badge "Bog Friend".
- **Mud Run time trial:** a boardwalk-and-mud route; medal times set with the Mud Crawler.
- **Legend Contract: the Bus Graveyard:** six sunken buses at the far pier, needs winch plus Shear or better, 2-4
  players, same pay shape as the Ironworks Teardown (SEASON1_SPECS S7).

## T2. Whiteout Valley opens (tier 5, secret)
- The road stays secret (no map entry) until the player finds it. **Three keys to the Frost Gate:** the Frost Key from
  Ranger Birch (BirchStranded: tow three stranded vehicles from the logging track back to the lumber camp); Radio
  Rosa's riddles (drive north with the radio on; the static clears at the start of the Cold Road; needs the truck
  radio weekly drop); or the long climb on foot over the ridge (skill, about 6 minutes, no truck: you can look and
  find plates, and the gate opens from inside once you reach the lodge).
- **Ice:** the frozen lake and the Cold Road are slippery (IcePad); snow chains are a truck part (tires slot, same value
  as Mud Tires, great on ice, worse on sand).
- **Loot:** RegionLoot.WhiteoutValley (add it to ECONOMY_CHECK E3 at richness 0.9 with Battery Cells).
- **Ice Run time trial** across the frozen lake. **Legend Contract: the Whiteout Pile-up:** 10 cars on the ice, needs
  tow or winch to drag each one off the ice before stripping.

## T3. The Marlowe ending (MAP_STORY, MAP_BALANCE_AND_ROBUX section 5)
- **When:** a player with all five Ledger pages talks to Marlowe Finch at the ski lodge.
- **Scene:** a short dialogue (DialogueUi), Marlowe explains he took the Ledger so the Guild could not sell the county's
  wrecks to the quarry company, and asks the player to choose. Lines are in Config/Story.
- **Both endings, free, forever:** Guild Hauler livery for any owned truck, the Guild plate frame (earned only, never
  sold), the title "Last Hauler", a yard trophy, badge "The Last Haul".
- **Restore the Guild:** a crew banner and +10% shared salvage value in convoys with 2 or more Guild-plate holders.
- **Let it go:** a lantern prop, 10% off tolls and one free extra beacon use per day.
- Switch once per season at Marlowe. Both perks measure under about 3% of income (MAP_LAUNCH_PLAN 4.3).
- Finishing unlocks **Guild Jobs** (T4).

## T4. Guild Jobs (the story's endgame loop)
- **Where:** a Guild Board at the ski lodge and one beside Mayor Cho's board in Town Square, for players who finished
  the ending.
- **What:** three jobs a day, each one of Marlowe's old routes: longer than daily jobs (10-20 minutes) and across
  regions. Examples: "Pick up 400 kg of brass at Old Smokey, deliver it to the Bogwater pier"; "Bring three Mint engines
  to Tessa"; "Recover the stranded Guild truck on the Cold Road and tow it to Westfield".
- **Pay:** tier-scaled like daily jobs, about 25 minutes of tier income per job, plus Guild reputation points that
  unlock Guild cosmetics (livery variants, a Guild horn, a Guild yard gate). Reputation never buys power.
- **Save:** `guild = { ending, switchedSeason, rep, jobs = {day, list} }` (schema bump).

## T5. Region Stars (MAP_BALANCE_AND_ROBUX 3.4)
- Every region gets a 5-star checklist: first visit, its landmarks, its plates, its NPC favour, one mastery item (a
  time trial medal or a region Legend Contract). Shown on the region card and the full map.
- Rewards: a region title per region at 5 stars ("Bog Boss", "Ice Road Trucker"...), a star on the map, and counted in
  Completion % (UPDATE2_SPECS C1). Cosmetic only.

## T6. Season pass 2 "Mud and Frost"
Same rules, XP curve, weekly cap and catch-up as SEASON1_SPECS S2. Theme items (free | premium), in the same level
pattern as Season 1:
- Free: Swamp Green and Frost White paints, a lily-pad yard decor, a snowman yard decor, titles "Swamp Rat" and
  "Frostbitten", a Golden Snowflake trophy at 40, coin bags, about 50 Bolts.
- Premium: the **Pass Starter 2** (a snowplough-fronted pickup, Starter stats), frost and moss wraps, chain-wheel rims,
  "Foghorn" and "Moose Call" horns, firefly and aurora underglow, a frozen yard gate, about 450 Bolts, and at level 40
  the **Season Vehicle: the Bogwalker**, a tall swamp-and-snow hauler (sidegrade: best in mud and on ice at tier 4,
  slower on roads and sand). After Season 2 it becomes a free restore project half-sunk in Bogwater.
- **Season 1 rewards stay** with their owners forever; the Sunchaser restore project goes live on the first day of
  Season 2.

## T7. The storm happening (bible 24.5)
- Any region with weather, every 45-75 minutes per server: the sky darkens over one region, a toast announces it, and
  for 3 minutes wrecks stripped inside it roll rarity one step higher (needs partRarity) and the Storm Chaser badge
  counts. Lightning flashes respect reduced motion (no flashing).

## T8. Release order inside Season 2 (to keep each drop inside the scope rule)
| When | What |
|---|---|
| Season 2 day 1 | Bogwater, GrannyTow (page 5), pass 2, the storm happening, Mud Run |
| + 2 weeks (weekly drop) | Whiteout Valley, BirchStranded, Ice Run |
| + 3 weeks | the Marlowe ending and Guild Jobs (now that players can hold all five pages) |
| + 4 weeks | Region Stars, Legend Contracts Bus Graveyard and Whiteout Pile-up |
- The Town Fund (MAP_BALANCE_AND_ROBUX) stays out unless telemetry shows hoarding: the median 20-hour player holding
  over 100,000 coins with nothing to buy (its own rule).

## T9. Checks before release
- Ending: a profile with five pages sees the choice; switching works once per season; a profile with four pages
  cannot reach it.
- Whiteout: each of the three keys gets a player in; the secret road never shows on the map before discovery.
- Bogwater: a truck stuck past the winch's rating can always be towed out by Granny (pay) so nobody is trapped.
- Pass 2: Season 1 items stay; the Sunchaser restore appears for tier 4+.
