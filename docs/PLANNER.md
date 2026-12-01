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

## Build queue (in order)
Each item lists the acceptance test the builder should run with the existing dev hooks and real remotes.

### 1. Yard growth (READY, in progress)
Finish what is started. Acceptance: buy extra cells with real remote, grid grows, placed machines stay
valid, rejoin rebuild still works in code review; update PERSISTENCE_SCHEMA.md if the schema changes.

### 2. Contract board (READY, highest priority after yard growth)
Why: gives direction after the tutorial and turns materials into timed goals.
Spec:
- ContractService + a Contract Board prop in town at about (0,0,-55). ProximityPrompt opens a panel.
- Per player, 3 contracts at a time, generated when the profile loads and refilled when one is
  completed or expires. Not saved in v1 (they regenerate on join); save only the count completed
  in data.stats.contractsDone (read with `or 0`, no schema bump needed).
- A contract is { material, qty, reward, expiresAt }. Material pool by tier: tier 0 = MixedScrap,
  SteelSheet, CopperWire; tier 1+ adds SteelBundle, CopperBundle. Quantity ranges so the weight is
  between 40 and 200. reward = ceil(qty * rawValue * mult) with mult 1.3 for small, up to 1.6 for large.
  Expiry 20 minutes.
- Deliver: server removes the materials from the player's INVENTORY (not the truck) and pays; update
  stats.totalEarned and call ProgressionService.check. Reject if short on materials or expired.
- Remotes: ContractState (S->C list), DeliverContract (C->S index). Client panel with big buttons,
  shows time left, grey when you lack the materials.
- Add an objective "first_contract" (+100) after the career goals.
Acceptance: DevGrant materials, deliver through the real remote, check money delta equals the listed
reward, delivering twice fails, an expired contract is refused, a new one appears, tier-0 pool has no
bundles. Check the HUD/panel text on a screenshot.

### 3. Event participation bonus (READY, small)
Spec: SalvageService tells EventService when a player dismantles an object that belongs to the active
event (tag the spawned objects with attribute EventId). At event end, every player who dismantled at
least one gets bonus = 100 * (1 + 0.5 * (participants - 1)), capped at 400, paid with toast
"Event bonus +$X (N players)". Solo play still gets 100.
Acceptance: DevStartEvent within 45s of playtest start, dismantle one crate, force the end by lowering
the duration in a Studio-only hook, confirm the bonus and that a non-participant gets nothing.

### 4. Barn find and restoration (READY, the signature secret)
Why: this is the Lava-Wood style chase. Rare, discoverable, permanent bragging.
Spec:
- 3 candidate hidden spots near the map edge (radius about 280, behind trees or rocks). Each server picks
  one at start and spawns a ruined Barn with a ClassicChassis prop inside. The location is never
  announced. First time a player gets within 15 studs: discoveries["barn_found"] = true, toast and +$250.
- ClassicChassis is a salvage-style object with 3 restoration stages. Each stage asks for materials
  (stage 1: 20 SteelSheet, stage 2: 12 CopperWire + 30 MixedScrap, stage 3: 4 SteelBundle) delivered
  from inventory with a held prompt. It is per player (each player sees their own progress; store
  stage in data.discoveries as "classic_stage_N").
- On completion the player chooses: Sell ($2500) or Display (a decorative restored car on their yard pad,
  sets discoveries["classic_displayed"], purely cosmetic). Only one per player per 24 hours so it stays rare.
Acceptance: DevGrant the materials, run all three stages through the real prompt handler or a dev hook,
verify the payout/Display flag, verify the discovery bonus pays only once, verify the barn spawns at one
of the 3 spots and not in the middle of the yards or mud.

### 5. Adjacency chains (READY, bigger refactor, do after 2-4)
Spec: give every placed machine a stable `uid` (PlacedMachine.uid, schema v4, migrate old saves by
assigning uids). PendingJob gets machineUid. Status labels and lamps then work PER MACHINE (this also
fixes the "two conveyors both show busy" gap). Chain rule: when a job finishes in machine A and a machine B
shares an edge with A and has a recipe whose input is A's output, B automatically starts as many full
batches as the output allows, 20% faster. Show a small arrow between linked machines.
Acceptance: place conveyor next to press, run a conveyor job, confirm the press starts by itself and the
bundle appears sooner than a manual run; move the press away and confirm the chain stops; schema v4
migration keeps old placed machines.

### 6. Garage cosmetics (READY, low priority)
Paint color picker (6 colors) and a license plate with the player's name for every owned truck.
Stored in data.unlocks as paint_<id>. Acceptance: change color through the real remote, respawn from the
garage, color persists in data, no effect on handling.

## Deferred or needs the owner
- Physical bundles (NEEDS OWNER DECISION): Lumber Tycoon's heart is physical logs you drag and load. We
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
