# Progression and pacing (design v2)
Anchored on the existing tiers (Config/Progression: tier 1 at 1,500 earned, tier 2 at 10,000, tier 3 at 40,000) and the existing shop prices (Utility Trailer 350, Heavy Pickup 1,800, Offroad 3,200, Tow Truck 4,500, Flatbed 7,000, Mud Crawler 9,500, Forklift 5,200; machines Conveyor 400, Press 900, Dismantle Bay 1,500). Targets from tools/balance_sim.py: tier 2 near 1 hour, tier 3 near 3.7 hours. Not playtested.

## Minute by minute (first session)
| Time | What the player does | New thing they learn | Money feel |
|---|---|---|---|
| 0 to 3 | strip a Compact on the road, carry parts to a pad | strip, carry, sell | first sale within 3 min (goal 5) |
| 3 to 8 | strip 3 to 4 more, find a green part | rarity glow | about 300 coins |
| 8 to 12 | buy Hand Cart and Utility Trailer | load many parts | trailer shopping |
| 12 to 20 | junkyard rows, first blue part, first contract | choices: sell or hold | about 1,100 |
| 20 to 30 | Sorting Conveyor, Metal Press, first refine batch | refine beats sell for bulk | steady |
| 30 to 45 | Crusher, Tow Truck, first tow home | the shell is not waste | big job feeling |
| 45 to 60 | Dismantle Bay, tier 2 arrives | whole wreck jobs | trophy and title |

## Tier unlocks (what each tier opens, gameplay not only stats)
- Tier 0: roadside, Compact and Sedan wrecks, Sell Pad, torch.
- Tier 1 (1,500): junkyard rows (source B), SUV, Hand Cart and Trailer, Conveyor and Press, Crusher, Workshop (basic BUILD).
- Tier 2 (10,000): industrial yards (C), Van, Pickup, Bus, Tow Truck and Dismantle Bay, Winch rope and Dispatch, Restoration Bench, Shredder, night and storm events (E).
- Tier 3 (40,000): barn finds and locked garages (D), Classic, Industrial class, Smelter and ingots, Heavy winch and Magnet crane, Mud Crawler, restored cars and the Showroom pad, Weekly leaderboard.
Magnate title stays at tier 3.

## What keeps hour 2 to 10 interesting
- Collections: first-of-rarity per category, full set per class, Legendary hunt.
- Base goals: a 400 piece plot, themed builds, ramps, a display wall of Rare parts.
- Restoration quest chain: restore each class once, a Hall of cars.
- World goals: Pathfinder (open every shortcut via winch), Mudlark titles, Recovery log.
- Events and convoys: contested spawns, shared bonuses.
- Weekly changes: a "Wreck of the Week" bonus class and a haul board; no pay-to-win.

## Money sinks (so money always matters)
Tools and trucks, machine prices that rise by 25 percent per copy (Pricing built), building pieces and paint, repairs after a hard crash (small, capped), winch cable replacements, yard expansions, cosmetic finish packs. Rare parts are the real currency of the upper tiers, not coins.

## Pacing checks (run with balance_sim and Ledger)
1. First sale under 5 minutes, first purchase under 8.
2. Coins per minute of strip-and-sell vs refine vs crush vs restore vs contracts vs events within 2x at the same tier.
3. Rare finds per hour 1 to 4, Epic per 3 hours 0 to 2, Legendary per 10 hours 0 to 2 (pity helps the unlucky, never a paid roll).
4. No dead end: at any money level a player can earn without a purchase they cannot afford.
5. No tier 3 before about 3 hours of play.
6. Robux stays off until the soft launch gates (docs/MAP_BALANCE_AND_ROBUX.md); only cosmetics or convenience, never random.
