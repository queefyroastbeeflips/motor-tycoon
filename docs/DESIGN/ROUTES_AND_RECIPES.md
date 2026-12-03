# Routes: sell, refine, crush, build, restore, upgrade (design v2)
Test values. Every route is validated and paid on the server and logged in Ledger with source and amount.

## 1. SELL (instant cash)
- Scrapyard Sell Pad at the yard office and in town. Drop parts on the pad (or load truck beside it and press Sell all). Server tallies PartInstance values in the pad volume owned by the player.
- Pays 100 percent of value for intact parts. Selling a Rare or better part asks for a confirm tap ("Sell Rare Engine for 190? Needed for 2 recipes.").
- Fast rule: selling is always available and never a trap, it is just rarely the best use of rare parts.

## 2. REFINE (more money from bulk metal, material for building)
- Shredder (new machine, 600 coins): takes parts, returns raw materials by PartDef.yields. Loses rarity and condition (that is why you do not shred Rare parts; the UI warns).
- Existing Sorting Conveyor and Metal Press turn raw into sheets and bundles (+30 percent), bundles feed BUILD and UPGRADE.
- Refine beats selling a COMMON part by about 25 to 40 percent but costs time (machine queue); rare parts lose value if shredded. Example: Common Sedan Hood (value 8) shreds to 1 Steel Sheet + 1 Mixed Scrap (7 raw), presses to about 9; the gain comes from batching 4 sheets into a bundle (26 vs 20).
- Smelter and ingots: later (tier 3), turns bundles into SteelIngot and CopperIngot used by Heavy upgrades and Contracts.

## 3. CAR CRUSHER (the shell is not waste)
- Machine (1,500 coins, tier 1 to 2): tow or push a stripped shell onto the pad, press Crush. Animation 6 seconds, a very satisfying squash, and one physical CUBE drops.
- Cube value by class (stripped shell): Compact 40, Sedan 60, SUV 90, Van 110, Pickup 120, Bus 260, Classic 180, Industrial 150. Cube weight is a fraction of the wreck (about 35 percent) so it hauls well, can be stacked, and can be sold, refined (as steel) or used as a BUILD block (heavy ramp or wall).
- Crushing a shell that still has parts on it is refused ("Strip it first"), to avoid accidental loss.
- Towed whole wrecks (TowService, built) crush for the full class value plus the Dismantle Bay bonus applies to STRIPPING, not crushing.

## 4. BUILD (your base, Lumber Tycoon style)
Pieces are placed on the plot grid (4 studs, exists). Pieces are made at the Workshop (new station) from refined metal and salvaged parts, which gives cars a visible place in the base.
| Piece | Cost | Notes |
|---|---|---|
| Steel Wall (4 studs) | 2 Steel Sheet | rust colour follows the sheets' condition mix |
| Wall corner, Floor tile | 2 Steel Sheet | |
| Roof panel | 1 Steel Bundle | |
| Door frame + DOOR | frame 2 Sheet + 1 salvaged Car Door | the door is a real part from a car, opens and closes; whitelist rules apply (PP) |
| Garage door | 1 Steel Bundle + 1 Hood | big, shows the hood on it |
| Window | 1 Glass part | |
| Ramp | 2 Steel Bundle or 1 Crushed Cube | for stunts |
| Lamp | 1 Headlight (Electrical part) | lights up at night |
| Sign | 1 Steel Sheet | player text through the Roblox text filter, server side |
| Fence | 1 Mixed Scrap bundle | |
| Display shelf | 2 Sheet + 1 Frame | shows 1 Rare+ part or small car |
- Limits: 400 pieces per plot (performance and save size), anchored, collisions simple, no stacking above 24 studs, pieces cannot be placed outside the plot or on roads. Save is { t = pieceId, x, z, y, r } per piece (about 10 bytes), about 4 KB at the cap.
- Recolour: paint panel uses Config/Paint (existing). Condition sets a base rust tint on pieces made from worn parts, cosmetic only.
- Perms: only the owner and whitelisted players can place or remove (PP). Visitors only look.
- Rejoin and server restart rebuild pieces from the save; QA includes a 400 piece plot loading in under 3 seconds on a mid phone.

## 5. RESTORE (cars involved, the big payoff)
- Restoration Bench (new, 2,500 coins, tier 2). One job at a time, a second slot as an upgrade.
- A recipe needs a Frame (from Pickup, Van, Classic or a barn find) plus parts that fit that class: Body panels (Hood, Doors, Trunk or Roof), Engine, Wheel Set, Glass, Seats. Every input must be at least Worn.
- The player stands at the bench and holds the prompt through 5 steps (fit frame, engine, wheels, body, glass); each step takes 8 to 12 seconds and a pass fails if you walk off (nothing is lost, just paused).
- Quality 1 to 5 stars = rounded average of the inputs' rarity and condition scores (see formula). Output is a restored car: a drivable cosmetic variant of the class (recoloured by the paint panel) that can be SOLD to the Showroom, KEPT on a display pad, or DRIVEN in the world (it is a new body on the existing base truck physics, never better than the paid tier vehicle so balance holds).
- Sale price = sum of input base values x 2.2 x quality factor (1 star 0.8, 2 star 1.0, 3 star 1.3, 4 star 1.8, 5 star 2.5). With Common Worn parts a Sedan restores for about 70 x 0.85 x 2.2 x 1.0 = 131 coins from parts worth about 60 sold, so restoring is about double but takes 50 seconds plus finding a Frame; with Epic parts it is 20 times more.
- Anti-exploit: parts are consumed on start and held server side; cancel returns them; a restored car cannot be broken back down for parts.

## 6. UPGRADE (parts as ingredients)
Recipes at the Workshop; money plus parts. Each unlocks gameplay, not just a stat (rule 3 of MASTER_PLAN).
| Item | Cost | Effect |
|---|---|---|
| Winch rope | 5 Steel Sheet | basic winch (WN) |
| Steel cable | 4 Steel Bundle + 1 Good+ Engine | stronger cable |
| Heavy winch | 8 Steel Bundle + 1 Rare Engine | pulls heavy shells and boulders |
| Bigger bed (per truck) | 6 Steel Bundle + 2 Doors | +25 percent bed capacity |
| Torch Mk2 | 3 Copper Bundle + 1 Rare Electrical | one fewer strip step, rare chance +10 percent |
| Magnet crane (yard) | 10 Steel Bundle + 1 Epic Engine | loads and unloads parts and cubes for you |
| Apex Engine (built) | coins + 1 Rare Engine | recipe version replaces the pure coin price |
Existing coin-only shop items stay; rare parts open the premium recipes.

## 7. CONTRACTS and COLLECT
Contracts (built) get a new type: "deliver 3 Good Doors" or "a Mint Engine". Convoys stay. Display shelf and Showroom hold Rare+ parts and restored cars; Codex fills with first-of-each rarity per category; trophies and titles as built.

## 8. The side-by-side route panel
Tap a part (or the Stash) and see: Sell 40, Refine 62 (for this batch), Crush n/a, Needed for: Restore Sedan, Upgrade Winch, Build Door. Updates live from the server's tables. Read-only first (V2-2), actions later.

## 9. Economy checks
Compare coins per minute: strip and sell, strip and refine, tow and crush, restore, contracts, events. Target all within 2x of each other at the same tier (rule 1). Rare/Epic parts are not part of the 2x rule (they are the jackpots).
