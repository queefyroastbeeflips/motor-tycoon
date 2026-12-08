# MOTOR TYCOON: THE DETAILS BOOK

Third document in the set (planner, 2026-12-08). GAME_BIBLE.md says what the game is for; SYSTEMS_SPEC.md says how
each system works; this book holds the small, concrete things a lane needs while building: exact words, lists, tables,
screens, sounds, edge cases. Use them as written unless you have a better idea; if you change one, change it here.

Contents: 1 First 15 minutes script, 2 Every screen, 3 Every sound, 4 Words and toasts, 5 Badges, 6 Daily jobs pool,
7 Truck parts and upgrades, 8 Yard Crew numbers, 9 Leaderboards, 10 Car Show, 11 Holiday and seasonal calendar,
12 Region cards, 13 Codes and community, 14 Edge cases, 15 Per-tier balance sheet, 16 Confusion points and fixes,
17 Store page and promo beats, 18 Content backlog (ideas parked for later)

---

## 1. The first 15 minutes, written out

Pip is the guide (a kid scrapper, cap on backwards, cheeky, never mean). Pip's lines are short and show for 4 s in a
speech bubble over Pip's head and in the toast line. No dialogue box that blocks the screen. Every line can be skipped
by just doing the thing.

| # | Trigger | Goal line (top) | Pip says | Guide arrow points at |
|---|---|---|---|---|
| 1 | spawn | Hold E on a crate to strip it | "New guy? Bet I can strip a crate faster than you." | nearest Metal Crate |
| 2 | first step done | Hold E again | (none: the "1 / 2" toast is enough) | same crate |
| 3 | crate stripped | Strip two more things | "Not bad. Scrap's worth money, you know." | next nearest object |
| 4 | carry over 30 or 3 objects stripped | Sell at the Scrap Dealer | "Dealer's the yellow junk pile. Go get paid." | Local Scrap Dealer |
| 5 | first sale | Get your free truck at the Starter Garage | "Cash! Now get a truck, walking is for losers." | Starter Garage |
| 6 | truck spawned | Drive to a Car Wreck and strip it | "Wrecks are the big money. Park close, the loot goes in your bed." | nearest Car Wreck in Open Country |
| 7 | wreck stripped into the bed | Sell your load | "Look at that bed. Dealer. Now." | Dealer |
| 8 | second sale | Buy a Cutting Torch at Miller's ($150) | "Get a torch. Hands are slow." | Miller's Hardware |
| 9 | torch bought | Strip something with your torch | "See? One step faster. Told ya." | nearest object |
| 10 | first torch strip | Buy a Sorting Conveyor ($400) | "Real scrappers own machines. Ironworks Equipment." | Ironworks Equipment |
| 11 | conveyor bought | Place it in your yard | "Your yard's by the Yard Office. Put that thing down." | Yard Office, then the yard |
| 12 | placed | Run 10 Mixed Scrap through it | "Sorted scrap sells for more. Science." | your conveyor |
| 13 | processed | Earn $1,500 in sales to reach Tier 1 | "Okay okay, you're good. See you around." (Pip leaves, waving) | Dealer when carrying half or more |
After step 13 Pip pops up once per region later as a gag ("You again?!"). The goal line then follows the upgrade
ladder and the reveal schedule (bible section 4).

Rules for the script:
- A step never waits on a timer. A player who does step 8 before step 6 just skips ahead.
- If a player has not progressed in 90 s, the arrow pulses and Pip repeats the line once. Never more than once.
- Returning players with tutorial steps done never see Pip's tutorial lines again. A "Replay tutorial" button lives in
  settings.

---

## 2. Every screen (UI inventory)

Phone-first rules for all: 44 px minimum buttons, one panel at a time, X in the top right and tap-outside closes,
B closes on controller, panels never cover the bottom carry bar.

| Screen | Opens from | Shows | Main actions |
|---|---|---|---|
| HUD | always | money (top right), goal line (top), carry and truck bar (bottom), weather/RUSH/detector tags, next-rung line, minimap (top left, toggle) | tap goal line to ping the arrow again |
| Shop | the shop's counter prompt | items, price, blurb, tier lock | Buy, (Fit for truck parts) |
| Sell | the Dealer prompt | each material in hands and truck, unit price, total, friends bonus tag | Sell all, Sell one |
| Yard | Yard button | unplaced machines, placed count, expansion price | Place, Pick up, Expand, Visit yard |
| Garage | Starter Garage prompt | owned trucks with thumbnail, active truck, parts per slot | Spawn, Fit part, Paint |
| Paint | Paint button | swatches with lock reasons ("Codex 10", "Rush") | tap to paint live |
| Codex | Codex button | groups, entries, conditions, milestones | none (read) |
| Titles | Titles button | earned and locked titles with "how" | Wear |
| Stats | Titles panel tab | lifetime numbers, personal bests | none |
| Contracts | Contract Board prompt | 3 orders with timer | Deliver |
| Convoy | Convoy board prompt | order, progress bar, your share so far | Contribute |
| Map | Map button | regions (discovered only), shops, your yard, your truck, events, waypoint | Set waypoint, (Beacon travel later) |
| Daily | auto on first join of a day | streak day, today's reward, next reward | Claim (auto), close |
| While you were away | auto on join if machines finished | list of finished jobs and where the output went | OK |
| Settings | gear button | sound sliders, reduced motion, sprint toggle, camera, titles toggle, replay tutorial, bug report | toggles |
| Notifications | none (toasts) | top of screen, queue of 3 | tap to dismiss |
| Shop (Robux, later) | Shop button | passes, Bolts, cosmetics, odds for rolls | Buy |
Missing screens are added here when built.

---

## 3. Every sound (cue sheet)

Volume groups: Effects, Vehicles, Ambient, Music, UI. Priority 1 = must exist at launch.
| Event | Sound | Priority |
|---|---|---|
| strip step | short metal clank plus spark crackle, pitch rises per step and with combo | 1 |
| strip final | heavier clunk and a bright ding | 1 |
| loot in hands | soft clatter | 1 |
| loot in truck bed | heavier thud, deeper with bundles | 1 |
| sell | cash register plus coin cascade (longer for bigger sales) | 1 |
| first sale / tier up | short brass fanfare | 1 |
| rare find by rarity | rising chime: 1 note uncommon, 2 rare, 3 epic, full jingle legendary | 1 |
| purchase | cha-ching and a paper rustle | 1 |
| refusal | soft low "bonk" (never harsh) | 1 |
| button tap | light click | 1 |
| truck engine | idle, rev with throttle, lower with load | 1 |
| horn | per truck (classic honk, air horn on big trucks) | 1 |
| tow hook | chain rattle and a clunk | 1 |
| machine working | per machine: conveyor rattle, press hiss and thump, crusher crunch | 1 |
| machine done | puff and ding | 1 |
| rain / storm | rain loop, thunder on storm | 1 |
| region ambience | town chatter and birds, foundry hum, forest wind, lake water and gulls, volcano rumble | 2 |
| radio | crackle when tuning, Rosa's voice later (text first) | 2 |
| event start | distant siren or crash for pileup, truck horn for spill | 2 |
| Scrap Rush | upbeat sting and a looping drum under music | 2 |
| combo | each level a higher spark tick, x10 a small whoosh | 2 |
| yard dog | bark, happy whine | 3 |
| music | light, upbeat country-rock / lo-fi garage loops, one per mood (day, night, rush) | 2 |
Only ids approved for the owner's account (docs/CONTENT/AUDIO_IDS.md). Short and not shrill; kids play with sound on.

---

## 4. Words and toasts (the house style, with the canonical texts)

Voice: dry, warm, a little silly. Under 60 characters per toast. Numbers with separators. No exclamation spam: one
"!" at most, only for real wins.
| Situation | Text |
|---|---|
| strip step | "1 / 3" |
| strip done | "Stripped! +6 Steel Sheet, +2 Copper Wire" |
| sale | "+$340" (floating) and "Sold 68 items for $340" |
| full load sale | "FULL LOAD! +$17 bonus" |
| too heavy, truck far | "Too heavy to carry. Bring your truck closer." |
| truck full | "Truck's full. Sell or unload first." |
| cannot afford | "You need $450 more." |
| tier locked | "Unlocks at Tier 2." |
| tier up | "Tier 1! Westfield Motors has new trucks." |
| rare find | "Rare find: Gold Wire!" (rarity colour) |
| legendary (server) | "Parker found a Vintage Badge!" |
| Codex new | "New Codex entry: Storm Wreck (+$50)" |
| daily | "Day 3 in a row: +$100 and Daily Teal paint" |
| machine done | "Your Metal Press finished: 6 Steel Bundles" |
| event start | the event's clue text, then "Event: Cargo Spill (10 min)" |
| not your thing | "That's not yours." |
| first-time tip (mud) | "Mud slows normal tires. Off-road tires help." |
Never: "Error", "Invalid", "Failed", raw ids, or blame ("You did it wrong").

---

## 5. Roblox badges (Parker creates them in Creator Hub; the build lane awards them)

Badges show on the game page and on player profiles, so they double as advertising. Keep names fun.
| Badge | How |
|---|---|
| Welcome to Westfield | join once |
| First Paycheck | first sale |
| Wheels | get your first truck |
| Tool Time | buy your first tool |
| Open for Business | place your first machine |
| Tier 1 / Tier 2 / Tier 3 / Tier 4 / Tier 5 | reach each tier (five badges) |
| Lucky Find | first Rare |
| Purple Haze | first Epic |
| Gold Rush | first Legendary |
| Tow Pro | first wreck towed onto your Dismantle Bay |
| Night Shift | strip a Night Wreck |
| Storm Chaser | strip a Storm Wreck |
| I Believe | find the Ghost Car's wreck |
| Tuned In | find the radio's Abandoned Car |
| Grave Digger | dig up the Buried Cadillac |
| Barn Finder | find the hidden barn |
| Team Player | finish a convoy |
| Week Warrior | 7-day daily streak |
| Rush Hour | strip something during Scrap Rush |
| Bookworm | complete any Codex group |
| Full Load | sell a truck that is 90% full or more |
| Combo King | reach a x10 strip combo |
| Sky High | jump 150 studs at the Stunt Park |
| Last Hauler | finish the story (Season 2) |

---

## 6. Daily jobs pool (Mayor Cho's board, Update 1)

Three a day per player, picked from this pool by server day plus player id (so friends differ). Rewards are coins plus
pass XP when the pass exists. One free reroll a day. Never a job that needs a purchase the player cannot make.
| Job | Target | Coins |
|---|---|---|
| Strip appliances | 5 | 100 |
| Strip crates | 8 | 80 |
| Strip Car Wrecks | 3 | 150 |
| Sell copper wire | 30 units | 120 |
| Sell a full load | 1 truck at 90%+ | 150 |
| Run machine batches | 10 | 120 |
| Deliver a contract | 1 | 150 |
| Contribute to a convoy | 50 kg | 150 |
| Tow a wreck to your bay | 1 (tier 1+) | 200 |
| Find a Rare or better | 1 | 250 |
| Visit a region | Pine Ridge / Lake Rust / Ironworks (rotates) | 80 |
| Strip during a storm | 1 object (only offered on stormy days) | 150 |
| Strip at night | 2 objects | 120 |
| Combo | reach x5 | 100 |
| Land a jump | Stunt Park, any ramp | 80 |
| Lap | finish 1 Speedway lap | 80 |
| Sell 500 kg | total today | 200 |
| Pick up a bundle crate | 3 crates | 100 |
Rewards scale with tier: x1 at tiers 0 to 1, x3 tier 2, x8 tier 3, x20 tier 4, x50 tier 5 (so they stay worth doing).

---

## 7. Truck parts and upgrades (Config/Parts exists: five slots, parts belong to the player, fit any truck)

Built today: tires (Street, All-Terrain 600, Mud 1,800 T1, ...), engine (Stock, Tuned 900 +8% speed, Turbo 2,800 T1
+16%, ...), bed (Stock, Hauler 700 less load slowdown, ...), plus the garage's Apex Engine (T2) and Monster Tires (T3).
Target shape for every slot (fill gaps when building):
| Slot | Rungs (tier) | Effect | Visible change |
|---|---|---|---|
| Engine | Stock, Tuned (0), Turbo (1), Apex (2), V8 Monster (4) | top speed +8 / +16 / +25 / +35% | louder exhaust, hood scoop, flames on Apex+ |
| Tires | Street, All-Terrain (0), Mud (1), Monster (3) | mud grip, bumpiness | chunkier tyres, lift |
| Bed | Stock, Hauler (0), Heavy (2) | less slowdown under load | side rails, taller walls |
| Hitch | Stock, Tow-Rated (1), Heavy Tow (3) | less tow slowdown | visible hitch, chains |
| Suspension | Stock, Lifted (1), Off-Road (2) | less tipping, better rough ground | taller stance |
Caps: the best stack on a tier N truck never beats a stock tier N+1 truck in its own speciality (bible section 8).

---

## 8. Yard Crew numbers (Update 3, tier 3+)

| Tier | Crew slots | Hire fee (once) | Wage (every 10 min, only while you are online) |
|---|---|---|---|
| 3 | 2 | 25,000 each | 1,500 each |
| 4 | 4 | 80,000 each | 4,000 each |
| 5 | 6 | 250,000 each | 10,000 each |
Jobs: Machine operator (keeps one machine fed from yard storage and moves output to storage), Bay stripper (strips a
towed wreck at 50% of your speed). A crew member never sells; selling is always the player's trip. Wages stop when
the yard is empty or you dismiss them. Crew have random names from a list ("Big Lou", "Tess", "Moose", "Dot") and
greet you when you arrive. Target: a full crew adds 30 to 50% to a tier's income per hour, never more.

---

## 9. Leaderboards (Update 1)

Four boards in Town Square, plus the same in a Leaderboards tab of Stats.
| Board | Measures | Resets | Prize |
|---|---|---|---|
| Haul of the Week | kg sold this week | Saturday at Scrap Rush | top 10: gold plate frame for a week; #1: a "Hauler of the Week" banner in their yard |
| Best Lap | Speedway lap time, any vehicle | weekly | top 3 frame |
| Longest Jump | Stunt Park distance | weekly | top 3 frame |
| Collector | Codex entries | never (all-time) | none, just the name |
Global boards via OrderedDataStore, refreshed every 2 minutes, plus a "this server" view. Server checks: jump and lap
values come from server-measured positions and times, never the client.

---

## 10. Car Show (weekly, Update 2)

Sunday 19:00 UTC, 20 minutes, in Town Square. Six show pads; first come, first parked (a restored car or your
customised truck). For 15 minutes everyone can walk around and give one thumbs-up per car. Last 5 minutes: the top
three light up, get a confetti moment and a Car Show trophy for their yard (gold, silver, bronze, kept forever). No coin
prize. A server with fewer than 4 players runs it with NPC judges (Flash Finnegan picks by star rating).

---

## 11. Holiday and seasonal calendar

One themed event per holiday that falls after launch, ready a week early. Each is a reskin plus one small activity,
built behind a flag so it can be switched on and off without a publish later (and with a publish until then).
| When | Event | What changes | Reward (cosmetic) |
|---|---|---|---|
| Late October | **Haunted Hauls** | night lasts longer, the Ghost Car drives every night, pumpkin wrecks (orange glow) drop candy-corn scrap that sells normally, fog in Pine Ridge | Pumpkin paint, jack-o'-lantern hood ornament |
| Late November | **Thanks-for-the-Scrap** | double Codex entry bonus all week, a giant turkey-shaped scrap pile in Town Square to strip together | Harvest plate frame |
| December | **Winter Wreckland** | snow on Westfield and Pine Ridge, ice patches (like mud but slippy), gift crates in wrecks (a cosmetic or coins), lights on the shops | Candy Cane paint, sleigh-bell horn, snowy yard decor |
| February | **Scrap Hearts** | heart-shaped crates; convoys give +10% | Rose paint |
| Spring break (March/April) | **Spring Clean-up** | every region gets extra roadside wrecks; daily jobs pay double | Spring green paint, flower decor |
| Summer (June to August) | **Summer Car Show season** | Car Show every day for a week, beach props at Lake Rust, a Speedway cup | Summer chrome trim, trophy |
| Back to school (late August) | **Shop Class** | half-price truck parts for the week | Varsity plate |
| Every Saturday | Scrap Rush | as built | Rush Orange (once) |
Holiday cosmetics come back the next year for anyone who missed them. Nothing holiday-only gives power.

---

## 12. Region cards (what a player should find and feel in each place)

Loot mixes are Config/RegionLoot (map lane). Each card: what spawns, the five-minute plan, the landmark, the secret,
the mood. The map lane builds the place; the build lane wires what it needs.

**Westfield (hub).** Spawns: crates 45%, appliances 40%, cabinets 12%, wrecks 3%. Five minutes: strip on foot, sell,
shop. Landmark: the Scrap Dealer junk heap with a giant rusted sign. Secret: the burnt barn clue and the barn trails at
the edge. Mood: sunny, busy, friendly, a radio playing from Dave's Garage. Must have: everything within a 20 s drive.

**Open Country.** Spawns: roadside Car Wrecks in clusters of 3, appliances dumped at field gates. Five minutes: the first
truck run. Landmark: a water tower and a billboard for "Westfield Motors". Mood: open fields, fences, power poles,
birds. Must have: wide, forgiving roads.

**Ironworks District.** Spawns: crates 35%, cabinets 35%, wrecks 15%. Five minutes: a copper run in the open scrapyard,
then the machine shop. Landmark: two smokestacks and the foundry glow. Secret: the locked scrapyard (tier 1). Mood:
heavy, smoky, orange light, clanging. Event anchor: Cargo Spill at the gate.

**Pine Ridge.** Spawns: wrecks 60%. Five minutes: a wreck run down a forest trail, muddy in spots. Landmark: the sawmill
and the fire lookout tower. Secrets: the burnt barn ("NOT THIS BARN"), the hidden merchant clearing, abandoned garages.
Mood: cool shade, wind, quiet. Event anchor: Abandoned Convoy on the long forest road. Mutation later: Burnt.

**Lake Rust.** Spawns: wrecks half sunk at the shore, appliances on the pier. Five minutes: a calm side trip.
Landmark: the rusty pier and Captain Reed's ferry. Secret: the island and the developer's lost truck. Mood: tired,
wet, gulls. Mutation: Flood-Soaked more common here in rain.

**Speedway and Stunt Park.** No loot. Five minutes: laps, jumps. Landmarks: the arch, the Big One ramp. Mood: loud,
fun, announcer Flash Finnegan.

**Crusher Quarry (Update 1).** Spawns: crates 40%, wrecks 35%, cabinets 20%; heavy wrecks and engine blocks. Five
minutes: drive down the haul road, strip deep wrecks, climb out loaded. Landmark: the pit itself and Hollis Voss's
crusher plant. Secret: the Deep Cut (blast permit). Mood: dust, beeping trucks, scale.

**Old Smokey (Update 2).** Spawns: cabinets 40%, crates 30%, wrecks 25%. Five minutes: cross the toll bridge (pay,
ford or jump), hunt in Quiet, leave before the Rumble. Landmark: the glowing peak. Mutation: Slag-Cast. Mood: embers,
red glow, rumbling.

**The Dustbowl (Season 1).** Wrecks 65%, classics. Ghost town motel, Dusty, Ledger page 3. Mutation: Sun-Baked. Mood:
heat shimmer, tumbleweeds, neon at night.

**Bogwater (Season 2).** Wrecks 45%, appliances 25%. Boardwalk, Granny Mire's tow-outs, deep mud (Mud Crawler land).
Mutations: Overgrown, Mud-Caked. Mood: green-brown, frogs, fog.

**Whiteout Valley (Season 2).** Cabinets 30%, wrecks 40%. The Cold Road, Frost Key, the ski lodge and Marlowe.
Mutation: Frozen. Mood: white-blue, wind, silence.

---

## 13. Codes and community

- Codes are typed in Settings > Codes. Each code works once per player and has an end date. Rewards: a paint, a plate
  frame, or a little coin (never more than about 10 minutes of tier-0 income). Launch codes: LAUNCH (paint),
  SCRAPPY (coins), one per update after that, posted in the group and Discord.
- Roblox group: members get the "Crew Member" plate frame. The group wall links the patch notes.
- Discord: channels for patch notes, bug reports, screenshots, suggestions. A weekly screenshot contest (cosmetic prize
  via a code).
- Patch notes every Saturday, format in LAUNCH.md (headline with a clip, New, Changed, Economy, Fixes, Known issues).

---

## 14. Edge cases and what must happen

| Situation | What happens |
|---|---|
| Player leaves mid-strip | the object keeps its stage for 60 s, then resets; nothing paid |
| Player leaves with loot in hands, truck cargo, crates, carried crate, towed wreck, machine jobs | hands and cargo saved; crates and carried crate go to inventory; towed wreck is released back to the world; jobs keep running and deliver next join |
| Server shuts down | BindToClose saves everyone (up to 25 s) |
| Joins a full server (8 yards taken) | cannot happen: server size equals yard slots |
| Two tabs / two servers at once | the second join waits for the session lock, then loads (never two copies of one profile) |
| Truck stuck, flipped or lost | flip prompt (target), Starter Garage hands a fresh truck, rescue volumes in pits |
| Truck despawns with cargo | cargo stays in the profile; the next truck spawn gets it (or the biggest owned truck) |
| Falls off the map | character respawns at the yard; vehicles and crates below the kill plane are returned |
| Buys something twice by double-tapping | the second purchase is refused (owned) or rate limited |
| Machine finishes while the yard is gone (player left) | output delivered on next join |
| Event ends while stripping its object | the strip still completes if started; the object then cleans up |
| Weather changes mid-strip | nothing changes for that strip |
| Tier reached mid-sale | the sale pays first, then the tier banner |
| Two players strip the same wreck | the one who finishes the last step gets the loot; each player's step count is the server's single stage, shown to both |
| Player AFK 20 min | Roblox kicks; saved and freed like a normal leave |
| Data fails to load | kicked with "Could not load your save safely. Please rejoin." Nothing written. |

---

## 15. Per-tier balance sheet (targets; Config and the sims make them real)

| Tier band | Earned needed | Target minutes to reach | Implied average income | Biggest purchase in the band | Minutes of income it should cost |
|---|---|---|---|---|---|
**Updated 2026-12-08 from the pace model (ECONOMY_CHECK.md), with the proposed thresholds 1,500 / 35,000 / 200,000 /
700,000 / 2,500,000 and income +40% a tier. The older table (flat income, today's thresholds) is replaced.**
| Tier band | Earned needed | Reached at | Income while in the band | Biggest purchase in the band | Hours of income it costs |
|---|---|---|---|---|---|
| 0 to 1 | 1,500 | 12 min | ~125 / min | Sorting Conveyor 400, Press 900 | 3 to 8 minutes |
| 1 to 2 | 33,500 | 1.0 h | ~660 / min | Tow Truck 4,500, Heavy Pickup 4,000, Plasma 2,500 | under 10 minutes |
| 2 to 3 | 165,000 | 4.0 h | ~925 / min | Hydraulic Shear 40,000, Flatbed 50,000 | 0.7 to 0.9 h |
| 3 to 4 | 500,000 | 10.5 h | ~1,300 / min | Demolition Rig 300,000 | 3.9 h |
| 4 to 5 | 1,800,000 | 27 h | ~1,800 / min | Industrial Shredder 600,000 | 5.5 h |
| 5 and up | - | - | ~2,500 / min | Wrecking Crane 2,000,000 | 13 h (the dream purchase) |
Check for the first tuning pass: from tier 2 up the targets say income barely grows while prices grow 10 x per rung.
Either income must grow with each rung (the tools multiply loot, so a tier-3 player with the Rig should earn about
3,000 / min, not 1,450) or the top tools must cost less. **Desk check with the real Config numbers: docs/ECONOMY_CHECK.md (the world is short of salvage; fix first).** **The pacing rule is now GAME_BIBLE section 23.7** (Parker
wants a long, Lumber-Tycoon-style late game): the big rungs at tiers 3-5 may take hours, as long as each new tool raises
income by at least 40%, a small goal is always close by, and the HUD shows the time to the next rung. Measure with the
[Pace] log on a real run before changing either side.

---

## 16. Confusion points and fixes (from the stranger test checklist; fill in after each test)

| Where players get stuck | Fix |
|---|---|
| "What do I do?" at spawn | Pip line plus the arrow plus a crate 10 studs away |
| Does not know E is hold, not tap | the prompt ring fills and says "Hold"; tapping shows "Keep holding" |
| Strips with full hands, nothing happens | refusal toast with the reason, arrow points to the Dealer |
| Cannot find the yard | Yard button says "Go to yard" and teleports from anywhere after the tutorial |
| Places a machine but does not know how to use it | a one-time tip "Walk up and hold E to run it" |
| Truck far away, loot goes to hands | the HUD shows "Truck: too far" next to the truck bar |
| Does not understand tiers | the tier bar under the money: "Tier 1: $1,240 / $1,500" |
| Lost on the map | minimap, region banners, landmarks |
Add rows after every playtest. The first ten rows of real findings are worth more than any feature.

---

## 17. Store page and promo beats

- Title: "Motor Tycoon" (Parker confirms the name is free). Subtitle idea: "Strip wrecks. Haul loot. Build your yard."
- Icon: a tow truck pulling a crushed car, bold silhouette, warm sunset (docs/LAUNCH_KIT/art).
- Thumbnails (in order): a loaded truck driving home at sunset; a glowing rare find with sparks; a big yard full of
  machines and crates; the Ghost Car at night; friends in a convoy.
- 30 s trailer beats: strip (sparks) â†’ load (bed fills) â†’ drive (mud splash) â†’ sell (coin cascade) â†’ yard grows (time
  lapse) â†’ glowing legendary â†’ "Your salvage empire starts with one rusty pickup."
- Description: first line is the hook, then 5 short bullets (strip, haul, build, find rares, play with friends), then
  the update schedule ("New update every Saturday").

---

## 18. Content backlog (good ideas parked until the core is proven)

Ideas that fit the pillars but wait for telemetry or a later season: a train that carries scrap between regions with
a loading minigame; a scrap auction run by an NPC every hour (bid with coins against NPCs); a junkyard rhythm minigame
for the press; player-made contracts (post an order, others fill it); a second yard plot in Ironworks (tier 5); a
"wreck of the week" with a story; airplane wrecks at an old airfield (a region for Season 3); boats at Lake Rust (a
salvage dive); a rival yard leaderboard by yard value; a museum that displays the server's best finds; photo contest
built into the game. Write a design note before building any of these; check it with the fun check (bible 22.10).
