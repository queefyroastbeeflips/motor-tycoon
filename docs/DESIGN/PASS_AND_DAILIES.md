# Season pass, daily rewards and long-term pacing (planner, 2026-12-03). DESIGN ONLY, nothing built, nothing sold until the release gates pass and the owner approves each product.

> Replaced in part by DESIGN/ROLLS_AUCTION_PREMIUM.md (owner, 2026-12-04): light pay-to-win, paid rolls and trading are now wanted.
Owner direction: a pass, daily rewards, a special vehicle at the end of the pass, and a free beginner vehicle for buyers. Lumber Tycoon style slow build-up. Everything below is a TEST VALUE.

## Rules that keep it fair (non-negotiable)
1. **Nothing sold makes you earn faster than a free player at the same tier.** Pass vehicles are sidegrades or cosmetic-first: different feel, look, one small quirk, same stat budget as a free vehicle of that tier. No pass-only zones, no pass-only machines, no coin multipliers.
2. **Everything in the pass is earnable by playing** except that pass rewards come on an extra track. The special end vehicle has a free-track path too (see below), so nobody is locked out of the best looking car forever.
3. **Pass XP comes from normal play** (sales, restores, contracts, dailies) with a weekly cap so nobody has to grind 12 hours a day; a normal player finishes in about 8 weeks of casual play.
4. **No random paid items.** If a paid crate is ever added, odds are shown in game and it needs owner approval. Not in v1.
5. **Roblox rules:** pass and any dev product are created by the owner in Creator Hub (I cannot do that). Purchases use MarketplaceService, server grants with a receipt check (ProcessReceipt / UserOwnsGamePassAsync), idempotent and logged in the Ledger. Pricing and the exact store text are owner decisions.
6. **Kill switches:** Flags.Pass, Flags.Dailies; if off, grants stop but owned items stay.

## Season pass ("Season" = about 8 weeks)
- 40 levels. Each level needs a bit more XP (smooth curve, about 60 minutes of play per level at the start, 90 later, with the weekly cap).
- **Two tracks.** Free track: coins, parts crates (guaranteed common-to-rare, shown contents), paint colors, a horn, a plot decoration, a title. Premium track: more of the same plus cosmetics (skins, wheels, trails, a plot sign), a bonus daily slot, and at the end the **Season Vehicle**.
- **Season Vehicle** (level 40, premium): a distinctive car made for that season, balanced as a sidegrade (example: a stylish truck with big storage but slower than the free Heavy Pickup). After the season it goes into the **Vehicle Locker** as a rare **Restore** project (a damaged one found in the farthest zone) so free players can still earn it by playing. It never sells for coins and never trades.
- **Free beginner vehicle with the pass:** the pass includes the **Pass Starter**, a second starter vehicle with a different style (example: a retro pickup) with the same stats as the free Starter Pickup and a cosmetic skin. Not better, just yours. (Owner idea kept; stats equal so it is safe.)
- Unfinished levels carry no refund; a pass is for one season, rewards you claimed stay forever.

## Daily rewards
- **Login streak, 7-day cycle:** coins, a common parts crate, a rarity roll that is shown (Rare guaranteed on day 7), a paint, and on day 7 a bigger crate. Missing a day pauses the streak, it does not reset to zero (never punish a day away).
- **Daily contracts:** three small goals ("sell 5 doors", "tow a wreck", "restore a part"), each pays coins and pass XP. Reroll one per day free.
- **Server-time rule:** the server decides the day (UTC date), stores last claim and streak in DataService, claim is one RemoteEvent with RateLimit and idempotency. No client time.
- **Join-back welcome:** if you were away more than 24 hours, show what your processing finished while you were gone (ties into the processing timers) so returning feels good.

## Long-term pacing (Lumber Tycoon style, slow and big)
Target: a casual player takes about 40 to 60 hours to finish the main ladder; the first hour is quick (tier 1 at about 10 minutes, tier 2 at about 1 hour, tier 3 near 3.7 hours, per the calibration doc).
| Tier | Earned | Rough time | Unlocks |
|---|---|---|---|
| 0 | 0 | start | Westfield, Open Country, Starter Pickup, Sorting Bench |
| 1 | 1,500 | ~10 min | Ironworks, Hatchback/Heavy Pickup, Press |
| 2 | 10,000 | ~1 h | Pine Ridge, Cargo Van, Shredder, Winch kit, first restores |
| 3 | 55,000 | ~3.7 h | Quarry, Docks, Smelter, Flatbed, equipment rental depot |
| 4 | 220,000 | ~12 h | Highlands, heavy trailers, Tow Truck, collector restores |
| 5 | 800,000 | ~30 h | Vault area, legendary chase, prestige projects (full classic restores) |
| 6 | 2,500,000 | ~60 h | endgame builds, season trophies, showpiece garage |
Tiers 4 to 6 and every number from 55,000 up are guesses; the sim only models tiers 1 to 3. Run the extended sim and real play data before building.
- **Sinks that keep money useful at every size:** vehicle and upgrade prices, machine tiers, plot building (400-piece cap), restore costs, equipment (rent or buy), paint and cosmetics, plot size upgrades. Without sinks late coins die.
- **Prestige (later, optional):** a "Collector's Reset" is NOT planned; instead a **Collection Book** (every part, car, rarity found) gives permanent small cosmetic rewards and a display wall in your base.

## Zones (all open, in order, each with its own work)
1 Westfield (starter strips, barn), 2 Open Country (roadside clusters, farm barns), 3 Ironworks (junkyard, big clusters, contracts), 4 Pine Ridge (hazards, hunters' trucks, winch sites), 5 Quarry (industrial wrecks, buried finds with equipment), 6 Docks (shipping crates, buses, classics), 7 Highlands (rarest finds, collector cars, weather events). Each zone has its own activity list in ZONES_AND_PROCESSING.md; farther = rarer = longer trips. Zone unlock = reach the tier, no payment.

## Build items (add to BUILD_QUEUE_V2.md, after Gates 1-3 and V2 core)
- **PS-1 Dailies service** (server day, streak, contracts, idempotent claim, tests).
- **PS-2 Pass service** (XP, levels, claim, free and premium tracks, ownership check, Ledger line, tests).
- **PS-3 Season config + Pass Starter + Season Vehicle** (data only, Flags).
- **PS-4 Pass and daily UI** (mobile first, big buttons, claim animation, never blocks play).
- Acceptance: duplicate claims do nothing, rejoin mid-claim is safe, free player can never receive a premium item, a refund or lost pass removes only future grants, all behind Flags with a kill switch.

## Owner steps (I cannot do these)
Create the game pass (and later any developer product) in Creator Hub, send me the numeric id, and pick prices. Decide the exact free and premium reward list when art exists.
