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


# Research pass 2 (2026-12-01): economy, launch, discovery, UX, anti-exploit, live ops
Source labels: official Roblox docs and announcements are reliable; fan wikis and forums are opinion.

## Headline
Roblox's June 2026 discovery change ranks games on 28-day retention (day 1, 2 to 7, 8 to 28), first-play bounce and
play-through, co-play and spend. A custom 16:9 thumbnail is required for Home recommendations (since 2026-10-19).
So: a strong first ten minutes, no data loss, no runaway money. Integrity beats marketing.

## Economy
- Idle game cost curves use 1.07 to 1.15 per owned (Clicker Heroes 1.07, Cookie Clicker 1.15). Cost outruns output
  on purpose. Idle Idol used one global cost-increase parameter to retune 40 upgrades at once.
- MOTOR TYCOON: repeatable upgrades base x 1.15^level capped at 20 to 25 levels; discrete tiers 1.35 to 1.5x; every
  tier should change gameplay. One soft currency, cash, earned only by play. Sell cosmetics and convenience, never cash.
- Sinks: fuel, repairs, processing fees, contract deposits, land, repaints. Diminishing sell price on floods. No
  offline cash at launch.
- Real cases: Pet Simulator X added a daily cap on its Diamond Mine and removed bank interest; PS X bank dupes were
  wiped and monitoring added after the damage; Adopt Me removed duped items from clear exploiters; Grow a Garden disabled
  pet gifting during a dupe. Playbook: cap the faucet, kill-switch the feature, wipe offenders, add monitoring. Build
  monitoring FIRST. Our crates and bundles are the loose-item dupe surface.
- Telemetry (official): AnalyticsService LogEconomyEvent, LogFunnelStepEvent, LogCustomEvent, LogProgressionEvent;
  limits 120 + 20 x CCU requests per minute, 10 economy resource types, 20 transaction types, 100 item SKUs, 10 funnels
  x 100 steps, 100 custom event names. Charts take about 24 h. Roblox dashboards have no alerts, so own flags are needed.

## Launch and testing
- Maturity and Compliance questionnaire is mandatory (unrated experiences are unplayable for others). Paid random items
  need odds, PolicyService gating and declaration; earned randomness is fine. Launch with no paid randomness.
- Studio Server and Clients runs up to 8 simulated clients (local test players have negative UserIds, do not save them).
  Use a separate test experience for beta builds; DataStores are per experience. Never test migrations on prod names.
- DataStore limits per minute: reads 300 + 40 x CCU, writes 300 + 20 x CCU; UpdateAsync uses both. Session lock inside
  UpdateAsync. Retries 1, 2, 4, 8 s. Do not save over a failed load. Use data store versioning for rollback.
- Soft launch 2 weeks. Gates: zero unexplained wallet jumps, save_failed under 0.1 percent of sessions, onboarding
  funnel above 60 percent through first sale.

## Discovery
- Thumbnails 16:9 1920x1080, 2 to 5 active thumbnails for personalization, icon 512x512 and readable at 150 px.
  Do not mislead, bounce hurts. Ads cost roughly 7 to 11 USD per 1000 plays on average; developer results vary
  widely; run only after retention is healthy, 5 to 7 USD a day for 7 to 10 days.
- Co-play is a signal: convoy contracts, join friend, cosmetic invite rewards, group perk.

## Mobile and UX
- 44 px targets (56 for key), 8 px spacing, keep the bottom 25 percent free, ScreenInsets CoreUISafeInsets, bind
  actions through ContextActionService for keyboard, touch and gamepad. Chase camera that lags and widens with speed,
  a reverse assist for trailers. GuiService PreferredTextSize, PreferredTransparency, ReducedMotionEnabled are readable.
- Perf budgets (community expert, validate yourself): under 500k triangles in scene, under 500 draw calls, under 1.3 GB
  client memory for 2 GB phones. Official example: under 1000 draw calls and 1M triangles on a baseline device.

## Anti-exploit
- Official: exploiters can fire remotes with arbitrary arguments at any rate, fire prompts at any range, take ownership
  of nearby unanchored parts. Threat model every feature at 1000 uses per second.
- Defenses: token bucket per remote, intent-only remotes (server computes value), consumed ids for cargo and crates,
  velocity checks (flat speed, ignore vertical), valuables anchored or server owned until validated pickup, idempotent
  ProcessReceipt by PurchaseId, kill switch for trading, ring buffer log, Players:BanAsync with escalating durations,
  high confidence rules only auto-action, otherwise quarantine and review.

## Live ops
One small data-driven rotation per week (under 2 hours), a content drop every 2 weeks, a bigger update every 4 to 6
weeks, fixed update time, patch notes with an Economy section, cosmetic seasonal items only, one no-release week per
6 to 8. Full 8 week calendar in docs/LAUNCH.md.

## Research 3 (planner, 2026-12-02): discovery, onboarding, re-entry
Sources: create.roblox.com onboarding and recommended-strategies pages (2026), about.roblox.com newsroom 2026/06 (Recommended For You moves from 7 to 28 day retention windows: day 1, days 2-7, days 8-28), devforum Weekly Recap Dec 8-12 2025 (Experience Betas, Off-Platform Featuring Program), pocketgamer.biz RDC 2026 (rankings adjusting for younger players preferring short games and older players deeper ones; testing rankings on new players a game brings), GameAnalytics 2025 Roblox Benchmark Report (core user sessions per day up 33 percent, driven by re-entry design, offline or idle progression and the algorithm favoring friend co-play; spend is top-heavy, 7-day spend feeds recommendations), gamesbeat on Roblox analytics, A/B testing and live-ops tools (live values without a server restart, player segments).
Takeaways for Motor Tycoon:
1. Experience Betas: test with a select audience without appearing in Home Recommendations. Use this for the soft launch instead of a public listing with ads (LAUNCH.md updated).
2. Retention is judged over 28 days in three windows, so the game needs a reason to come back on day 2 to 7 and again on days 8 to 28: daily streak (built), weekly Saturday rotation (built), seasonal pass (later), Codex and secrets (built), goals tied to the map chapters.
3. Re-entry and idle progression drive session cadence. Never pay cash while offline (anti-exploit), but machines can finish queued work while you are away. Item OF below.
4. Friend co-play is favored by the algorithm. Item FR below: a small bonus for playing with friends, capped, no spending.
5. First 90 seconds: one visible achievable goal in the world, not a quest log (the tutorial goals already do this; verify in QA steps 1 and 2).
6. Events and Updates in the Creator Hub feed off-platform placements: post each Saturday update there (owner action, free).
7. Roblox now ships live-value and A/B test tools. Before building our own LC (live config), check whether the platform tool covers it; if it does, use it and drop LC.
Not worth chasing: celebrity brand worlds, steal-and-defend or brainrot trends (a different audience; do not copy).
