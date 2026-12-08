# MOTOR TYCOON: SYSTEMS SPEC (how every system works)

Companion to docs/GAME_BIBLE.md (planner, 2026-12-08). The bible says what the game is for and decides conflicts; this
spec says how each system works in play, so any lane can build, fix or test it without guessing.

How to read each entry:
- **Player view:** what the player does and sees, step by step.
- **Rules:** what the server enforces. Numbers are TEST VALUES copied from Config on 2026-12-08; Config is the truth.
- **Feel:** the sound, motion and text that must happen (bible section 13).
- **Saves:** what is stored and where.
- **Safety:** exploits and edge cases that must be handled.
- **State and to do:** LIVE / FLAG OFF / PLANNED, and the gap between today and the target.
When you change how a system works, update its entry here in the same commit.

Contents
A. The core loop: 1 Salvage, 2 Carry and cargo, 3 Selling, 4 Shops and the tool ladder, 5 Tiers
B. Vehicles: 6 Trucks and the Starter Garage, 7 Trailer, 8 Towing and the Dismantle Bay, 9 Driving and weight
C. The yard: 10 Plot, 11 Machines and chains, 12 Bundle crates, 13 Crusher and Shredder, 14 Decor, trophies, showroom
D. Guidance: 15 Objectives and goal line, 16 Guide arrow and next rung, 17 Notifications and celebrations, 18 Hints board
E. Finds and collection: 19 Rare materials, 20 Mutations, 21 Special wrecks, 22 Secrets, 23 Codex, 24 Titles
F. World life: 25 Day and night, 26 Weather and mud, 27 World events, 28 Scrap Rush
G. Side money: 29 Contracts, 30 Convoys, 31 Daily streak, 32 Friends bonus
H. Movement: 33 Sprint
I. The world: 34 Regions and gates, 35 Story, NPCs and plates, 36 Fun places
J. Update 1 to 3 systems: 37 Part rarity and condition, 38 Physical parts, 39 Wreck classes, 40 Routes panel,
   41 Restoration, 42 Building, 43 Recipes, 44 Garage keys, 45 Winch and recovery, 46 Plot access and visits
K. Money for the game: 47 Gold Bolts and rolls, 48 Auction house, 49 Game passes and season pass
L. Foundations: 50 Saving, 51 Ledger and anti-cheat, 52 Rate limits and validation, 53 Flags, 54 HUD and UI layout,
   55 Audio, 56 Settings and accessibility, 57 Telemetry, 58 Dev hooks and tests

---

# A. THE CORE LOOP

## 1. Salvage (strip wrecks, crates and appliances)
**Player view:** walk up to an object, its name floats above it. A "Dismantle" prompt shows. Hold E (tap on phone) for
the hold time; the prompt fills, sparks fly, a ding plays and a toast says "1 / 3". The object looks more stripped each
step. On the last step it is "Stripped! +6 Steel Sheet, +2 Copper Wire" and the loot is in your hands or truck. The
object fades and comes back after its respawn time.
**Rules:**
- Objects (Config/SalvageObjects): Metal Crate 2 steps (3 to 6 Mixed Scrap, respawn 120 s), Old Appliance 3 steps
  (2 to 4 Steel Sheet, 1 to 2 Copper Wire, 180 s), Electrical Cabinet 3 steps (2 to 5 Copper Wire, 1 to 3 Mixed Scrap,
  240 s), Car Wreck 4 steps (8 to 12 Steel, 2 to 4 Copper, 4 to 8 Scrap, 300 s). Special wrecks: section 21.
- Tools take steps off (never below 2) and multiply common loot (section 4). Rare drops roll only on the final step
  and are never multiplied: wrecks Chrome Trim 3%, Gold Wire 1%, Vintage Badge 0.2%; appliances and cabinets 1% and 0.3%.
- The player must be within 12 studs. The prompt is rate limited to one trigger per hold time x 0.8.
- The final step is all or nothing today: if the loot cannot be placed in hands or truck, the step is refused with an
  honest reason (Config/HaulRefusal). TARGET (bible decision 3): the step never fails; overflow becomes a personal
  loot pile beside the wreck (owner only, F to load, 10 minutes then to inventory).
- A depleted object gives nothing until it respawns. Event objects carry an EventId and credit participation.
**Feel:** spark particles per step, a ding per step rising in pitch, a heavier clunk on the last step, the toast, the
loot number. Mastery-free: the hold is the same for everyone at launch.
**Saves:** stats.salvageDismantled; loot goes to inventory or truck cargo (section 2).
**Safety:** server range check, stage tracked on the server per object, depleted flag stops re-rolls, rate limit.
**State and to do:** LIVE. To do: overflow pile (decision 3).

## 2. Carry and cargo (hands and truck)
**Player view:** the bottom bar reads "Carry 40/60 | Truck 120/600". Loot goes to your truck if it is parked within
range, otherwise to your hands. Carrying a lot is fine; going over is refused with a reason.
**Rules:**
- Hands: 60 weight, 100 with the Hand Cart (120 coins). Material weights: Mixed Scrap 2, Steel Sheet 5, Copper Wire 3,
  Steel Bundle 20, Copper Bundle 14, rare materials 1, Spectral Chrome 0.
- Truck: each vehicle's maxCargoWeight (Starter Pickup 600, Heavy Pickup 1,400, Off-Road 800, Tow Truck 300, Flatbed
  1,400, Mud Crawler 600, Forklift 2,000); the hitched Utility Trailer adds 1,200. Loot loads into the truck when it is
  within 20 studs.
- Cargo belongs to the profile, not one truck. Swapping to a smaller truck that cannot hold the saved load is refused
  (Config/TruckFit), except the biggest owned truck always takes it so nobody is stuck.
- A vehicle that despawns returns its cargo to the profile, never deletes it (Q35 fixed).
**Feel:** the truck bed fills visibly (Config/CargoLook stacks scrap, sheets and crates in the bed); a heavy load makes
the engine sound lower and the truck slower.
**Saves:** inventory and truck cargo in the profile.
**Safety:** all weights computed on the server; no client-sent amounts.
**State and to do:** LIVE.

## 3. Selling (the Local Scrap Dealer)
**Player view:** walk up to the Dealer, the sell panel lists what you carry and what is on your truck with prices.
"Sell all" (one tap) or sell one material. Coins burst, the money counter counts up, a register sound plays.
**Rules:** price = rawValue x quantity (Mixed Scrap 2, Steel Sheet 5, Copper Wire 9, Steel Bundle 26, Copper Bundle 47,
Chrome Trim 60, Gold Wire 140, Vintage Badge 400, Spectral Chrome 0). Friends bonus applies (section 32). Selling adds
to stats.totalEarned (tiers) and stats for Ledger kind "sell".
**Feel:** coin burst, counting money, register sound; first sale ever gets the celebration (CelebrateService).
**Safety:** SellAll remote validates the material id against Config/Materials, rate limited 5/s.
**State and to do:** LIVE. To do: sell from the truck without walking to the counter if parked within 20 studs of the
Dealer's unloading bay (a "Sell Pad" in front of the Dealer). This is the Update 1 Sell Pad.

## 4. Shops and the tool ladder
**Player view:** each shop is a building with a window display and a counter prompt. The shop panel lists items with
price, a one-line blurb ("One fewer dismantle step on wrecks"), and Buy. Locked items show "Tier 2" in grey.
**Shops (Config/Shops):**
- Miller's Hardware: Cutting Torch 150, Hand Cart 120, Metal Detector 200, Plasma Cutter 2,500 (T1), Hydraulic Shear
  40,000 (T2), Demolition Rig 300,000 (T3), Industrial Shredder 600,000 (T4), Wrecking Crane 2,000,000 (T5), winch
  cables (Rope 60, Steel Cable 600, Heavy Winch 2,500; winch flag).
- Ironworks Equipment: Sorting Conveyor 400, Metal Press 900, Shredder 600, Car Crusher 1,500 (T1), Dismantle Bay
  1,500 (T1), Restoration Bench 2,500 (T2).
- Westfield Motors: Heavy-Duty Pickup 4,000 (T1), Off-Road 4x4 3,200 (T1), Tow Truck 4,500 (T1), Mud Crawler 9,500
  (T2), Flatbed 50,000 (T2), Forklift 5,200 (T2).
- County Trailer Sales: Utility Trailer 350.
**Rules:**
- Tool ladder (Config/ToolLadder): the best tool owned counts. Torch -1 step; Plasma -1 step x1.25 loot; Shear -2 x1.5;
  Demolition Rig -2 x2; Industrial Shredder -3 x3; Wrecking Crane -3 x4.5. Min 2 steps. Rares never multiplied.
- Tools and vehicles are bought once. Machines can be bought again; each extra copy costs 25% more (Config/Pricing).
- Purchase validates shop, item, tier and money on the server; Ledger kind "shop".
**Feel:** "Purchased!" toast plus a short cha-ching; the bought tool is used automatically on the next strip and the
first strip after buying shows "Faster with your Plasma Cutter!" once.
**State and to do:** LIVE. To do: the shop window should physically show the next item you can afford (map lane
ShopDetail plus a display slot the build lane fills).
**Balance note for the planner:** the ladder jumps from 2,500 to 40,000 to 300,000; check with the first timed run that
a tier-2 player is never more than about 45 minutes from the next rung (bible section 6 hoarding and pacing rules).

## 5. Tiers and progression
**Player view:** the goal line shows "Earn $1,500 in total sales to reach Tier 1"; reaching it gives a full-screen
banner and a message naming what opened ("Westfield Motors now sells the Heavy-Duty Pickup").
**Rules:** tiers by lifetime SALES and deliveries (stats.totalEarned): 1,500 / 60,000 / 300,000 / 800,000 /
2,500,000. Bonuses (codex, objectives, daily, barn, events, sinister) never count. Tiers never go down. Shop items with
unlockTier show locked until reached. Regions' loot and gates read the same tier.
**Saves:** unlocks tier_N and stats.totalEarned.
**State and to do:** LIVE. To do: the tier banner should show the 2 or 3 most exciting things it opened with icons.

---

# B. VEHICLES

## 6. Trucks and the Starter Garage
**Player view:** the Starter Garage gives a free Starter Pickup with your name on the plate. A garage panel lists the
trucks you own; pick one and it spawns at the garage (or your yard). Owned trucks keep their paint.
**Rules:**
- One active vehicle per player (plus a hitched trailer). Spawning another despawns the old one (cargo stays with the
  profile, section 2).
- Only the owner can sit in the driver seat or hook a vehicle; others are pushed out of the seat. Later, trusted players
  may drive (section 46).
- The server owns an empty vehicle's physics; the seated owner gets network ownership and loses it on exit.
- Speed guard: position jumps faster than 2.2 x top speed rubber-band the vehicle; 5 violations in 60 s reset it.
  Legit server moves use VehicleService.teleport so the guard is never fooled.
- Garage recall: today the Starter Garage hands out a fresh truck "again if stuck". Target: a "Bring my truck" button
  usable from anywhere that respawns your active truck beside you (on a road, not inside a building) with its cargo,
  30 s cooldown. A truck stuck in a pit is rescued by the map's rescue volumes (Q25).
**Feel:** each truck has its own horn, engine pitch and colour; the plate shows the player's name; paint applies live.
**Saves:** unlocks owned_<vehicle>, paint choice, cargo.
**State and to do:** LIVE. To do: garage recall button if not present; real meshes (C-2) when ids exist.

## 7. Utility Trailer
**Player view:** buy at County Trailer Sales, then "Hitch" behind your truck. The trailer bed fills like the truck.
**Rules:** +1,200 cargo weight while hitched; unhitched trailers keep their load and can be re-hitched; the trailer
follows its truck in rescues (Q31). Slower turns, wider swing.
**State:** LIVE.

## 8. Towing and the Dismantle Bay
**Player view:** with the Tow Truck, back up to a whole wreck and press the Hook prompt; the wreck lifts on the boom and
follows. Drive it to your yard's Dismantle Bay and drop it on the pad; strip it there for 25% more loot, with the loot
going straight to your yard storage.
**Rules:**
- Only the Tow Truck hooks today; tow ratings (Config/TowRules, flag towRating) will let other trucks hook light
  classes later: above its rating a vehicle is refused, at its rating it drives at 65% speed.
- A towed wreck slows the truck (up to 45% at full tow load).
- Event wrecks cannot be towed. A towed wreck that despawns frees the hook and tells the player (Q21).
- Bay strips: +25% common loot, counted in stats bayStrips (Hauler title).
**Feel:** chain clank on hook, the wreck sways a little behind, a big satisfying thump when dropped on the bay.
**State:** LIVE.

## 9. Driving, weight and terrain
**Rules:** arcade handling; top speed 55 studs/s on the Starter Pickup; a full load is up to 35% slower; mud patches
(Config/Terrain) slow vehicles unless off-road rated (offRoad 0 keeps 30% of top speed in mud, offRoad 1 keeps all);
storms grow mud patches by 1.5 x. No fuel. A rollover never deletes cargo.
**Target additions:** a "flip upright" prompt when the truck is on its side for 3 s (free, 10 s cooldown); a small,
capped repair cost after a very hard crash (R1, later, never more than 2% of the truck's price).
**State:** LIVE, flip prompt to check.

---

# C. THE YARD

## 10. Plot
**Player view:** the Yard Office in town teleports you to your yard: a 12 x 12 grass grid with your name on a sign. A
Yard button opens the placement panel listing machines you own but have not placed.
**Rules:** 8 yard slots per server (one per player, claimed on join, freed on leave); 4 studs per cell; expansions add 2
cells per side for 500 then 1,200 coins (max 16 x 16). Placement is a grid snap with rotation; the server checks
bounds, overlap and ownership. Picking a machine up returns it to the unplaced list.
**Saves:** plot.placed (machine id, cell, rotation, uid), yard_expand_N.
**Safety:** PlaceMachine remote validated (machine id, cells 0 to 64, rotation 0 to 3), rate limited.
**Target:** server cap 8 players matches 8 slots; if the server size is raised, the slot count must be raised first.
**State:** LIVE. Touch and controller placement still need Gate 3 checks (Q28).

## 11. Machines and chains
**Player view:** walk to a placed machine, hold the prompt: it takes as many full batches as your inventory allows (max
20) and shows "Working 12s" above it. When done, output goes to your inventory (or drops as crates, section 12).
**Rules (Config/Machines):** Sorting Conveyor 10 Mixed Scrap -> 5 Steel Sheet, 8 s (+25%); Metal Press 4 Steel Sheet ->
1 Steel Bundle or 4 Copper Wire -> 1 Copper Bundle, 6 s (+30%). Jobs are saved in pendingJobs and finish even if the
player leaves; they deliver on the next join. Chains: a machine sharing an edge with one whose recipe takes its output
starts automatically, 20% faster; an arrow shows the link.
**Feel:** machine sounds while working, a puff and a ding when done, the "Working" label counts down.
**Target:** "While you were away" panel on join listing finished jobs (bible session 2 promise).
**State:** LIVE. Away panel: check, build if missing.

## 12. Bundle crates
**Player view:** bundles from a placed press drop as metal crates in your yard. E picks one up in front of you (slower
walk, no jumping), E again drops it, F loads it into your truck.
**Rules:** cap 6 loose crates per player, extra output queues; unclaimed crates return to the inventory after 10 min, on
leave, or if they fall out of the world. Owner only. Loose crates are heavy and grippy, speed capped at 8 studs/s.
**State:** LIVE.

## 13. Car Crusher and Shredder
**Car Crusher (1,500, T1):** a stripped shell (whole wreck after all parts are gone) is towed onto the pad and crushed
into a cube, a physical item worth about 80% of the parts' value (never more than stripping). Strip first, then crush.
**Shredder (600):** turns parts into refined materials by yields (Config/PartRoutes); batch sizes 1, 3, 6 minutes with
+15% on a big batch; rarity and condition are lost, so it warns before shredding a Rare or better part.
**State:** built for the V2 parts loop (physicalParts flag). Launch: placeable but only useful once Update 1 is on; hide
both from the shop until then (part of the reveal schedule).

## 14. Decor, trophy mounts, showroom wall
- **Decor (Config/Decor):** 8 decoration spots around the yard edge, cosmetic items bought once, moved freely.
- **Trophy mounts (Config/Trophies):** a rare Codex find becomes a permanent ornament on your truck everyone can see.
- **Showroom wall:** 4 shelves on the yard's west edge; "Display rare" moves your most valuable rare item onto a shelf,
  "Take back" returns it. Shelved items cannot be sold.
- **Barn classic display:** a restored barn car can be shown in the yard.
**Rule:** all cosmetic, all visible to visitors, all saved forever.
**State:** LIVE (showroom wall needs a rejoin check).

---

# D. GUIDANCE

## 15. Objectives and the goal line
**Player view:** one line at the top of the screen with the current goal and its reward. Done: "Objective complete!
(+$25)" and the next one slides in.
**Step-by-step script with Pip's lines and the trigger for each step:** DETAILS_BOOK section 1.
**Rules (Config/Objectives), target order (bible decision 12):** strip a crate (+25), sell at the Dealer (+75), get the
free pickup, drive to a Car Wreck and strip it (+150), buy a tool at Miller's (+50), buy the Sorting Conveyor, place it
at your yard (+50), run 10 Mixed Scrap through it (+50), buy the Utility Trailer (+75), buy the Metal Press (+100), reach
Tier 1 (+100), first contract (+100), buy a bigger truck (+200). After the chain the goal line follows the upgrade
ladder (Config/NextUpgrade).
**Saves:** tutorial.done per objective.
**State:** LIVE. To do: reorder as above (today the pickup comes 6th).

## 16. Guide arrow and the next rung
**Player view:** a floating arrow/marker points at the place for the current goal (the crate, the Dealer, the shop). Once
the chain is done the HUD shows "Next: Plasma Cutter, $2,500 (64%)" with a thin progress bar.
**Rules:** Config/Guide picks the place; if you carry more than half your limit while saving, the arrow points to the
Dealer first. The arrow hides inside menus and while driving faster than 30 studs/s (too distracting).
**State:** arrow LIVE; a "Next: ..." line exists in the client. Launch juice item (b) is to make it match the
target above: item, price, percent, and a progress bar, always visible after the starter chain.

## 17. Notifications and celebrations
- Toasts: one at a time at the top, 3 s each, queued, max 3 in the queue (older ones dropped). Colours: green money,
  blue info, yellow goal, red refusal, rarity colours for finds.
- Celebrations (CelebrateService): first sale, tier up, first rare of each rarity, legendary (server-wide chime with
  name and find, nothing private), Codex group complete. Each has confetti, a sound and a 2 s banner; never more than
  one on screen; never during the first 10 s after spawn.
**State:** LIVE; check the queue rule on a phone.

## 18. Bulletin board (rumours)
Beside the Contract Board: two cryptic rumours per week (Config/Hints), never coordinates. Reading a new one pays 10
once ("Rumor heard"). The weekly change is a reason to visit town.
**State:** LIVE.

---

# E. FINDS AND COLLECTION

## 19. Rare materials
Chrome Trim (60, blue), Gold Wire (140, purple), Vintage Badge (400, gold), Spectral Chrome (0, Codex trophy, glows
cyan, only from the Ghost Wreck). They roll on the final strip step (section 1), double at night and on special wrecks.
They sell, display on the showroom wall, or (Update 1) feed recipes and restores. **Feel:** a rarity sting and the
rarity-coloured toast; first of each is a Codex entry.

## 20. Mutations (rare variants of normal wrecks)
**Player view:** a wreck sometimes spawns looking different with a tag: "Chrome-Plated Old Appliance x2.5".
**Rules (Config/Mutations):** rolled at spawn and respawn. Sun-Bleached x1.5 (12%), Chrome-Plated x2.5 (3%, neon trim),
Flood-Soaked x2 (4%, only in rain or storm, drips), Frosted x2 (2%, storm only, ice trim). Multiplies common loot only,
max x5. Expected lift 10.5% clear, 14.5% rain, 16.5% storm (cap 20%). Scrap Rush doubles mutation odds. Night, storm,
ghost and radio wrecks never mutate. Each first strip is a Codex entry.
**Region-only mutations (planned with their regions):** Slag-Cast (Old Smokey), Sun-Baked (Dustbowl), Overgrown and
Mud-Caked (Bogwater), Frozen (Whiteout), Burnt (Pine Ridge). Barn-Fresh is dropped (planner 2026-12-01).
**State:** LIVE.

## 21. Special wrecks
| Wreck | When | Rules |
|---|---|---|
| Night Wreck | in-game night (20:00 to 05:00), one per night per server | cyan glow, rare odds x2, gone at dawn |
| Storm Wreck | rain or storm, one per wet spell | rare odds x2, gone when it clears |
| Ghost Wreck | follow the Ghost Car on a stormy night | always 1 Spectral Chrome, one per server per stormy night |
| Abandoned Car (Radio) | all week at coordinates the radio reads at 02:30 to 03:30 | always 1 Chrome Trim, weekly seed |
| Sinister grade | 1 in 100 on a Night or Storm Wreck | red glow; 1,500 first time, then 300, 3 paid a day |
| Pileup and Spill | world events (section 27) | shared, event participation bonus |
Cap: 2 live conditional wrecks per server. Rolls use a per-server salt so hopping cannot farm a known roll. None of
them can be towed (they are moments, not loads), except later by explicit design.
**State:** LIVE.

## 22. Secrets
- **Barn find:** a hidden barn at one of three spots; finding it pays 250 once; restore the classic in three stages with
  materials, then sell (2,500, once per 24 h, stored by os.time) or display.
- **Buried Cadillac:** a pink tailfin in a mud flat that moves weekly; hidden in rain; dig 5 steps; Metal Detector shows
  faint / strong / very strong; first find unlocks Cadillac Pink paint and a Codex entry.
- **Ghost Car** and **Radio static**: see section 21.
- **Rule for all secrets:** a visible but ambiguous clue in the world (the burnt barn sign, the radio, the rumour
  board), the reward is cosmetic, Codex-only or one-time, so a leaked guide never breaks the economy.
- **Planned (Seasons):** the Scrap Exchange vault (Inspector Oddly's riddles), the Lake Rust island, the Deep Cut.
**State:** LIVE except planned ones.

## 23. Codex
**Player view:** the Codex button opens a book of groups (Materials, Salvage finds, Rare finds, Mutations, Conditional
finds, Secrets...). Found entries show name and where/when found; unknown ones show "???" plus the condition once it is
known ("Night", "Rain or storm").
**Rules:** first discovery pays the group's entry bonus (25 to 150); completing a group pays its milestone once; total
entry counts pay at 5, 10, 15 and unlock Collector Gold paint at 10. Bonuses never count toward tiers.
**Saves:** discoveries codex_<id>, milestone keys.
**State:** LIVE, conditions text shown in the panel.

## 24. Titles
**Player view:** a Titles list shows every title, locked ones with how to earn them; "Wear" puts it over your head.
**Titles (Config/Titles):** Scrapper, Wrecker, Demolisher, Contractor, Tycoon, Collector, Curator, Grave Digger,
Restorer, Magnate, Regular, Hauler, Storm Chaser, Night Owl, Believer, Wired, Pathfinder, Archivist, Rare Hunter,
Insider, plus story titles (Last Hauler). One worn at a time; earned forever.
**State:** LIVE.

---

# F. WORLD LIFE

## 25. Day and night
24 real minutes per in-game day. Night (20:00 to 05:00) is darker but always readable (lamps, headlights). Night brings
the Night Wreck and Moth (planned NPC). Nothing in the core loop is harder at night beyond seeing.

## 26. Weather and mud
States Clear (70%), Rain (25%), Storm (5%); each lasts up to 10 minutes. Rain and storm grow mud (x1.25, x1.5), dim the
light, add rain particles, enable Flood-Soaked and Frosted mutations, the Storm Wreck, and hide the Buried Cadillac.
HUD tag "RAIN" / "STORM". Weather never blocks the core loop and town roads never get mud.

## 27. World events
**Player view:** a banner and an in-world clue ("A truck jackknifed near the Ironworks gate. Crates everywhere.") plus a
tall coloured beacon on the horizon.
**Events (Config/Events):** Cargo Spill (10 min, crates at the Ironworks gate), Highway Pileup (15 min, wrecks west of
town), Abandoned Convoy (20 min, Pine Ridge road), Traveling Merchant (15 min, rotating stock). One event at a time.
**Rules:** everyone who strips at least one event object gets the participation bonus at the end (grows with the number
of players, max 400). Event loot is first come; event objects never respawn and are cleaned up at the end.
**State:** LIVE (Traveling Merchant: check what it sells and keep it cosmetic or convenience only).

## 28. Scrap Rush
Weekly, Saturday 20:00 UTC (2 PM US Central), 25 minutes: rare odds x3, mutation odds x2, a HUD "RUSH 12:04" timer, and
Rush Orange paint once for anyone who strips during it. The weekly update ships right before it.
**State:** LIVE.

---

# G. SIDE MONEY

## 29. Contracts
**Player view:** the Contract Board in town shows 3 orders ("Deliver 40 Steel Sheet, $260, 18:20 left"). Deliver from
your inventory with one tap at the board.
**Rules:** 40 to 200 weight per order, reward 1.3 x (light) to 1.6 x (heavy) raw value, 20 minutes each, refill when one
is done or expires. Tier 0 pool: scrap, sheet, wire; tier 1 adds bundles. Counts toward tiers. One delivery per 2 s.
**Target:** keep the same 3 orders across a rejoin on the same server (stop reroll-by-rejoin), max 1 free reroll a day.
**State:** LIVE (rejoin reroll open, low priority while rewards are small).

## 30. Convoys
**Player view:** a blue Convoy board shows one public order too heavy for one truck ("CONVOY: 120 / 154 Steel Sheet,
$1,386 split by weight, 12:40 left"). Contribute takes what the order still needs from your inventory.
**Rules:** 500 to 900 kg, reward 1.8 x raw value, 30 min. Complete: split by delivered weight (remainder to the top
contributor). Expired: half of the delivered share. A contributor who left gets their share on the next join
(stats.convoyPending, one order max, 24 h).
**State:** LIVE, offline credit built (convoyPending in ConvoyService).

## 31. Daily streak
On the first join of a UTC day: 50, 75, 100, 125, 150, 175, 200 coins on days 1 to 7, Daily Teal paint on day 3, a gold
plate on day 7. TARGET (bible decision 11): a missed day pauses the streak instead of restarting it. Claim is
automatic on join with a small banner; it is written before paying so it never pays twice.
**State:** LIVE; pause rule to change.

## 32. Friends bonus
+5% on sales per Roblox friend in the same server, max +15%, shown as a small "+10% friends" tag on the sell panel.
**State:** LIVE.

---

# H. MOVEMENT

## 33. Sprint
Hold Shift (phone: a sprint button; controller: left stick click) to run at 1.4 x walk speed. Stamina 100, drains 20/s
(5 s of running), regenerates 12/s, after running dry you must reach 25 before sprinting again. Carrying a crate
disables sprint. Server caps speed. Shift-lock conflict noted in Q40: sprint must not break Roblox shift lock.
**State:** LIVE.

---

# I. THE WORLD

## 34. Regions and gates
Region list, roles and launch scope: bible section 7. Each region has: a name banner on first entry (launch juice
item c), its own palette and ambient sound (Config/RegionAtmosphere), its loot table (Config/RegionLoot), landmarks
(Config/Landmarks), and an entry gate with three keys: PAY (a toll or fee in coins), SKILL (a jump, a ford, a hard
road), STORY (an NPC favour that opens it for good). Region loot opens by tier even if the road is open earlier.
Closed regions (Flags.frontier off) show a "Road closed" barrier and their plates are hidden.

## 35. Story, NPCs and plates
- NPCs (Config/Story, map lane builds them): a "!" when they have something new, a Talk prompt, 1 to 3 short lines per
  visit, quests of kinds haul / tow / find / survive / talk. Everything optional.
- Ledger pages: five, each from an NPC favour; together they lead to Whiteout Valley and the ending (Season 2).
- Plates: 40 Guild plates hidden around the map, each with a one-line story; collected in a plate book. HELD until the
  regions they sit in are released (Q30); the launch set is only the plates inside launch regions.
- The ending: a cosmetic choice (Restore the Guild or Let it go), switchable once per season, unlocks Guild Jobs.

## 36. Fun places
- **Salvage Speedway:** a lap circuit with an arch timer; target: lap timer and personal best per vehicle (launch juice
  e), a weekly best-lap board later. No money.
- **Stunt Park:** ramps, half pipe, the Big One; landing ramps carry StuntZone, JumpLane, GapStuds attributes; target:
  best-jump number and toast (launch juice d). No money.
- **Town Square, drive-in, fishing rig, pause places:** hangouts and screenshot spots. No money, ever. Their job is to
  make the world worth being in.

---

# J. UPDATE 1 TO 3 SYSTEMS (built behind flags; how they must work when switched on)

Turn-on rule for all of these: the flag goes on in the TEST place first; the HANDOFF entry must show the acceptance
from BUILD_QUEUE_V2.md passing; Gate 1 save checks still pass with the flag on; then it ships in its update.

## 37. Part rarity and condition (flag partRarity, Update 1)
Every strip rolls rarity (Common, Uncommon, Rare, Epic, Legendary: value x1, 1.8, 3.5, 8, 25) and condition (Rusty,
Worn, Good, Mint: x0.6, 0.85, 1, 1.4; 30/35/25/10%; rain moves 10 points from Good to Rusty) per part on the server.
Odds by source tier A to E (Config/PartCatalog.ODDS; roadside A is 80/17/2.7/0.28/0.02). Pity: 25 strips without Rare or
better raise the Rare chance by half until one drops (saved per player). Mutations shift odds up one step. With
physicalParts off, rarity scales the material pay so the economy stays the same shape.

## 38. Physical parts (flag physicalParts, Update 1 headline: "Cars are the Trees")
**Player view:** each strip step drops a real part (door, hood, engine, wheel set, glass, seats, scrap) with a name
plate ("Mint Sedan Engine, Rare, $108"), its rarity glow and weight. Hold E to pick one up (one at a time, slower walk,
no jump), E to drop, F near your truck to load it into the bed where it stacks visibly. Drive to the Dealer's Sell Pad:
the pad tallies the bed part by part with a coin pop per part.
**Rules:** bed cells = 6 x cargoSlots with part sizes (small 1, door or glass 1, hood or seats 2, engine 2, wheel set 3)
plus the weight limit; max about 12 loose parts per player in the world, despawn to the Parts Stash after 5 minutes
untouched; the server owns every part's id and value; a carried part must stay within range of its carrier; the
Parts Stash (saved) holds parts that were not sold so a leave or crash never loses one; Lost and Found returns anything
that fell out of the world.
**Acceptance (bible decision 7):** a stranger strips, hauls and sells a Sedan in under 4 minutes; no dupes in 30
trials; same pay as the numeric loop within 20%; 60 fps on a mid phone with 20 parts; flag off restores the old loop.

## 39. Wreck classes (flag wreckClasses, Update 1)
Road wrecks come as Compact (25% of spawns), Sedan (38), SUV (12), Van (9), Pickup (10), Bus (3), Industrial (3), each
with its own size, step count, part list and tow weight (Config/WreckClasses, PARTS_AND_RARITY section 4). Bus and
Industrial need a Hydraulic Shear or better, or must be towed. Classic comes only from barns and garages.

## 40. Routes panel
When you look at or hold a part: "Sell 40 / Refine 62 / Needed for: Restore Sedan, Bigger Bed". Read-only; the server
computes every number. This is the choice that makes parts interesting.

## 41. Restoration Bench (flag restore, Update 2)
**Upgrade:** restoration is done by hand (ghost outlines, carry each part, the car changes as you work, the First Start
moment). See GAME_BIBLE section 24.2; it wins where it differs from the text below.
**Player view:** place the bench (2,500, T2). Put a frame (van, pickup or classic) on it; the bench lists what the car
still needs (engine, wheels, glass, panels, interior). Add parts from your stash; each fitted part takes 10 s with a
little animation. Done: a drivable restored car with 1 to 5 stars (average of rarity and condition of its parts).
**Rules:** parts need at least Worn condition. Value = parts value x 2.2 x star multiplier (0.8, 1, 1.3, 1.8, 2.5).
Sell it at Westfield Motors, keep it in the garage (drivable, cosmetic sidegrade), or show it in the yard. Cancel
returns every part. Restored cars are tradeable on the auction (when on).
**Why it matters:** it is the long goal that turns rare parts into something you love; the "restore hall" of five-star
cars is an endgame brag.

## 42. Building pieces (flag building, Update 2)
Walls, floors, ramps, windows, doors, garage doors on your own yard grid, up to 3 levels (24 studs), cap 400 pieces,
about 7 bytes per piece in the save. Windows, doors and garage doors hold a car part (their look follows its condition)
which returns to the stash when taken down. Nothing over a flat machine pad. Costs in coins and refined material.

## 43. Recipes (flag recipes, Update 3)
At the Starter Garage, turn parts into truck upgrades: e.g. Bigger Bed (+25% cargo), later winch cable, Torch Mk2.
Each recipe lists the parts and a minimum condition; it uses the least rare parts that qualify; one per truck.

## 44. Garage keys and locked garages (flag barnKeys, Update 3)
4% per road wreck strip to find a garage key (sure by the 25th), max 3 held, tier 3+. A key opens the locked garage in
the hidden barn: one whole Classic (40%) or Pickup with a Rare or better floor and a pickup frame for restoring. One
garage per player per 12 hours.

## 45. Winch and recovery (flag winch, Update 3)
**Player view:** stuck in mud? Get out, clip the winch to a post or tree (WinchAnchor), work the drum. A tension meter
rises; pull along the line, not across it. Recovery Dispatch in town posts jobs (sunk cars, stranded trucks, blocked
roads) that pay by difficulty.
**Rules (Config/Winch):** cables Rope 60, Steel Cable 600, Heavy Winch 2,500 coins; max length 60 studs; reel 6
studs/s; tension snaps at 100, rises 22/s at the rating, 50/s overloaded, falls 35/s resting; side pulls (over 60
degrees) count 1.5 x. Your own truck is always within the rating. A snapped cable is lost and rebought. Blocked-road
jobs open a shortcut for good (Pathfinder title). Co-op: a second truck can be the anchor; pay always comes from the
job, never from the other player.

## 46. Plot access and visits (flag plotAccess, Update 2)
Visitors (everyone) can walk your yard and look but touch nothing. Trusted (max 50) can drive your trucks (Q41: not
machines or parts yet). Blocked (max 50) are moved out of your yard and cannot hook or sit in your vehicles. Lists are
saved; a player is never on both. Visit: "Visit a friend's yard" from the Yard Office teleports you to their plot.

---

# K. MONEY FOR THE GAME (all off until after soft launch; bible section 11 sets the limits)

## 47. Gold Bolts and rolls (flag rolls)
Bolts: saved as data.bolts, earned slowly (daily day 7, pass, rare finds) or bought; never traded, never turned into
coins. Crates: Parts crate 5 Bolts (one part, Rare or better guaranteed by the 20th roll), Paint crate 3 Bolts
(Sandstorm 37.5, Matte Olive 37.5, Candy Apple 20, Chrome 5; Chrome by the 30th). The roll screen shows every outcome
and percentage, pity included, before the button; restricted players (PolicyService) never see a roll button. Paint
crate waits for the auction (duplicates need a use).

## 48. Auction house (flag auction)
List car parts, restored cars, roll items and cosmetics for coins; 10% fee burned; max 8 listings; price floor and
ceiling per item (parts 0.5 x to 50 x dealer price); every item has a server id and a sale history. Dupe-safe order:
take from seller and save, then list; one buyer wins via UpdateAsync; buyer pays and saves before receiving; seller
collects later. Needs a two-account test on a published place before it turns on.

## 49. Game passes and the season pass
- Foreman pass: machines and restoring 25% faster, bed 25% bigger, one extra machine job.
- Season pass (8 weeks, 40 levels, XP from normal play with a weekly cap): free and premium tracks; premium ends with
  the Season Vehicle (a sidegrade that later returns as a restore project for free players); includes the Pass Starter
  (a retro pickup with Starter Pickup stats).
- Every grant on the server with a receipt check, idempotent, Ledger logged; Flags.pass / dailies kill switches.
- Parker creates products and prices in Creator Hub. No lane does.

---

# L. FOUNDATIONS

## 50. Saving
DataService: UpdateAsync with a session lock (stale after 600 s, wait-and-retry on join), backoff 1, 2, 4, 8 s,
autosave every 60 s for dirty profiles, save on leave, BindToClose waits up to 25 s. Studio uses PlayerData_v1_TEST.
A failed load kicks with "Could not load your save safely" and writes nothing. Schema version 4 plus migrate(); new
data goes into optional fields (discoveries, unlocks, stats) first. PERSISTENCE_SCHEMA.md lists every key.

## 51. Ledger and anti-cheat
Ledger.source / Ledger.sink are the only code that changes money (kinds: sell, contract, event, codex, objective, barn,
sinister, rush, daily, shop, upgrade, plot, fee). Flags: cash per hour over 3 x the tier ceiling, one payment over 10 x
the median of its kind, money that changed outside the Ledger (shadow check every 10 s). Flags never punish; they go to
a ring buffer and AnalyticsService for review. Bans are manual (BanAsync), never automatic.

## 52. Rate limits and validation
Util/RateLimit (token bucket per player per key, flood flag after 3 flood seconds in 60 s) and Util/Validate (finite
numbers in range, whitelisted ids, Instances inside the expected parent). Every remote and every state-changing prompt
is wrapped; tools/audit_remotes.ps1 proves it; docs/REMOTES.md lists every remote and its limit.

## 53. Flags
src/server/Flags.luau: one switch per feature; a feature that is off does nothing at all. Studio: DevFlag hook. Target:
a remote override (MemoryStore or DataStore read on server start) so a broken feature can be turned off without
publishing (item LC).

## 54. HUD and UI layout (phone first)
**Updated 2026-12-08:** the owner-requested UI overhaul (docs/UI_OVERHAUL.md, HudDock) changed this: money, carry and
the next-goal line are one bottom bar; the six menu buttons share one look (dark body, gold edge) and open as a grid
on phones; the Roblox player list is hidden; top right holds the minimap (LAUNCH_SPECS L5) with the status chip stack
under it. Where the table below disagrees, UI_OVERHAUL.md and HudDock win.
| Place on screen | What sits there |
|---|---|
| Top centre | goal line (one line), toasts above it |
| Top right | money, Bolts (when on) |
| Bottom centre | carry and truck bar, weather and RUSH tags |
| Bottom left, above the thumbstick | nothing (Q32) |
| Left edge, vertical | Yard, Codex, Paint, Titles, Shop (when on) buttons, 44 px minimum |
| Right side | Roblox jump button area: nothing of ours |
Panels open in the centre, one at a time, close with X or tapping outside. Controller: every panel reachable with the
D-pad, B closes. Text minimum 14 px on phone.

## 55. Audio
Config/Audio ids only (owner-approved). Categories: tools, vehicles, machines, money, finds, UI, ambient per region,
music (light, on by default, quieter than effects). Sliders for music, effects, ambient.

## 56. Settings and accessibility
Volume sliders, reduced motion (no shake, no flashing), colour-blind safe rarity (icon + name, not only colour), toggle
sprint vs hold sprint, camera sensitivity. Saved in the profile.

## 57. Telemetry
Funnel steps (spawn, first dismantle, first sell, first purchase, first contract), Ledger economy events, [Pace] coins
per minute per loop, part_spawned and rare_found (Update 1), save_failed, flood and ledger flags. Read weekly; act on
the earliest leaking step first (bible section 17).

## 58. Dev hooks and tests
Every system has a Studio-only BindableEvent hook in ServerStorage (DevGrant, DevDismantle, DevWeather, DevRush,
DevGhost, DevConvoy, DevData, DevLedger, DevFlag, DevPace...), guarded by RunService:IsStudio(). Pure rules have unit
tests (tests/, tools/run_tests.py, CI). The QA list (QA_CHECKLIST.md) has a line for every player-facing behaviour.

---

# M. SECOND-PASS SYSTEMS (2026-12-08)
How these work is written in GAME_BIBLE.md section 22 (strip combo, Sell Pad show, truck feel, truck radio, crusher
cinematic, personal bests, garage customization and performance upgrades, Yard Crew, badges, leaderboards, Car Show,
stats panel, photo mode, emotes, NPC traffic, Rusty Rascals, Pip, yard dog, minimap and map, garage beacons, daily
jobs, holiday events, codes, group perk, crews, help flare, settings, tutorial replay, loading screen, server size, AFK,
bug report, first-time tips). When a lane builds one, it moves the full entry here (player view, rules, feel, saves,
safety, state) in the same commit.
