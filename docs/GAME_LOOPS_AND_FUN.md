# Game loops and fun (map lane synthesis, 2026-12-07)

Owner, 2026-12-07: think the whole game out first, keep it fun (repetition is fine if it is fun), then overhaul and perfect the
map and areas, starting with the Stunt Park. This page pulls the existing plans (CORE_LOOP, MONEY_AND_FUN, MAP_FUN_PLAN,
MAP_STORY, EXPLORATION_AND_EVENTS) into one picture and says what the WORLD has to do for each loop. It does not change the
economy; numbers stay in the planner and build lanes. Anything marked ASK needs a build or planner change and is written up
at the bottom.

## 1. The fun rule
A loop can repeat for hours if every lap has four things:
1. A clear verb that feels good on its own (strip, haul, jump, drift).
2. A short lap (30 to 90 seconds before the next payoff).
3. Feedback you can see and hear (a coin burst, a number, a thud, a bigger pile).
4. A visible next step (a tool, a truck, a gate, a place you cannot reach yet).
If one is missing the loop feels like work. The map's job is mostly 3 and 4: make the payoff visible and make the next step
visible from where you stand.

## 2. The loops, by time scale
| Scale | Loop | What the player does | What the world shows |
|---|---|---|---|
| 30 s | Strip | Walk to a wreck, torch it, parts or scrap drop | Wreck markers you can see from the road, sparks, a growing pile |
| 2 min | Haul and sell | Load the truck, drive the yard road, sell at the Dealer | A road with signs and landmarks, the Dealer row reading as a market street, coin burst |
| 10 min | Upgrade rung | Save for the next tool or truck, buy at Miller's or the Dealer | The goal line plus a shop window that shows the next thing (MAP: shop frontage, ShopDetail) |
| 30 min | Trip | Drive to a region for better wrecks (Pine Ridge, Quarry, Smokey) | Each region looks different from the horizon (silhouette, color, fog) so you know where you are |
| Session | Gate | Open a frontier (toll bridge, Widowmaker, Frost Gate, boardwalk) | A gate you can see long before you can pass it |
| Week | Collect | Plates, codex, ledger pages, restore a car | Plates and landmarks are placed to pull you through every region at least once |
Side loops (play with no pressure): Speedway laps, Stunt Park jumps, drift pad, Town Square hangout, drive-in, lake fishing
rig. They are the reason to come back when the main loop is paused, so they must be fun with zero reward.

## 3. What each place is FOR
| Place | Role in the loops | Map must deliver | State |
|---|---|---|---|
| Westfield | Hub: sell, buy, tutorial, spawn | Readable shop street, short walks between hubs, no dead zones | Market street, hubs dressed, furniture done |
| Ironworks | Machines and the next rung | Industrial look, warehouses you can tell apart, machines visible | Warehouse detail, stains and puddles done |
| Pine Ridge | First trip, logging wrecks, barn find | Forest silhouette, sawmill landmark, garages with wrecks | Sawmill and garages detailed; walk-through pending |
| Crusher Quarry | Heavy wrecks, height spike | A clear drop in, a haul road out, rim fenced | Rim fenced; haul road feel pending |
| Lake Rust | Calm side trip, ferry gate | Pier, reeds, rowboat | Done, ferry gate not built |
| Speedway | Pure fun, drift, races | Tire wall, arch, stand, billboards | Done |
| Stunt Park | Pure fun: jump, bounce, drift, pipe | Learn it in 10 seconds, feedback on every jump, a return lane so laps are fast | Junkyard playground, no signage |
| Old Smokey | Late region, volcano, toll gate | Glow, embers, silhouettes | Detailed; summit run pending |
| Dustbowl, Bogwater, Whiteout | Season regions | Strong biome look | Plants and props done |

## 4. Stunt Park: why it is the test case
It is the purest "fun with no reward" place, so it shows whether the fun rule works with no economy behind it.
- Verb: launch. Lap: drive up, jump, land, drive back (about 40 s). Feedback: how far you flew. Next step: the next bigger ramp.
- First version was too much signage (distance posts, chevrons, how-to boards). The owner called that out: a park should be a
  spot you find and poke around in, not a venue with labels. So the second pass is a junkyard playground with nothing to read.
- What is there now: a half pipe, the Big One mega ramp with wrecked cars in its gap, a whoops track, a container yard you
  drive up, jump across and roll down, a scaffold lookout you climb on foot, tire walls, a little paint. The pad is bigger.
- Why it is fun without a score: every piece is a different kind of verb (launch, carve, bump, climb, find), you can see the
  next thing to try from where you are, and nothing is explained, so poking at it is the game.
- Physics numbers on the original lanes, pads and ice stay exactly as Q17 proved; new ramps use modest angles and wide slabs.
- Hook for later scoring: each landing ramp carries Attributes StuntZone, JumpLane and GapStuds so the build lane can read a
  jump score without touching the map.

## 5. Repetition that stays fun (checklist the map uses on every area)
- Two ways to do the same lap (a short risky road and a long safe one), so repeats feel like choices.
- A landmark in sight from every decision point, so nobody gets lost and quits.
- One surprise per minute of driving (a train, a balloon, a skull, a sign joke) so the same road is never quite the same.
- Dead-end tolerance: nothing blocks a truck for good; every pit, ramp and bridge has a way out (Rescue and MapAudit).
- A pause place: somewhere to stop (bench, fire, fountain, bleachers) that looks good enough to screenshot.

## 6. ASK (needs build or planner; not done by the map lane)
1. Stunt Park scoring: read StuntZone, JumpLane, GapStuds on landing parts; pay nothing at first, show a best-jump number and
   a toast. Owner has asked for the park to be perfected, so this moves out of "optional, last" if the owner agrees.
2. HUD "next rung" line (CORE_LOOP "Not built yet") so the 10 minute loop always has a visible target.
3. Region arrival banner (name, one line) the first time you cross into Pine Ridge, Quarry, Smokey, etc.
4. A short coin-burst and sound when a Sell Pad pays (feedback, loop 2). Map has no say here.
5. Time trial or lap timer for the Speedway (fun loop with a number) using the arch posts already placed.
