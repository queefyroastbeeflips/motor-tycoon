> READ FIRST (2026-12-08): docs/GAME_BIBLE.md is the top plan for every lane (vision, pillars, rules, decisions) and docs/SYSTEMS_SPEC.md says how every system works. Where this file disagrees with the bible, the bible wins.

# Planner notes (owned by the planning chat)

> Replaced in part by DESIGN/ROLLS_AUCTION_PREMIUM.md (owner, 2026-12-04): light pay-to-win, paid rolls and trading are now wanted.

Read this file FIRST in every build run, then docs/IDEAS.md, then the latest section of docs/HANDOFF.md.
This file is the authority on build ORDER and design specs. Labels in IDEAS.md are the builder's
brainstorm; where they disagree with this file, this file wins.

## How the chats work together
- Planning chat (the owner's main chat): decides what to build next, writes specs and acceptance tests here,
  reads HANDOFF.md to see what was verified, answers questions in docs/QUESTIONS.md.
- Build chat and overnight runs: build from the queue below in order, verify in Studio, record results in
  docs/HANDOFF.md (dated section: built / VERIFIED / NOT verified / next).
- Questions from the builder go in docs/QUESTIONS.md (one entry each, with a proposed default). If the
  planner has not answered, build the proposed default and say so in HANDOFF.
- Nobody deletes the other side's text. Planner writes only docs; the planner does not edit src while a
  build session is live.
- Commit often with small messages; never commit a half-built feature that breaks `rojo build` or selene.

## Design pillars (the Lumber Tycoon feel)
1. A big open map you explore, with real secrets. Rare finds that make players tell friends.
2. Hands-on hauling. Weight, trailers, mud and trucks matter. Every trip is a small decision.
3. Your own yard that you arrange. Layout is a skill; good layouts pay more.
4. Vehicles as long-term goals, each with a clear job (starter -> heavy -> off-road -> flatbed).
5. A reason for "one more run": contracts, events, rare finds, a restoration project.
6. Everything server-authoritative and exploit-resistant. If it pays money, the server decides.

## Answers to the open questions
- Strongest hook for the first 10 minutes: the first big haul (goal 7) plus a visible rare find. The
  tutorial already ends on a wreck haul; the contract board then gives the next target immediately.
- Shared rewards for events: yes. Participation bonus, see item 3 below.
- Monetization stays undecided; nothing in the queue depends on it.

## READINESS MODE (2026-12-02 14:00): owner wants it ready to release ASAP. Read docs/READY_TO_RELEASE.md first.
Order now: (1) Gate 1 data tests on the TEST place plus lock retry plus kill switch LC, (2) Gate 2 onboarding and pacing (F finish, E4),
(3) Gate 3 M1 mobile and controller pass, (4) fix every bug QA finds, (5) Gate 4 two player tests with a friend. New content items below
(W2 leftovers, T1, H1, V1, S2, LG, OF, FR) are PAUSED unless a gate needs them. Map lane: finish MapAudit, MapDrive and performance
numbers, then keep building behind the gates.

## NEXT UP (planner, 2026-12-08): follow the priority stack in GAME_BIBLE.md section 16
**What goes in each release: GAME_BIBLE.md section 27 (the one roadmap). The launch list is frozen.**
**How to build each launch item: docs/LAUNCH_SPECS.md (L1-L9, with the build order and done tests).**
**Update 1 (priority 6): docs/UPDATE1_SPECS.md (U0 says what is already built; U1 is the turn-on order and tests).**
**Later: UPDATE2_SPECS.md, UPDATE25_AND_3_SPECS.md, SEASON1_SPECS.md (its section Q, story quests, ships in Update 2).**
**Small clean-up, any lane, any time:** Config/Vehicles has stale `price` fields (Heavy-Duty Pickup 1,800, Flatbed
7,000); Config/Shops charges 4,000 and 50,000 and is the truth. Remove or match them and check no UI reads them.
**UPDATE 2026-12-08 evening: the spawner, richness, Aluminium and contract scaling are BUILT (RegionSpawnService, Config/RegionEconomy) and the map lane placed the spots; what is left is one Studio check (HANDOFF ~17:30) and TIMED_RUN Runs A-C.**
**LAUNCH BLOCKER found 2026-12-08: the world has almost no salvage (14 small objects + 4 wrecks, all at the Westfield
field; no region spawner). Read docs/ECONOMY_CHECK.md. The region spawner (E2), richness and Aluminium (E3) are
priority 2 (Gate 2 pacing). Map lane: place salvage spots in the launch regions (counts in E2).**
**Anyone with Studio, 45 minutes: docs/TIMED_RUN.md Run A (measures step and walk time; works today).**
1. Progress or money loss bugs. 2. Gate items a lane can do alone. 3. First-15-minutes polish, in this order:
   objective reorder (pickup at step 3), daily streak pauses instead of restarting, Q53 overflow loot pile, flip
   upright, garage recall, "while you were away" panel, hide Crusher / Shredder / Restoration Bench until their flags.
4. Phone and controller fixes (Q27 to Q29, Q32). 5. Launch juice pack (bible decision 6) and the launch items in
   GAME_BIBLE 27.2, the "must ship" ones first, then the "ship if ready" ones (strip combo, FULL LOAD stamp, truck horn/lights/squat, personal bests and stats panel, badge
   award calls, minimap, codes, group perk, truck performance upgrades, settings panel, first-time tips).
6. Update 1 behind flags.
7. Then wave 3 below (W2 done, VR done; R1, D1 done if daily counts, T1, H1, V1, S2, LG, OF, FR).
Every item still needs a HANDOFF entry marked VERIFIED or NOT verified.

## NEXT UP (planner, 2026-12-01 18:00). Research in docs/RESEARCH.md; launch plan in docs/LAUNCH.md.
DONE and verified by the builder: VR, T, C, A, G, W, N, B v1 and v2, J, F (estimate), M, M2, V parts 1-2, K part 1, R, L, S1 part 1,
H, E2, E1, P, X. The Q3 first-sale celebration is still open unless the builder noted it.
Planner calls on the builder's open questions (2026-12-01 18:00):
- Barn-Fresh mutation: DROP it. Barn loot is already special; no change.
- Mutation tag on bundle crates: DROP it. Bundles are machine output, not mutated wrecks.
- Convoy credit when a contributor leaves: store pending credit in discoveries (convoy_pending, an amount) and pay
  it through the Ledger on next join, capped at one order, expires after 24 h. Do it when convenient.
WAVE 3, in this order (each has a spec below with acceptance tests):
 1. W2 Whole-wreck towing and the Dismantle Bay (the Lumber Tycoon hauling feel: drag the big thing home)
 2. VR Vehicle roster 2: DONE (2026-12-02; Mud Crawler gated tier 2 until LG, raise it to 3 then; Flatbed visibly carrying 8 crates not built, low priority)
 3. R1 Damage and repair (the missing money sink, gentle)
 4. D1 Daily streak (D1 and D7 retention)
 5. T1 Titles and stats panel (status you can see over a head)
 6. H1 Bulletin board hints (teased secrets, weekly)
 7. V1 Visit a friend's yard (social, co-play signal)
 8. S2 Sound pass (engines, impacts, machines, UI)
 9. LG Late game tiers 3 to 5 (after W2 and VR; the economy has nothing to chase after tier 2 today)
10. OF While you were away, FR Friends bonus (research 3)
11. Then the older leftovers: S1 rest (Radio static done? check, Ghost Car), K rest, Y, U, E4, M1, LC, F finish.
If the queue runs dry add items from docs/IDEAS.md and docs/RESEARCH.md yourself and log them in HANDOFF.

## Lanes (2026-12-01 17:10)
A third lane now builds the world itself: docs/MAP_LANE.md (files, rules, queue M1 to M8). Build lane: stay out of
src/server/World, Config/Regions, Roads, Landmarks, MapBudget; item Z belongs to the map lane. Shared Studio is guarded
by docs/STUDIO_LOCK.md. Map lane logs in docs/MAP_STATUS.md.

## Done so far (planner review: 2026-12-01 afternoon)
Items 1-4 of the first queue were built and verified by the build chat: yard growth, contract board (plus
removal of the public Metal Press stations, Q1), event participation bonus, hidden barn and classic
restoration. Planner review notes for the builder, please handle when convenient:
- Contract rerolls happen on every join. Players could rejoin to reroll for better contracts. Fine for
  now (no saving), but if contracts ever pay a lot, save the 3 contracts in memory per server and keep
  them across respawn, and cap rerolls.
- Barn sell pays 2500 once per 24h and the discovery pays 250 once. Keep the 24h cooldown stored in
  saved data by os.time so a rejoin cannot skip it (verify this in code review).
- Public contract and barn money counts toward neither tier nor totalEarned (event bonus rule). Keep it
  that way so tiers stay tied to selling raw materials, unless the planner says otherwise.

## Build queue (in order). Each item has an acceptance test; use the dev hooks and real remotes.

### T. Tools and Miller's Hardware (DONE 2026-12-01, commit 5f6f48e, verified in Studio)
Problem: CuttingTorch and HandCart exist in Config/Shops (Miller's Hardware, $150 / $120) but there is
no Miller's Hardware in the world and the tools do nothing.
Spec:
- Place Miller's Hardware in town next to the other shops, for example at (-50,0,-30), using makeShop.
- HandCart: carry limit on foot 60 -> 100 (CargoService.carryLimit takes the player and checks
  unlocks["owned_HandCart"]). The HUD already shows Carry x/limit from the CarryLimit attribute.
- CuttingTorch: dismantling a Car Wreck, Pileup Wreck or Appliance needs one step fewer (stages - 1,
  minimum 2) for that player. Server enforced in SalvageService (per object per player progress rule:
  the final step is reached when stage >= stages - 1 for torch owners). Show "Torch" in the prompt text.
- Update the shop text so the item row shows what it does (one short line under the name).
- Objective buy_tool (+50) after career goals: buy either tool.
Acceptance: buy each tool through the real Purchase remote, CarryLimit attribute becomes 100 for a HandCart
owner, a wreck dismantles in 3 steps for a torch owner and 4 for a non-owner, a non-owner cannot get the
torch effect by any remote, rejoin keeps ownership (owned_ unlocks are already saved).

### C. Rare materials and the Salvage Codex (DONE 2026-12-01, commit 3579d18, verified in Studio)
Why: collection and rarity are the long-term chase in Lumber Tycoon. We already have the saved
discoveries table.
Spec:
- Rare materials with high value and low weight: Chrome Trim (raw 60, weight 1), Gold Wire (raw 140,
  weight 1), Vintage Badge (raw 400, weight 1). Chance per FINAL dismantle step: 3% / 1% / 0.2% for
  Car Wrecks and Pileup Wrecks only, 1% / 0.3% / 0% for appliances and cabinets. They go through
  CargoService.placeRewards like other loot. They cannot be pressed.
- First time a player gets each rare material or dismantles each salvage type: write
  discoveries["codex_<id>"] = true, toast "Codex: <name> discovered", and pay a small bonus ($25 for
  materials, $100 for rare materials).
- Codex panel (client, button next to Yard): grid of every material and salvage type with a locked or
  unlocked tile and a count. Completing groups pays a milestone: all common materials +$300, all
  salvage objects +$300, all rare +$2000 (once, saved as discoveries["codex_milestone_<n>"]).
- Contracts must never ask for rare materials (pool stays common).
Acceptance: DevGrant roll hook forcing a rare drop (Studio only), verify discovery flag, payout once,
milestone paid once, Codex panel screenshot shows locked and unlocked tiles, rare items sell at raw value,
weight is 1 each.

### A. Adjacency chains (DONE 2026-12-01, commit 82bf61f, verified in Studio; see HANDOFF)
Spec: give every placed machine a stable `uid` (PlacedMachine.uid, schema v4, migrate old saves by
assigning uids). PendingJob gets machineUid. Status labels and lamps then work PER MACHINE (this also
fixes the "two conveyors both show busy" gap). Chain rule: when a job finishes in machine A and a machine
B shares an edge with A and has a recipe whose input is A's output, B automatically starts as many full
batches as the output allows, 20% faster. Show a small arrow between linked machines.
Acceptance: place conveyor next to press, run a conveyor job, confirm the press starts by itself and the
bundle appears sooner than a manual run; move the press away and confirm the chain stops; schema v4
migration keeps old placed machines; two conveyors show independent status.

### G. Garage cosmetics (DONE, commit 6269729)
Paint color picker (6 colors) and a license plate with the player's name for every owned truck.
Stored in data.unlocks as paint_<id>. Acceptance: change color through the real remote, respawn from the
garage, color persists in data, no effect on handling.

### W. Weather (DONE, commit 402c850)
Spec: WeatherService with states Clear (70%), Rain (25%), Storm (5%), changing every 6-10 minutes,
published as Workspace attribute Weather. Rain: mud patches grow 25% (MudService scales the slabs and the
speed zone together), light rain particles on the client, slightly dimmer Lighting. Storm: mud +50% and the
Cargo Spill/Pileup duration is not affected. Never remove loot. HUD shows a small weather icon text.
Acceptance: force each state with a Studio hook, check mud factor, check the patch visual size matches the
speed zone, check the state returns to Clear.

### N. Night wrecks (DONE, commit 25578e3)
Spec: while Lighting.ClockTime is between 20 and 5, one Night Wreck (glowing, cyan neon trim) spawns at a
random wreck spot; it despawns at dawn. Loot like a Car Wreck plus double rare-material chances.
Acceptance: set ClockTime in Studio, confirm spawn, confirm despawn at 5, confirm rare chance doubled.

### B v2 notes (planner review of v1, 2026-12-01 16:00)
v1 is solid: server owned, owner only, cap 6 with a queue, 10 minute return, kill plane, returnAll before release.
Gaps to close in v2, in order: (1) hand carry currently just moves the crate into the inventory, so it feels like
a click-to-collect. Make "Carry" attach the crate visibly to the character (welded in front or on the back, one
at a time, slows walk speed a little by weight, cannot jump with it), drop with E again, walk to the truck bed
and press F to load. This is the Lumber Tycoon hauling feel. (2) Keep the inventory path as the fallback so nothing
is lost on leave. (3) A crate that someone else's truck drives over must not push it far (set a low
PhysicalProperties density, and a max linear velocity clamp in the existing 1 s loop). (4) Mutation tag on
a crate if its source material was mutated (after M). Acceptance: carry, walk, drop, load in Studio with real
remotes; crate never leaves the owner; walk speed drops with carry; rejoin returns it.

### B. Physical bundles (v1 DONE, commit 6daa972; see docs/BUNDLES_DESIGN.md; v2 below)
Why: Lumber Tycoon is physical logs you drag and load. We keep the inventory for loose materials but make
the high-value output physical, so hauling feels hands-on.
Spec (keep it small and server authoritative):
- A Metal Press or Compactor finishing a batch drops a physical Bundle part (a crate, weight from config,
  attribute BundleMaterial, BundleOwner = userId, Anchored false) next to the machine instead of adding to
  inventory. Cap of 6 uncollected bundles per yard; extra output waits as "queued" in the machine.
- Pick up by hand (E hold) to carry ONE bundle (slows walking, counts toward the carry limit), or load it:
  walk it to a vehicle bed or trailer and press E near the bed to load; the existing CargoService weight and
  capacity rules apply. Sell by dropping it in the dealer's yard sell zone (tag SellZone) or loading the
  truck and selling as today.
- Persistence: bundles on the ground are not saved; a rejoin returns them to the machine queue. Bundles
  left unclaimed for 10 minutes return to inventory so nothing is ever lost.
- No physics exploits: bundles are server-owned, only the owner or a teammate within 12 studs can pick
  up, network ownership stays with the server, unanchored bundles that fall below Y=-50 are returned.
Acceptance: run a press job, a bundle appears (not in inventory), pick up and load onto a pickup via the
real remotes, cargo weight rises, sell pays the same as the inventory path, 10 min timeout returns it
(use a short debug timeout hook), a second player cannot take it (needs two players; label unverified).

### J. Dismantle juice (READY, small, big feel)
From PowerWash Simulator: a stream of small satisfying completions. Per finished dismantle step: a short "ding"
sound (SoundService, pitch rises with step number), a quick particle pop at the part, a +progress tick on the
prompt text, and a camera-neutral screen toast "Step 2/4". Finishing a wreck: a "Stripped!" stinger plus a
loot tally line ("+14 steel, +6 copper"). Skip anything fiddly or that blocks movement. Client-side only
visuals driven by an existing server attribute or a new `DismantleStep` remote payload (server decides).
Acceptance: dismantle a Car Wreck in Studio, the sounds and particles fire per step (screenshot), none fire
for a rejected step, no extra server cost beyond one remote per step.

### F. First five minutes check (READY, small)
Roblox ranks by first-play bounce (<60 s and 60-180 s), so the first sale must happen fast. Measure with a
Studio test: time from spawn to first sale following only the HUD goals. Target: first sale in 3 minutes or
less, the first rare-looking find or contract visible inside 5 minutes, a clear "joyful moment" (confetti
toast plus rank-up sound) on the first sale. If over target, tighten the tutorial: spawn next to a
pre-weakened wreck (starts at stage 2) for new profiles only, make goal 1 and 2 shorter, and make the
HandCart unnecessary for the first sale. Acceptance: record the measured times in HANDOFF.

### M. Wreck mutations, no-weather set first (READY, small-medium)
From Fisch mutations. A salvage object rolls one visible variant when it spawns (server): Sun-Bleached x1.5
(common, pale paint), Chrome-Plated x2.5 (rare), Barn-Fresh x3 (only inside the Barn zone). Later with
weather: Flood-Soaked x2 (rain only), Frosted x2 (storm). Value multiplier applies to that object's loot
values only, max x5, shown as a floating tag and a Codex mutation row (never in contracts). Keep the
distinct look readable at 100 studs (colour or neon trim). Server-rolled, per object, no client input.
Acceptance: force each mutation with a Studio hook, loot value scales, the tag shows, Codex records it once
($25 first time), rate sampling: 500 spawns land within 20 percent of the target odds.

### M2. Weather mutations (READY, small, after V)
M review (planner): good, 5000-roll sampling matched targets; expected income lift is about 10 percent
(0.12*0.5 + 0.03*1.5), acceptable. Add the weather set now that weather exists: Flood-Soaked x2 (only while
Weather is Rain or Storm, wet dark skin plus a drip particle), Frosted x2 (Storm only, pale blue neon trim).
Rolled at spawn and respawn only while the weather is active; the mutation stays on the object after the
weather ends but new spawns stop rolling it. Keep total expected lift under 20 percent. Barn-Fresh x3 inside the
Barn zone only (one hidden barn car loot bonus, not general wrecks).
Acceptance: force weather with the Weather hook, 2000 rolls match the odds, none roll when Clear, Codex rows pay once.

### R. Conditional rare wrecks (needs W, then N)
From Lumber Tycoon 2 Spook and Sinister (1 in 100 variants that ignore biome rules) and Fisch conditions.
Codex entries show their spawn condition text once known ("Rain", "Night", "Storm"). Add a 1 in 100 "Sinister
grade" chance on a rare wreck that is Codex-only plus a big one-time payout. A per-server cap of live rares.
Roll everything on the server; give each server a daily seed so hopping does not farm it.
Acceptance: force weather and time with Studio hooks and check which wrecks can spawn; cap enforced.

### K. Codex milestones and Showroom Wall (READY after C)
From Stardew museum: rewards at 5, 10, 25 and 50 Codex entries (a title, a paint colour for G, a yard trophy,
one small perk like +1 trailer hitch slot capped). Rare finds can be displayed on shelves in the yard
(placeable like machines, server-issued ids, display only, cannot be sold from the shelf).
Acceptance: milestone pays once, shelf shows the item, rejoin keeps it, a visitor sees it (label unverified
without two players).

### S1. Secrets, batch 1 (needs T and W)
Rules: every secret has a visible but ambiguous clue in the world; everything rolls on the server; the
first-find reward is cosmetic or Codex-only so leaked guides do not break the economy; keep code digits
server-generated per season.
- Buried Cadillac: a tailfin sticks out of a mud flat; heavy rain hides it, a metal-detector tool (shop) pings
  to find it, digging takes several steps. Reward: a ruined classic that restores like the barn car.
- Radio static: a dead frequency at 3:00 in-game time reads coordinates that point to one rare wreck per week.
- Ghost Car (stormy nights): a flickering translucent sedan drives the highway; following it reveals a
  one-per-server Ghost wreck dropping "Spectral Chrome" (Codex only).
Acceptance for each: force the condition with a Studio hook, the clue shows, the reward pays once, server
state resets as designed.

### V. Vehicle and cargo anti-exploit pass (READY, do before B and any trading)
From the research: Roblox does not verify physics. Checklist: (1) driver owns the vehicle via the VehicleSeat
and ownership returns to Auto on exit; (2) loaded cargo is welded to the truck or trailer so it shares
the owner; (3) per-vehicle speed cap that includes cargo mass and mud, with a server heartbeat check of
position delta that rubber-bands and logs violations; (4) cap loose physics pieces per player and despawn
debris after a timer; (5) wrecks stay anchored and simple until interacted with. Server authority prototype is
optional and needs a 10 truck load test first.
Acceptance: a Studio test that teleports a vehicle with a bad delta gets reset, cargo stays attached
through a hard turn, debris cap holds.

### L. Scrap Rush weekly event (READY, small system)
From Grow a Garden weekly updates and Fisch admin events. A fixed weekly slot (Saturday 2 pm US Central) when
a 20-30 minute public event boosts rare and mutation odds server-wide, with one cosmetic reward you
must be online to claim. Reuse EventService and the participation bonus. Exclusives are cosmetic only.
Acceptance: Studio hook starts the event, boost multiplier applies and ends, reward pays once.

### X. Convoy contracts (READY after the contract board, small)
Some contract-board orders are too heavy for one truck; payout splits by verified delivered weight per player.
Acceptance: two contributions deliver and the payout splits proportionally (needs two players, so label
unverified; simulate with a hook that credits two fake userIds).

### Z. Regional wreck tables and landmark goals (OWNED BY THE MAP LANE, see docs/MAP_LANE.md M5; build lane skip)
From Lumber Tycoon 2 biomes (where you explore decides what you can harvest) and A Dusty Trip landmarks.
Read docs/WORLD_LAYOUT.md first (Westfield, Ironworks, Pine Ridge). Add Config/Regions.luau: per region a
spawn table of salvage objects and mutation weights, plus 2 named landmarks. Westfield: appliances and metal
crates (safe, low value). Ironworks: CarWreck and PileupWreck, steel heavy, Chrome-Plated common. Pine Ridge:
rarest wrecks, Barn-Fresh, Flood-Soaked in rain, copper heavy, mud. Each landmark (a water tower, a drive-in
sign, a ruined gas station) has a one-time "Discovered" toast, a Codex row under a new Places group, and
pays $50 first visit. Landmark visit is detected on the server by proximity (30 studs, once per profile,
saved in discoveries). A HUD line shows "Explored 3/9".
Acceptance: Studio hook teleports to each landmark, discovery pays once and persists in discoveries, a region
spawn sample of 200 objects follows its table within 15 percent, Codex Places group completes and pays a $300
milestone once.

### Y. Collector NPC and restoration ladder (READY after K, medium)
From Car Mechanic Simulator barn finds. A collector NPC at the Property Office buys restored classics at a
rotating price (x0.8 to x1.3 daily, server seeded) and asks for one "wanted" classic per day for a bonus. The barn
classic gains a chain: Rust Bucket -> Driveable -> Show Quality, each step needs specific parts that come only from
named wreck types, plus a slow guaranteed path (buy parts from Miller's at 3x). Display, sell or drive.
Acceptance: each stage consumes the right parts, a wrong part is refused, price multiplier is server only,
the bonus pays once per day (stored by os.time in discoveries).

### U. Mastery perks (READY, medium, instead of any wipe rebirth)
Per-skill mastery with small permanent perks: Salvage (torch cuts 5 percent faster at levels), Hauling (carry
limit +5 each, max +25), Processing (machine time -3 percent each, max -15), Exploring (landmark pay +10 percent).
Level up from counts (dismantled objects, kilos hauled, batches, landmarks). Total perk power capped at 25 percent
overall, shown on a Mastery panel. Never resets.
Acceptance: DevGrant jumps a level, perk applies server side, cap holds, panel shows progress, no schema break.

### H. Hotfix Q4 (URGENT, small)
See QUESTIONS.md Q4. Sinister pays $1500 every time and rolls identically on every fresh server for a given
day and spawn counter. Fix exactly as written there. Acceptance listed there.

### E2. Remote hardening (READY, medium, do before more features)
Roblox docs: exploiters can fire remotes and ProximityPrompts at any range and frequency. Add
Server/Util/RateLimit.luau (token bucket per player per remote) and wrap EVERY OnServerEvent and every prompt
Triggered handler that changes state. Numbers (tune later): sell and process 5/s burst 10; purchases 2/s burst 4;
paint and UI info requests 10/s; contract accept or deliver 1 per 2 s; dismantle and dig follow prompt hold time
(one step per hold duration minus 20 percent). Over limit: drop the request, count it; 3 floods in a minute writes
a flag. All handlers validate types (number not NaN or inf, strings from a whitelist, Instances are real children
of the expected parent), range (server position vs object), and ownership. Remotes carry intent only.
Start in log-only mode for the first run if a handler is unsure; then enforce.
Acceptance: a Studio hook fires a remote 200 times in a second, only the burst is accepted, a flood flag appears;
a remote with a NaN, a table, or a huge string is dropped without error; a list of every remote with its limit is
written to docs/REMOTES.md.

### E1. Economy ledger and telemetry (READY, medium)
Today services do money += directly. Add Server/Services/Ledger.luau with Ledger.source(player, kind, amount)
and Ledger.sink(player, kind, amount) as the ONLY way to change money (kinds: sell, contract, event, codex,
objective, barn, sinister, rush, fuel_none, shop, upgrade, plot, fee). Each call also does
AnalyticsService:LogEconomyEvent (pcall, skipped in Studio, max 10 resource types, keep kinds under 20) and updates
a per-player rolling cash-per-hour window. Flags (ring buffer of 200 plus AnalyticsService custom event
anti_cheat_flag): cash per hour over 3x the tier ceiling in Config/EconomyLimits, one transaction over 10x the median
of its kind, money changing by something the ledger cannot explain between two samples (compare data.money to a
shadow total every 10 s). Funnel events: onboarding (spawn, first dismantle, first sell, first purchase, first contract).
Acceptance: grep finds no money += or money -= outside Ledger; DevLedger hook prints sources and sinks by kind;
a fake exploit (DevGrant 1000000) is flagged; sample funnel step events fire once each.

### P. Data safety audit (READY, small, mostly reading)
Check DataService against the research: (1) schemaVersion and ordered migrations (done, v4); (2) if the load
fails the player is NOT saved over with defaults (profile marked unsaved and the player told); (3) UpdateAsync
only, with session lock written inside UpdateAsync; (4) retry with backoff 1, 2, 4, 8 s then give up and keep
the profile in memory; (5) autosave every 60 to 120 s plus BindToClose with a time budget; (6) in Studio use store
names with a _TEST suffix; (7) budget: one write per player per autosave. Write findings and fixes in HANDOFF.
Acceptance: a hook simulates a failing GetAsync and shows the player is not overwritten; a hook simulates
UpdateAsync throwing and shows retry then give up; names confirmed.

### E4. Pacing table and test (READY, small-medium)
Targets (research, tune with telemetry): first purchasable upgrade in 2 to 4 minutes, first feel upgrade
(second machine, trailer or better vehicle) in 10 to 15, first tier in 45 to 90 minutes of play. Add
Config/EconomyTargets and a DevPacing hook that simulates an average player from config only (income per minute
by tier from salvage rates and prices) and prints the three times. Cost curves: repeatable machine upgrades
base x 1.15^level (cap 20), discrete tiers 1.35 to 1.5x the previous. Acceptance: DevPacing prints times inside the
targets or the builder states which price to change and why.

### M1. Mobile, controller and accessibility pass (READY, medium)
Touch targets at least 44 px (56 for important), 8 px spacing, bottom 25 percent of screen kept free for the
thumbstick, ScreenInsets CoreUISafeInsets. One context button that becomes Hitch, Load, Dig, Sell. Max one
ProximityPrompt within 6 studs; hold 0.3 to 0.5 s. Gamepad navigation on every panel (GuiService.SelectedObject,
NextSelection links, visible highlight). Read GuiService.PreferredTextSize, PreferredTransparency and
ReducedMotionEnabled in the HUD and panels. Never color alone: mutations and conditions already have text tags,
verify the Codex and shop. Phone budget to test on Studio emulator: under 500 draw calls, under 500k triangles.
Acceptance: Studio device emulator screenshots (phone portrait and landscape, tablet), every button measured by
script, tab navigation reaches every control with a gamepad emulator.

### LC. Live config (READY, small)
Server reads a LiveConfig table (weekly featured wreck class, contract modifier, Scrap Rush slot, banner text) from a
ModuleScript default and, in a published game, a DataStore or MemoryStore key if present, so a weekly rotation
costs one edit. Studio hook DevLiveConfig(key, value). Acceptance: changing the featured class changes spawn
weights without a restart; a missing key falls back to defaults.

### E3. Sell saturation (LATER, only after telemetry shows runaway income)
If one material floods, drop its sell price 2 percent per unit sold by that player in the last 10 minutes, floor 70
percent, recovering over 10 minutes. Per player so nobody can grief a shared price. Do not build before the
ledger shows the need.

### LG. Late game: tiers 3 to 5, smelting and the endgame curve (READY, large, DO AFTER W2 and VR)
Gap found in review: Progression ends at tier 2 (6000 lifetime earned). A player passes that in a few hours and then has
nothing to chase. Planner math from the current config (Car Wreck about 89 raw, Appliance about 28, strip rate about
20 to 30 per minute by hand, tier 1 at about 60 minutes): the curve below keeps roughly 3x earned per tier while income
per hour roughly doubles per tier through machines, vehicles and regions, giving about 3 to 4 hours to tier 3, 10 hours to
tier 4, 25 hours to tier 5.
Tiers (Config/Progression): SUPERSEDED 2026-12-02 by QUESTIONS Q11: tiers at 1500 / 10000 / 40000, three tiers for launch, prices via one config pass (the old 18000/50000/130000 and tier 4 and 5 below are only a fallback). Messages name what unlocks.
- Tier 3: Flatbed Truck (VR), Dismantle Bay (W2), Smelter machine (new), Ironworks second scrapyard (RequiresTier 3).
- Tier 4: Semi cab and long trailer (new vehicle, capacity 3000, slow, needs wide roads), Refinery machine (new),
  Pine Ridge rare wreck table (map lane Z reads tier), Yard expansion 3 and 4 (+2 cells per side again, prices 2500, 5000).
- Tier 5: Mud Crawler tuned, Collector Showroom gold shelf, Legacy mastery perks (U), Convoy orders x1.5 size.
New materials: SteelIngot (weight 12, raw 36, from the Smelter: 1 SteelBundle plus 5 seconds), CopperIngot (weight 9,
raw 64, from the Refinery: 1 CopperBundle), both pressed-chain friendly (the adjacency chain rule A already links
press to smelter). Smelter and Refinery follow the machine price scaling rule, recipes in Config/Machines, status
labels and lamps per machine already work. Contracts at tier 3 and up may request ingots (add to the pool by tier).
Money sinks that scale with tier (so inflation stays in check): yard expansion prices above, machine price scaling
(+25 percent per owned), vehicle repairs (R1), semi and flatbed upkeep via repair price class.
Acceptance: DevGrant jumps totalEarned past each threshold, the tier message and unlocks appear, shops mark items
restricted below the tier on the SERVER, a Smelter placed next to a Press chains automatically (reuse DevChain), the
pacing hook DevPacing (E4) prints approximate hours to each tier inside 3 to 4, 8 to 12, 20 to 30 hours; flag any
tier that falls outside and say which price or threshold to change.

### W2. Whole-wreck towing and the Dismantle Bay (READY, large, the signature feature)
Why: Lumber Tycoon is about dragging the big thing home. Today wrecks are anchored and you strip them where they lie.
Spec: Car Wreck, Pileup Wreck and Night Wreck get attribute Towable = true (not event crates, not Sinister).
A Tow Truck (item VR) shows a prompt "Hook wreck" on a towable wreck within 14 studs of its rear hook point. Server:
only one wreck per truck, owner = driver, the wreck is unanchored and attached with a RopeConstraint or a
BallSocket at the truck hitch, mass set so it drags (heavier wreck slows the truck like cargo, use the existing
cargo weight and speed factor), network owner stays with the server or the driver as for trailers. "Unhook"
prompt anywhere. A towed wreck that is not hooked for 3 minutes, or whose driver leaves, returns to its original spawn
(anchored, stage kept). In your yard a placeable machine "Dismantle Bay" (new machine, price scaling applies,
footprint 3x3) takes a hooked wreck when the truck backs into its zone: the wreck is anchored inside the bay and
stripped there with the normal Dismantle prompts, loot goes to the owner (+25 percent, no mud risk), after the
final step the wreck respawns at its original spot after the usual respawn time. Mutations, Sinister and rare chances
travel with the wreck. Event wrecks stay on the road.
Risks and rules: one hooked wreck per player, wreck cannot be hooked by another player while owned, velocity cap and
fall-out-of-world return (reuse the bundle crate pattern), the speed guard must treat the towed wreck as part of the
vehicle (call allowTeleport when the server moves it), never let a hooked wreck be sold or duplicated, count it in the
loose-part cap.
Acceptance (Studio, real prompts by hand): hook, drive 200 studs, wreck follows, speed drops, unhook, auto return after
3 minutes (short debug timeout hook), leave while towing returns it, Dismantle Bay strip pays 25 percent more than
in the field (sample 5 strips), a second hook attempt on a taken wreck is refused, speed guard does not rubber-band.

### VR. Vehicle roster 2 (READY, medium)
Add three vehicles to Config/Vehicles and the shops, each a goal with a different job:
- Tow Truck (Westfield Motors, tier 1, $4500): capacity 300 kg, top speed 55, offRoad 0.4, hook point at the rear for W2.
- Flatbed Truck (Ironworks Equipment, tier 2, $7000): capacity 1400 kg, top speed 42, offRoad 0.3, can carry up to 8 bundle
  crates visibly on the bed (reuse the load prompt), pairs with convoy orders.
- Mud Crawler (Westfield Motors, tier 3, $9500): capacity 600 kg, top speed 38, offRoad 0.95 (nearly ignores mud), narrow.
Each has a paint list and plate support (G). Price check against ECONOMY.md and the pacing table E4.
Acceptance: buy each through the real Purchase remote, spawn and drive (DevDrive), cargo capacity attribute matches,
mud factor matches offRoad, tier gating enforced on the server, objective buy_big_truck accepts the Flatbed.

### R1. Damage and repair (READY, small-medium, gentle money sink)
Vehicles take damage from hard collisions (server computed from velocity change, deadband so normal bumps cost
nothing) and from storm lightning-free hazards later. Health 0 to 100 as a model attribute; below 30 the top speed
drops up to 40 percent (never disables the truck). Repair at Dave's Garage prompt for money (rate $0.4 per point times
vehicle price class, free for the starter pickup so new players are never stuck). Show a small health bar on the HUD.
All money through the Ledger kind repair. No client damage input.
Acceptance: a DevCrash hook applies a collision, health drops, speed factor drops below 30, repair restores health and
charges the exact amount, starter pickup repair is free, no damage from driving over a 1-stud bump.

### D1. Daily streak (READY, small, retention)
Server-only DailyService: first join each UTC day records the day in discoveries (daily_day, daily_streak). Rewards by streak
day 1 to 7: small cash ($50 to $200 through the Ledger), day 3 a paint tint, day 7 a plate style "Regular" (cosmetic),
then loop. A miss resets the streak but keeps best streak. Toast on join plus a HUD chip. No way to claim twice
(server checks the saved day). Never pay offline cash.
Acceptance: DevDaily(day offset) simulates next days, rewards pay once per day, a skipped day resets the streak, the
cosmetic unlocks once.

### T1. Titles and stats panel (READY, small-medium)
Over-head BillboardGui showing name, tier and one earned title (chosen in a Stats panel from titles earned by Codex
milestones, first Sinister, Barn restoration, 100 convoy kilos and so on). Stats panel (button next to Codex): total
earned, wrecks stripped, kg hauled, contracts done, finds, play time, best daily streak, all read from existing saved
stats and discoveries. Titles stored as discoveries title_<id>; selection stored as one field in unlocks. Server decides what is
shown; the billboard is built server-side and replicated.
Acceptance: earn a title through its hook, it appears in the panel, select it, other client sees it (label unverified
without 2 players), cap on billboard distance 60 studs for performance.

### H1. Bulletin board hints (READY, small, teased secrets)
A weekly rotating hint board at the Scrap Exchange or beside the Contract Board. Config/Hints.luau holds 1 to 3
deliberately cryptic lines per secret (Buried Cadillac, Radio static, Ghost Car, barn, Sinister) and a weekly schedule
(pick by ISO week). Lines are clues, never coordinates: "Mud remembers what the rain hides." A shopkeeper rumor line also
appears in the shop panel once a week. A hidden Codex row "Rumor heard" pays $10 first time per hint.
Acceptance: the line changes with a simulated week, the board prompt opens a panel, hint pays once, no hint contains a
coordinate or a number that solves a secret outright.

### V1. Visit a friend's yard (READY, small, social and co-play)
Prompt at the Yard Office: "Visit a yard" lists online players with yards (server built list, no client input except the
index); teleports the visitor to the guest gate of that yard (a marked spot outside the pad); visitors cannot use or
pick up machines (PlotService owner checks already exist: verify) and can see Showroom shelves. Owner can toggle visits off
(attribute stored in unlocks). Rate limit and range checks apply.
Acceptance: Studio with 2 clients if available (otherwise label unverified and test the teleport and refusal path with a fake
second yard), visitor cannot touch machines, owner toggle refuses.

### S2. Sound pass (READY, medium, needs owner audio if possible)
Engines (pitch and volume by speed, client side), tire noise on dirt, impact thuds on collision, machine hum and press
thump (per working machine, 3D, capped at 8 audible), dismantle ratchet per step, UI clicks, per-region ambience once the
map lane lands. Use rbxasset://sounds built-ins where they fit; if the owner supplies Roblox audio ids, put them in
Config/Audio.luau (one table, easy to swap). Respect GuiService volume settings and add a mute toggle in settings.
Acceptance: Studio test hears engine pitch rise with speed (log the PlaybackSpeed values), sounds do not stack beyond caps,
mute works.

### OF. While you were away (READY, small-medium, re-entry without offline cash)
Research 3: re-entry design lifts sessions per day. On join, if machines had queued work when you left, finish it as if time passed
(capped at 30 minutes of machine time per machine, only jobs already queued, outputs become bundle crates in the yard or
inventory; NO cash and NO event rewards are paid offline). Toast "While you were away: 6 bundles finished". Contracts and the daily
streak are unchanged. Server computes elapsed from the saved leave time with a hard cap and ignores clock jumps (use os.time delta
clamped to 0..1800 s). Acceptance: leave with 3 queued jobs, rejoin after a simulated 10 minutes (dev time offset), outputs match 10
minutes, rejoin after 5 hours gives only 30 minutes, no money changes, a second rejoin in a row gives nothing.

### FR. Friends bonus (READY, small, co-play)
Algorithm favors friend co-play. While a Roblox friend is in the same server, each of you gets +5 percent on Scrap Exchange sale
value per friend present, cap +15 percent. Server checks Player:IsFriendsWith with a cached result refreshed when players join or
leave (never per sale). Toast on first bonus. No Robux. Accounts that are friends with each other cannot stack past the cap.
Acceptance: dev hook fakes friend pairs, sale values scale 1.05 and 1.10 and cap at 1.15, leaving removes it, Ledger kind unchanged
(still sell) with the bonus included in the amount.

### BT. Beta launch via Experience Betas (OWNER + planner, no code)
See LAUNCH.md Phase 3: use Roblox Experience Betas for the soft launch so the game does not appear in Home Recommendations until the gates pass.

## Deferred or needs the owner
- Physical bundles (DECIDED YES, see item B): Lumber Tycoon's heart is physical logs you drag and load. We
  chose bulk inventory in the MVP. Option: the Metal Press drops a physical bundle Part that players pick
  up or winch onto a flatbed. Big feel upgrade, big cost (network ownership, exploits, cleanup).
  Planner recommendation: do it after the queue above, only for bundles, and keep the inventory system.
- Player trading: needs two-player testing and a published place. Later.
- Weekly leaderboard: needs OrderedDataStore, needs a published place. Later.
- Rival scavenger AI: skip for now (complex, low value solo).
- Tow/rescue winch, weather, night wrecks: good ideas, queue after item 6.
- Real DataStore test and two-player test: still need the owner to publish a private test place.

## Rules from the research (planner decisions for the open questions)
- Rare items are NOT tradeable. Trading stays deferred until session locking is proven on a published test
  place, items have server-issued ids and a trade log exists (Lumber Tycoon 2 was damaged by dupes).
- Robux monetization (later) is cosmetic and convenience only: paint, plates, decals, yard decor, private
  server, extra garage slots. Never sell core machines, region access, or random luck boosts.
- Prestige, if ever added, is mastery perks (small, 2 to 5 percent), never a wipe-everything rebirth.
- No fiddly micro-steps in dismantling; never undo a player's finished work.
- Every paid random item (if ever added) shows all odds totalling 100 percent.
- Keep the weekly cadence in mind: something new or an event every week beats one big drop.

## Balance guardrails (planner rules)
- Money per minute should not exceed about 3x the pace of the previous tier at any tier.
- Anything that pays a bonus must be capped per hour or per event.
- New content must not remove the need to haul: heavy loot stays heavy.

## ASSET POLICY (2026-12-02): all lanes
Read docs/ASSET_POLICY.md. No Toolbox scripts, no require(id), no InsertService, no Toolbox plugins, no brand/copyright content.
Any outside asset gets a register row first. Audio pass (CC0 only) is OK to plan but is not a release gate.

## CM: car body pass (planner 2026-12-02 22:35, UPDATED 22:55 after research: use Quaternius 2018 Cars Pack for player cars, NOT Kenney Car Kit; see docs/CONTENT/ASSET_SHORTLIST.md. PAUSED until Gates 1-3 are green)
Owner OK'd building off Kenney's CC0 Car Kit (45+ generic cars, trucks, vans, debris; kenney.nl/assets/car-kit). Not a gate: the code-built Parts vehicles work today.
Plan: keep our physics chassis, wheels, hinges and DevVehicles hooks exactly as they are (VehicleService makeWheel, RearWheel/FrontWheel names, PartVisuals tint). Replace only the BODY look (bodyKind pickup, tow, flatbed, crawler) with an imported MeshPart welded to the chassis. Also usable for wreck bodies in SalvageObjects and Kenney's debris pieces for scrap.
Steps: (1) owner or planner downloads the kit, license.txt saved to third_party/kenney_car_kit/; (2) one body imported in Studio (Asset Manager, mesh import, owner account, Studio lock held), moderation passes; (3) register row in ASSET_POLICY.md; (4) VehicleService builds that body for ONE bodyKind first.
Checks that decide if it is worth it: paint recolor still works (Kenney models use one colour texture, so Paint.luau tinting may need a separate Color-able part or a SurfaceAppearance approach); triangle count under the M1 budget on phone (aim under 3k per body); hitbox and seat position unchanged; no brand-like details. If paint cannot work, keep our parts for player vehicles and use the Kit only for wrecks and decor.
Acceptance: one pickup with a Kenney-based body drives, tows, is painted all 10 colours, and MapDrive still passes; frame time at spawn does not drop.

## PN: paint upgrade and paid finishes (planner 2026-12-02 22:45; Robux part stays OFF until soft-launch gates pass)
Paint today: 10 colors in Config/Paint.luau, saved as unlocks["paint_<index>"], new entries at the END only. Owner wants more paint, special paint and paid paint.
Free and earned (can ship any time, safe): new colors added at the end of Paint.COLORS with requiresEntries or requiresDiscovery (region stars, events, titles). Keep at least 3 free colors that need no unlock.
Finishes (second field on an entry, e.g. finish = "metallic" | "matte" | "chrome" | "pearl"): set Part.Material (Metal, SmoothPlastic, Glass-free) and Reflectance on the body parts only, same tint pipeline in PartVisuals. Pure look, no stat change.
Paid (Robux, later): metallic, matte, chrome and color-shift packs, 3 to 5 colors each, fixed known contents, NEVER random. Sold as a game pass or developer product that sets a profile unlock; server checks ownership through MarketplaceService, not the client. Also earnable ones remain earn-only (Collector Gold, Rush Orange, Daily Teal never sold). Rules from MAP_BALANCE_AND_ROBUX.md 6.1 apply: style only, no stats.
Acceptance (free part): a metallic and a matte entry look different from plain in Studio on the pickup; saved choice survives rejoin; old saves with paint_1..10 unchanged.
Acceptance (paid part, only after soft launch): buying a pack on a test account unlocks exactly those paints, refund/failed purchase unlocks nothing, restore on rejoin works, Ledger flags quiet.

## Planner pass 2026-12-03 ~05:00 UTC
- Reviewed new commits since the last pass: map lane Q14 and Q13 verified (NPC talk prompt rate-limited, scatter and event spawns off the road), Ford line reworded. No new src from the build lane. Gates 1 to 4 unchanged: they need the TEST place for QA 35/36, a stranger run, a phone check and a friend. Nothing for me to tick beyond the audit_remotes note.
- Q16 still open: "Buried Cadillac" and "Cadillac Pink" are still player-facing in Trophies.luau:62, Hints.luau:10/13, Titles.luau:96, Paint.luau:26. Build lane, display strings only.
- Mesh upload: Creator Hub cannot take meshes; Studio import or Open Cloud API key only. tools/upload_model.ps1 is ready (key from env var). Studio is held by the map lane, and another Claude session holds the computer, so the tow truck import waits.

## Planner pass 2026-12-03 ~06:50 UTC
- New: 07ae87d map Stunt Park, rail line, wind farm, balloons. Reviewed: no remotes or prompts, cheap loop. Q17 written (trampoline and ice physics acceptance, hold new content).
- Gates unchanged. No QA_RESULTS.md yet. Studio lock is free but the computer-use grant expired (2 h idle), so the tow truck import waits for the owner to re-approve or send an API key.

## 2026-12-03 07:55 owner request: own movement, vehicle lock, winch, and a money plan
Owner liked three marketplace products (movement, vehicle locking, winch) but the decision is build our own, no purchases and no copying. Full plan in docs/MONEY_AND_FUN.md: WN winch and rescue jobs, VL vehicle lock (default Locked), MV1 sprint and stamina, plus fun rules and money pacing. Queued for after Gates 1 to 3 are green. The planner could not open the marketplace pages.

## 2026-12-03 08:10 owner rethink: solo first winch, Lumber Tycoon style plot permissions
Winch redesigned (docs/MONEY_AND_FUN.md WN): solo tension-and-anchor recovery, pay from world sites with respawn timers, no pair caps, co-op only a bonus. Vehicle lock replaced by PP plot permissions: Visitor walks anywhere but cannot interact, Whitelisted full access incl. vehicles, Blacklisted cannot enter. Queue for the build lane after Gates 1 to 3: PP, then WN, then MV1. Builder: PP needs a save-schema migration (lists of user ids, max 50 each) and Permissions.canUse checked at every prompt, door, pickup and seat.

## 2026-12-03 08:25 owner: main loop should be Lumber Tycoon style with cars involved
Proposal in docs/MONEY_AND_FUN.md section 0, MAIN LOOP v2 "cars are the trees": physical parts from stripped wrecks, carry and load on truck beds, Yard crusher/shredder/press, Car Crusher cube, sell by weight and grade or keep to restore and build. Waiting for the owner's yes. Prototype slice (one Sedan) after Gates 1 to 3, behind a Flag. Not queued for the build lane yet.

## 2026-12-03 08:40 owner: sources and rarity, then processing as choices (sell, build, restore, upgrade)
Written in docs/MONEY_AND_FUN.md section 0b: source table with rarity tiers, condition grades, seven routes (SELL, REFINE, BUILD, RESTORE, UPGRADE, CONTRACTS, COLLECT), reuse list, order of work. Waiting on owner picks (main goal after hour 1: BUILD or RESTORE). Not queued for the build lane until Gates 1 to 3 are green and the owner confirms.

## 2026-12-03 09:10 owner: "keep building on it and planning all the details"
Wrote the detailed design set: docs/DESIGN/PARTS_AND_RARITY.md (data model, rarity odds, condition, 8 wreck classes), ROUTES_AND_RECIPES.md (sell, refine, crusher, build pieces, restore formula, upgrade recipes), PHYSICAL_PARTS_TECH.md (entity model, caps, exploits, save schema), PROGRESSION_AND_PACING.md (minute by minute, tier unlocks, sinks, checks) and docs/BUILD_QUEUE_V2.md (V2-0 to V2-16 with acceptance). Build lane: do NOT start until Gates 1 to 3 are green; then V2-0 first. EV check run: tier A sedan 75 coins, B 91, C 116, D 208, E 125.

## 2026-12-03 09:40 owner: cool cars (not only utility), base and building must save permanently
Wrote docs/DESIGN/CARS_AND_GARAGE.md: WORK and CAR families, handling profiles on the existing chassis, mesh bodies and finishes, customisation, express contracts, time trials, Stunt Park scoring, Dealer, garage slots, and permanent building saves (autosave, backups, BindToClose, safe migration). Items C-1 to C-6 and P-1 added to docs/BUILD_QUEUE_V2.md. P-1 (save hardening) is worth doing early because it protects Gate 1 for building too. Owner also asked about Amazon Ergo (open-weights coding model, released 2026-12-01): not needed for the project; see chat.

## 2026-12-03 10:00 owner: races and deliveries are too much, make vehicle roles matter in the main loop
Changed docs/DESIGN/CARS_AND_GARAGE.md section 3: stat triangle (cargo, tow rating, speed and handling), tow classes for loads, role table for every vehicle including new Muscle, Rally Wagon, Hatchback, Coupe, Van, Supercar, and new trailers (Enclosed, Flatbed Trailer, Car Hauler, Parts Rack). Races, time trials and express deliveries moved to an optional SIDE item after release. BUILD_QUEUE_V2 C-1 and C-4 updated. New config fields needed: towRating, handling; existing prices and speeds untouched.

## 2026-12-03 10:15 owner: sports and super cars should have decent storage and tow; goal is working toward cool cars
CARS_AND_GARAGE.md updated: Hatchback 3 slots, Coupe 3 and tow 2, Supercar 4 and tow 3, new Grand Tourer (best car storage). Trucks keep the extremes (Flatbed 2000, Tow Truck pulls a bus). Added "the chase": roster families, about 12 cars at release and about 25 in season one, four ways in (buy, restore, find, earn), the upgrade ladder with caps (engine stages, turbo, tires, suspension, weight, cargo mods, hitch, brakes), the Garage Book codex. Test values.

## 2026-12-03 10:30 owner: "all sorts of vehicles that would fit"
Wrote docs/DESIGN/VEHICLE_ROSTER.md: fit test, six physics families by effort, about 55 vehicles and trailers across road cars, off-road, work trucks, heavy equipment, two-wheel and trailers, with test stats and a release plan (12 at release, about 25 in season 1, then seasons 2 and 3). Heavy equipment is tied to content: bulldozer clears rockfall and trees, backhoe and excavator dig buried finds. Nothing built.

## 2026-12-03 10:45 owner: heavy equipment must not be a big price for little use, and it must be safe in multiplayer
VEHICLE_ROSTER.md: new section on equipment economics and multiplayer safety. Modest prices, real income jobs, a Rental Depot (about 10 percent of price for 15 minutes), timed shared obstacles (open for everyone for 20 minutes, then respawn), personal instanced buried finds, and an abuse table (PP locks, soft collisions, Clearable-only blades, rate limits, reward tracking). Acceptance tests included.

## 2026-12-03 11:05 owner: skid steer is useless (clicks do it); zones with different money making; processing timers
docs/DESIGN/ZONES_AND_PROCESSING.md: seven-zone ladder (Westfield, Open Country, Ironworks, Pine Ridge, new Quarry, Docks, Highlands) with different activities, loot tiers and vehicles per zone, soft gates; equipment tied to processes; processing timers (Quick 2-3 min, Normal 4-6, Big 8-10 with +15 to 25 percent yield) stored as server finish times so they run while away; tending, chaining, ready alerts, anti-boredom checklist; click-first controls. Skid Steer removed from the roster. Map lane: Quarry and Docks are proposals, not built.

## 2026-12-03 11:30 owner: "think out all details and do it"
Built tools/economy_v2_sim.py (trip model by zone and vehicle plus progression sim) and docs/DESIGN/ECONOMY_V2_CALIBRATION.md. Findings: zone 2 paid no more than zone 1 (fixed with cluster and mix), Docks too rich (richness 0.8), bed capacity needs bed cells = 6 x cargoSlots, early timers must be shorter, tier 3 should move from 40,000 to 55,000 earned to land near 3.7 hours. Wrote docs/DESIGN/README.md (index, decisions, open questions) and Q19 for the build lane. No src edited: lanes own src and the gates come first.

## 2026-12-03 02:45 owner: goal is money, base, loot and vehicles; plot-only building; open all zones; long build-up; pass, dailies, special end vehicle, free beginner vehicle with pass
Answered the open questions in docs/DESIGN/README.md and wrote docs/DESIGN/PASS_AND_DAILIES.md: fairness rules (no faster earning for payers, pass starter has equal stats, season vehicle returns as a free Restore project), 40-level two-track season, 7-day streak dailies with server day, tiers 0 to 6 with a 40 to 60 hour main ladder (tiers 4 to 6 are guesses), zone ladder, build items PS-1 to PS-4. Owner must create the game pass in Creator Hub. No src changes.

## 2026-12-03 08:47 UTC planner pass
New since last pass: build lane Gate 1 data tests (QA 32 to 36, 38 verified in Studio, impact sound id needs owner moderation check), map lane RegionExtras.luau (static scenery, no prompts, remotes or loops, fine). Gate 1 now only needs a real published TEST server rejoin test (owner) plus QA 37. Gates 2 to 5 unchanged and need people. No new Q needed. v2 design and pass design are waiting behind the gates (Q19).

## 2026-12-03 03:00 CT owner: keep chats short, save progress, start a new chat
Wrote docs/PLANNER_RESUME.md as the single resume sheet for a fresh planner chat.

## Planner pass 2026-12-03 09:03 UTC (new planner chat)
No new commits since the resume sheet. Audited server code for Gate 1 and Gate 4: wrote Q20 to Q23 in QUESTIONS.md and answered Q18 (build). Build order: Q20, Q21, Q23, Q22. Read from code only, not reproduced in Studio. Not audited: Parts, Decor, Title, Visit, Showroom, GhostCar, RadioWreck and CodexService internals, client code, map lane files.

## Planner pass 2026-12-03 11:10 UTC
Accepted Q20. Reviewed frontier areas (no remotes or prompts). Wrote Q25, Q26, answered Q24. Server audit of the remaining services found nothing new. PC copy not pulled (computer not linked).

## Planner pass 2026-12-03 19:15 UTC
Accepted Q21. Map lane holds the Studio lock since 18:47Z. Q22, Q23, Q25, Q26 still open.

## Planner pass 2026-12-03 19:20 UTC
Owner approved Q24. Audited client for controller and phone: Q27 to Q29. TitleService.select checked, fine.
