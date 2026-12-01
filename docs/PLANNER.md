# Planner notes (owned by the planning chat)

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

## NEXT UP (planner, 2026-12-01 17:00). Research 1 and 2 are in docs/RESEARCH.md; launch plan in docs/LAUNCH.md.
DONE and verified by the builder: T, C, A, G, W, N, B v1, J, F (estimate), M, V parts 1-2, K part 1, R, L, S1 part 1.
Builder is very fast, so the risk now is hidden holes. NEW PRIORITY ORDER (do these before more content):
1. H  DONE (54d2957, reviewed OK).
2. E2 DONE (ab845f7). Reviewed: table of every remote with limits, validation and prompt range checks is exactly what was asked.
   Planner follow-ups, small: add any remote added later to docs/REMOTES.md, and add a CI-style Studio hook
   DevRemotesAudit that lists every Remotes.get(...) with an OnServerEvent but no RateLimit wrapper.
3. E1 Economy ledger and telemetry (every cash source and sink through one module, alerts).
4. P  Data safety audit (no-save-on-failed-load, retry backoff, autosave, test store names).
Then content: M2, K rest (Showroom Wall), S1 rest (Radio static, Ghost Car), X, B v2, Z, Y, U, then E4 pacing
table, M1 mobile pass, LC live config, E3 saturation (only after telemetry), F finish (Q3).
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
