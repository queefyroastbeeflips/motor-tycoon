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

## NEXT UP (planner, 2026-12-01 15:15). Items now have LETTER ids so numbers can never clash again.
Order: T (tools and Miller's Hardware) -> C (rare materials and Codex) -> G (garage cosmetics) -> W (weather)
-> N (night wrecks) -> B (physical bundles, design note first). A (adjacency) is DONE.
Builder: the HANDOFF said "next: item 6 garage cosmetics" from the old numbering. Do T first, it is the
quick win (two items already sell in the shop and do nothing).
Planner review of A: good. Notes: (1) a chain eats the finished output right away, so a player who wanted to
sell raw sheets gets bundles instead; fine, it is the point, but show the Chain toast (done). (2) please
test three machines in a row and yard expansion with links when convenient. (3) cap chained speedup so
it never stacks with a future tool bonus beyond 50% total.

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

### T. Tools and Miller's Hardware (READY, quick win, do this first)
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

### C. Rare materials and the Salvage Codex (READY, the collection hook)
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

### G. Garage cosmetics (READY, low priority)
Paint color picker (6 colors) and a license plate with the player's name for every owned truck.
Stored in data.unlocks as paint_<id>. Acceptance: change color through the real remote, respawn from the
garage, color persists in data, no effect on handling.

### W. Weather (READY)
Spec: WeatherService with states Clear (70%), Rain (25%), Storm (5%), changing every 6-10 minutes,
published as Workspace attribute Weather. Rain: mud patches grow 25% (MudService scales the slabs and the
speed zone together), light rain particles on the client, slightly dimmer Lighting. Storm: mud +50% and the
Cargo Spill/Pileup duration is not affected. Never remove loot. HUD shows a small weather icon text.
Acceptance: force each state with a Studio hook, check mud factor, check the patch visual size matches the
speed zone, check the state returns to Clear.

### N. Night wrecks (READY after W and C)
Spec: while Lighting.ClockTime is between 20 and 5, one Night Wreck (glowing, cyan neon trim) spawns at a
random wreck spot; it despawns at dawn. Loot like a Car Wreck plus double rare-material chances.
Acceptance: set ClockTime in Studio, confirm spawn, confirm despawn at 5, confirm rare chance doubled.

### B. Physical bundles (OWNER SAID YES, 2026-12-01; do after T, C, G, W, needs a design note first)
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

## Balance guardrails (planner rules)
- Money per minute should not exceed about 3x the pace of the previous tier at any tier.
- Anything that pays a bonus must be capped per hour or per event.
- New content must not remove the need to haul: heavy loot stays heavy.
