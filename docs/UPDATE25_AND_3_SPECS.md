# UPDATE25_AND_3_SPECS: "Friends and Legends" and "Recovery", build-ready (planner, 2026-12-08)

READ FIRST: GAME_BIBLE.md is the source of truth (section 27.2). Design sources: bible 22.6 (beacons), 22.8 (crews,
help flare), 23.3 (Junkyard Legend), 23.6 (Shared Haul), 24.3 (time trials), 24.5 (road happenings), 25.4 (Mentors),
DETAILS_BOOK 10 (Car Show). Code checked 2026-12-08. Same rules as LAUNCH_SPECS.

---

# Part A: Update 2.5 "Friends and Legends" (week 7)

## A0. What exists
| System | Code | State |
|---|---|---|
| Crews | none | not built |
| Shared Haul | PartWorldService knows who owns each part | not built |
| Junkyard Legend | none (BulletinService can carry clues) | not built |
| Time trials | Speedway and Stunt Park are built as places; no timing code | the timing core comes at launch (LAUNCH_SPECS L10) |
| Car Show | none | not built |
| Garage Beacons | none (VehicleService.teleport exists) | not built |

## A1. Crews (bible 22.8)
- **Size:** up to 6. Create at the Yard Office ($1,000, a coin sink), pick a name (filtered, 3-20 characters), one of
  12 colours and a banner shape. Leaving is free; the founder can pass leadership on.
- **Storage:** one DataStore key per crew `Crew_<id>` = {name, colour, banner, members, leader, trophies, created}.
  Each member's profile keeps `crewId`. Writes only on create, join, leave, rename and trophy; UpdateAsync always.
- **Invite:** only to players in the same server (prompt "Invite to crew" on their nameplate or the Yard Office
  list). The invite lasts 60 s.
- **Shows:** crew tag and colour under the name, a crew banner in every member's yard, a crew page in Stats.
- **Perks (bible 22.8):** convoy contributions from crewmates in the same order +5%, inside the same +15% cap as the
  friends bonus. Shared Haul (A2). Legend Contracts later (Season 1+).
- **Join a crewmate:** members write {jobId, placeId} to a MemoryStore every 60 s while online. The crew page shows
  who is online and a "Join" button (TeleportService to that server; full servers say so).
- **Done when:** a 3-player crew survives all members rejoining in different servers; the name is filtered; Join
  works between two live servers.

## A2. Shared Haul (bible 23.6)
- A crewmate or trusted player can load parts **they stripped themselves** into your bed (F at your truck while you
  are within 40 studs). The part becomes yours.
- When you sell, the game pays the helper +20% of each such part's value (Ledger kind "sell", tag "sharedHaul",
  paid to the helper, not taken from you). Each part id can pay a helper bonus once, ever.
- Helper offline at the sale: paid on next join (like convoy credit, 24 h, kept in the save).
- Cap: a helper's Shared Haul bonus per hour is at most 50% of what they sold themselves that hour (stops alt farms).
- Toast to the helper: "+$64 Shared Haul from Parker's load."

## A3. The Junkyard Legend quest (bible 23.3)
- **Items:** Spark Plug Tin (Miller's, $3,000), Brass Gauge (Ironworks Equipment, $4,500), Hood Ornament (Westfield
  Motors, $2,500). Sold to tier 2+. They show as odd collectibles with the description "Someone might want this."
  They are physical quest items (carry, load, stash like parts; never sold back above cost).
- **The place:** the storm drain behind the old Pine Ridge sawmill, marked by a faded red wrench. The map lane
  builds the drain grate (prompt "Drop in", one item at a time), the trap door under the sawmill floor and the small
  room with three plates (each plate shows the item's outline).
- **Logic (new LegendService):** dropping all three items in the drain opens the trap door for that player for 10
  minutes (others see it closed). Putting each item on its plate (any order) awards the **Old Rusty Torch** (saved in
  unlocks), the badge "Junkyard Legend" and a Codex Secrets entry. Items are used up only when the torch is awarded,
  never before.
- **Tool:** Config/ToolLadder and Tools get the Old Rusty Torch: -2 steps, ×1.75, not in any shop, usable from tier 2.
- **Halloween:** from 24 October to 2 November the award is the Haunted Torch (same stats, green flame). A player who
  has one torch can do the quest again in the other window to get the other skin.
- **Clues:** Pip at tier 2 ("Old Rusty had a torch that cut like butter. Never sold it."); a loading-screen picture
  with the red wrench; BulletinService rumour lines in week 1 ("Rusty kept his best stuff under the floor") and week 2
  ("The old sawmill drain never floods. Funny, that."). Radio Rosa repeats them when the radio exists.

## A4. Time trials (bible 24.3)
- Uses the launch timing core (LAUNCH_SPECS L10). New routes in Config/TimeTrials: Pine Ridge Trail, Ironworks Loop,
  Lake Rust Shore (Speedway lap and Stunt Park jumps already exist from launch).
- **Medal times:** the map lane drives each route in the starter pickup 5 times. Gold = their best + 10%, silver
  + 25%, bronze + 50%. Written into the config with the date.
- **Ghost:** the client records your truck 5 times a second; your best run is saved per route (`trialGhosts`, up to
  300 points per route, compressed to 0.5-stud integers). A translucent copy of your truck drives the ghost.
- **Rewards:** the first gold per route pays 2,000 × tier once (Ledger kind "trial") and a badge. Times feed the
  Best Lap style leaderboard per route.
- **Done when:** a run cannot finish with a skipped checkpoint; the ghost replays after rejoin; the gold pays once.

## A5. Car Show (DETAILS_BOOK 10)
- **When:** Sunday 19:00 UTC, every server, 20 minutes; a 10-minute warning toast and minimap marker.
- **Pads:** six show pads in Town Square (map lane). Drive a restored car or your truck onto a free pad and press
  "Enter"; you can leave the car and walk around.
- **Voting:** 15 minutes; each player gives one thumbs-up per car, not to their own. Server counts.
- **Result:** top three get confetti, a trophy for the yard (gold, silver, bronze, kept forever, the date on it)
  and the title "Show Winner" for a week. No coins.
- **Few players:** under 4 players, Flash Finnegan (NPC) judges by star rating and paint (a fixed formula).
- **Done when:** a 4-player test runs the whole show with the timer, votes and trophies.

## A6. Garage Beacons (bible 22.6)
- One beacon per region at its garage or entrance (map lane places them; Westfield's is the Starter Garage).
- First visit lights the beacon (saved in discoveries `beacon_<region>`) with a toast and badge for all.
- At a lit beacon or the Starter Garage: "Travel" opens a list of lit beacons. Free. Cooldown 2 minutes.
- **Only with an empty bed and nothing towed** ("Haul it home: loaded trucks can't use beacons"). The haul home
  stays the main event (bible 23.1).
- Uses VehicleService.teleport (keeps the trailer behind the truck).

## A7. Release (Update 2.5)
Two-player and four-player tests for crews, Shared Haul and the Car Show; one stranger tries the Legend quest from
the clues alone (log how long it takes; under an hour is fine, it is meant to be a mystery). Patch notes should not
spoil the quest: "Something is hidden in Pine Ridge."

---

# Part B: Update 3 "Recovery" (weeks 8-9)

## B0. What exists
| System | Code | State |
|---|---|---|
| Winch and recovery jobs | WinchService, Config/Winch (Winch Rope 800, Steel Cable 1,600, Heavy Winch 3,000 rating; sites: sunk delivery van, bogged pickup, stranded dump truck) | built, flag `winch` off |
| Garage keys | BarnKeyService, Config/BarnKeys | built, flag `barnKeys` off |
| Recipes | RecipeService, Config/Recipes (Apex Engine, Bigger Bed) | built, flag `recipes` off |
| More tow vehicles | Config/Vehicles, DESIGN/VEHICLE_ROSTER.md | roster designed; check which are in Config |
| Road happenings | none | not built |
| Help flare and Mentors | none | not built |

## B1. Turn on what is built
- TEST place: Update 1 and 2 flags on, plus `winch`, `barnKeys`, `recipes`.
- Winch: stuck in mud, winch out with each cable; a recovery job pays once; the stuck truck can never be flung (the
  service anchors it); leaving mid-job cleans up.
- Barn keys: a key drops at the configured rate; the garage opens once per window; the parts are Rare or better and
  land in the world records (not as money).
- Recipes: Apex Engine and Bigger Bed build from real parts; a craft never half-happens (take everything or nothing).
- Flags off: keys, cables and recipe results stay saved.

## B2. More tow vehicles
- Compare DESIGN/VEHICLE_ROSTER.md with Config/Vehicles. Add the missing tow vehicles that the roster puts at
  tiers 2-4 (at least one heavy wrecker that can tow Bus and Industrial wrecks, the Config/TowRules ratings).
- Each new vehicle follows the vehicle triangle (bible section 8): better at one job, worse at another. No straight
  upgrades.

## B3. Road happenings (bible 24.5)
- New HappeningService. Per player: driving time counts while in the driver seat and moving. After 8-12 minutes
  (random), roll one happening from Config/Happenings that fits the region and weather.
- Spawn 150-250 studs ahead on the road the player is on (Config/Roads), never in a town centre, never blocking the
  road (shoulder only). Only the target player gets the prompt; others see the prop.
- Gone after 3 minutes if ignored. Max one active per player.
- Rewards: tow tip (50 × tier, Ledger kind "event"), runaway tire (a wheel part in physical mode), spilled scrap
  (a small material pile), Pip's dare (a toast and a personal best). The storm happening waits for Season 2 (27.2).

## B4. Help flare and Mentors (bible 22.8 and 25.4)
- **Fire:** a Flare button in the HUD dock (all tiers). The server picks the reason automatically: "stuck in mud"
  (MudService), "truck flipped", "bed full", else "needs a hand". Cooldown 3 minutes.
- **Seen by all:** a red flare rises over the player (visible from far away), a minimap marker and a toast with the
  reason and region. "Help" on the toast sets the guide arrow there.
- **Close:** the asker presses "Thanks!" (or it expires after 5 minutes, or the asker gets unstuck by themselves).
- **Reward:** every player who was within 25 studs for at least 20 s before "Thanks!" is a rescuer. The world pays
  each rescuer 100 × their tier (Ledger kind "event"), at most 5 rescues paid per hour. Never taken from the asker.
- **Titles:** "Good Samaritan" after 10 rescues; **Mentor ranks** for tier 4+ rescuers helping tier 0-2 players
  (Mentor I at 5, II at 25, III at 100): wrench badge on the nameplate, the Mentor horn at II.
- Abuse limits: one paid rescue per asker-helper pair per day; the asker must have been stuck or stationary.

## B5. Release (Update 3)
Two-player tests for winch jobs, flares and rescues; a fresh profile reaches a barn key and opens the garage; patch
notes with a winch clip.

## B6. Help flare addendum: numbers and edges (claude C21, 2026-12-15)
Numbers live in `src/shared/Config/Flare.luau` (pure rules, tested by `tests/test_flare.luau`, nothing wired).
- Cooldown 180 s; one active flare per player; expires after 300 s; reason chosen by the server (mud, flipped, bed full, else needs a hand).
- Asker must be stuck or nearly stationary (speed under 2); a moving player cannot flare.
- Rescuer: not the asker, within 25 studs for at least 20 s. Pay 100 x rescuer tier (1-5), at most 5 paid per hour per rescuer, one paid rescue per asker/helper pair per day. Ledger kind "event"; paid by the world.
- Good Samaritan at 10 rescues. Mentor I/II/III at 5/25/100 rescues, counted only when a tier 4+ helper aids a tier 0-2 asker.
- Edges still to decide when wiring: asker leaves mid-flare (cancel, pay nobody), rescuer leaves before "Thanks!" (no pay), two askers close together (each flare tracked separately), "Thanks!" spam (ignored after first). Needs a new remote with rate limit and validation, a flag, and a saved rescue counter (bump SCHEMA_VERSION). Studio check: flare visible from far, toast, arrow, two-player rescue.
