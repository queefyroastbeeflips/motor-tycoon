# Research notes for MOTOR TYCOON (planner, 2026-12-01)

Source: a deep research pass (Lumber Tycoon 2 wiki, Roblox Creator Hub docs, DevForum, game wikis and press).
Wiki and tracker numbers are community-reported, not official. Non-Roblox games (Satisfactory, Death Stranding,
Tarkov, Subnautica) were used only as design analogies.

## Rules (short version, builders read this)
1. Rarity is made by CONDITIONS and hard-to-get keys (weather, night, tools, timing), not by big numbers.
2. All rare rolls, values and spawns happen on the server. Clients never report weights or values.
3. No trading, no tradeable rares until session locking, server item ids and a trade log exist.
4. Monetization is cosmetic and convenience only. Never gate core machines or content behind passes.
5. First sale in 3 minutes, a joyful moment on the first sale (Roblox ranks first-play bounce).
6. Every finished step gets a small reward (ding, particles, tally).
7. A weekly rhythm (event or content) beats rare big drops.

## What made Lumber Tycoon 2 last
- Physical everything (logs are parts you cut, carry, load, drive); processing raises value and shrinks size.
- Biome rarities (lava wood in the volcano, frost wood on the peak): where you explore decides what you get.
- Spook/Sinister Wood: Halloween-only; a 1 in 100 chance a Spook tree becomes Sinister and can grow anywhere.
  Players invented false "hot spot" theories: rarity alone creates folklore.
- Phantom Wood: multi-key secret (very expensive item, an axe craftable only on Halloween, a paid bridge,
  damage if you stay too long, one tree regrows per 5 days per server, highest price).
- Teased arcs: a weekly poster changing until "END TIMES ARE NEAR", a mysterious black box before a big update.
- Logic update (wires and automation), controller support early, mobile in 2020.
## What hurt it
- Duplication ("most pervasive exploit"), worst with rare woods and axes, plus trading and save-timing bugs.
- A four-year content drought (2018 to 2022), then the "Great Patch", exploit panels thriving, a clone (Woodmill Inc).
- Lesson: it was not trading itself but trading on top of a client-trusting save system.

## Other games, ideas worth taking
- Car Crushers 2: a salvage-volume currency ("parts") that unlocks things; one-per-server spectacle; removed its
  wipe rebirth (Tokens) for Mastery; locked rows behind gamepasses (avoid).
- Grow a Garden: weekly updates plus a weekly live "admin abuse" event that makes people show up.
- Fisch: conditions (weather, time, season, bait) gate a bestiary; mutations; appraiser NPC re-roll.
- A Dusty Trip: scavenge, rebuild a car, push across a desert with landmarks at fixed distances; co-op.
- PowerWash Simulator: "DINGs" are foundational, high-contrast before/after, cut fiddly bits, never undo progress.
- Car Mechanic Simulator: barn finds and junkyard as modules; daily junkyard vehicles; a barn must feel special.
- Stardew Valley museum: milestone rewards and a physical display; Animal Crossing added rewards after complaints.

## Roblox engineering facts
- Discovery signals: play-through, first-play bounce (<60 s, 61-180 s), play days, playtime (cap 60 min per day),
  co-play days. A custom thumbnail is required for home recommendations.
- Network ownership: set the driver as owner from the VehicleSeat, reset to Auto on exit; Roblox does not verify
  physics, so validate on the server; cargo should share the vehicle owner.
- Streaming: Atomic for machines and wrecks, Persistent sparingly. Anchor what does not need physics, use box
  collision for small debris, turn off CanTouch and CanQuery on decor. Resting assemblies sleep.
- Input Action System with keyboard, touch and gamepad bindings; most sessions are mobile.
- Purchases: grant only in ProcessReceipt, dedupe by PurchaseId. Paid random items must show odds totalling 100 percent.
- Session locking is mandatory to prevent dupes (ProfileStore is the maintained module). We use our own
  DataService with session locking; re-check it on a published test place before trading ever ships.

## Secret ideas (ten)
1 Ghost Car (stormy nights, one Ghost wreck, Spectral Chrome). 2 Secret mechanic "Old Bolt" (appears if you honk
three times at a sign; restores one mutated part a day). 3 Buried Cadillac (rain hides it, metal detector finds
it). 4 Treasure-map glovebox (four pieces from four regions lead to a rotating container). 5 Vault at the Scrap
Exchange (code digits on four plates, each visible in one weather). 6 Crusher Pit (toll bridge, seasonal torch,
one Black Iron Hauler regrows per 5 days). 7 Radio static numbers (coordinates at 3:00 on a dead frequency).
8 The barn that is not there (a blank map square; only a restored classic reveals it; Founder's paint).
9 Meteor wreck (server-wide rumble, first convoy to press the alloy gets a Codex page; shared badge).
10 The developer's lost truck at the lake bottom (needs the winch and two players; keychain cosmetic and a note).
Design rules: ambiguous visible clue, server rolls, cosmetic or Codex-only first-find rewards, some secrets need
two players, keep solutions server-side (datamining happens).

## Open owner questions (planner defaults in brackets)
Tradeable rares at all [no]; Server Authority vs manual validation [manual validation, load test later];
monetization scope [cosmetic and convenience]; weekly capacity and event slot [Saturday 2 pm Central];
target find rates [one top-tier find per 10 to 20 hours]; restored classics trophy vs drivable vs sellable
[display and sell, drivable later]; do seasonal secrets return [yes, yearly]; server size [decide after the V load test].

## Key sources
- https://lumber-tycoon-2.fandom.com/wiki/Duplication
- https://lumber-tycoon-2.fandom.com/wiki/Great_Patch_of_2022
- https://lumber-tycoon-2.fandom.com/wiki/Sinister_Wood
- https://lumber-tycoon-2-8.fandom.com/wiki/Phantom_Wood
- https://car-crushers-2.fandom.com/wiki/Tokens
- https://noisypixel.net/powerwash-simulator-interview-futurlab-dlc-sequel/
- https://stardewvalleywiki.com/Museum
- https://create.roblox.com/docs/discovery
- https://create.roblox.com/docs/production/game-design/onboarding
- https://create.roblox.com/docs/physics/network-ownership
- https://create.roblox.com/docs/workspace/streaming
- https://create.roblox.com/docs/performance-optimization/improve
- https://create.roblox.com/docs/production/monetization/paid-random-items
- https://devforum.roblox.com/t/profilestore-save-your-player-data-easy-datastore-module/3190543
