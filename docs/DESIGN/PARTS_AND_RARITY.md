# Parts, rarity, condition, wreck classes (design v2, planner 2026-12-03)
All numbers are TEST VALUES to be tuned with tools/balance_sim.py and Ledger data. They live in Config files, never in code.

## 1. Data model
- PartDef (Config/Parts catalog, new file Config/PartCatalog.luau): id, name, category (Body, Glass, Engine, Wheel, Interior, Electrical, Trim, Frame, Scrap), weight, baseValue, tags (for recipes), yields (what shredding gives: { SteelSheet = n, CopperWire = n, MixedScrap = n }), look (mesh/size/colour hints).
- PartInstance (server, one per physical or stored part): uid, defId, rarity (1..5), condition (1..4), sourceId, spawnedAt. Saved form is only { d = defId, r = rarity, c = condition } (about 12 bytes).
- Value of one instance = baseValue x rarityMult x conditionMult. Weight = PartDef.weight (does not change with rarity).
- The existing materials (MixedScrap, SteelSheet, CopperWire, bundles, ChromeTrim, GoldWire, VintageBadge) stay as REFINED materials. Rare finds (ChromeTrim etc) become Trim parts of Rare and above.

## 2. Rarity
| Tier | Colour / glow | Value x | Feel |
|---|---|---|---|
| Common | grey, no glow | 1 | most drops |
| Uncommon | green | 1.8 | a nice surprise each wreck or two |
| Rare | blue, faint glow | 3.5 | one every few minutes |
| Epic | purple, glow + sparkle | 8 | an event, a sound, a shout-out |
| Legendary | gold, beam of light visible far away | 25 | codex entry, trophy, server chime |
Rarity is rolled per part when the wreck is stripped (server only, seeded so a client cannot predict). Mutations (built) shift the odds up one step instead of multiplying loot.

### Roll odds by source tier (percent, Common / Uncommon / Rare / Epic / Legendary)
| Source tier | Where | C | U | R | E | L |
|---|---|---|---|---|---|---|
| A | roadside wrecks, scrap piles, appliances | 80 | 17 | 2.7 | 0.28 | 0.02 |
| B | junkyard rows, depots | 68 | 24 | 6.5 | 1.3 | 0.2 |
| C | industrial yards (trucks, buses) | 55 | 28 | 13 | 3.5 | 0.5 |
| D | barn finds, locked garages | 20 | 35 | 30 | 13 | 2 |
| E | night, storm, ghost, radio, events | 50 | 30 | 15 | 4.5 | 0.5 |
Pity rule (fun, not paid): every 25 strips without Rare or better raises the next Rare chance by 50 percent until one drops. Server counter per player, saved.

## 3. Condition
Rusty 0.6x (30 percent), Worn 0.85x (35), Good 1.0x (25), Mint 1.4x (10). Condition is a roll on strip; weather and wreck age bias it (rain makes Rusty more likely, barn finds shift one step toward Good). Condition decides: sell value, whether a part can be used in RESTORE (needs at least Worn) or a high quality UPGRADE (needs Good), and the look when used in BUILD (rust texture to clean paint).
Expected multipliers: condition 0.8675, rarity at tier A 1.228, B 1.494, C 1.914, D 3.42, E 2.05.

## 4. Wreck classes (the tree species)
Each class = a model look, a strip step count, a part list, a weight, a source tier range, a tow value. Parts per class listed with baseValue (coins).
| Class | Steps | Parts (base value) | Typical base total | Notes |
|---|---|---|---|---|
| Compact | 3 | Hood 6, Door x2 5, Engine 16, WheelSet 8, Glass 4, Scrap 3 | 50 | lightest, beginner |
| Sedan | 4 | Hood 8, Door x2 6, Engine 22, WheelSet 10, Glass 5, Seats 7, Trunk 6 | 70 | the prototype class |
| SUV | 5 | Hood 10, Door x4 6, Engine 30, WheelSet 14, Glass 8, Seats 10, Roof 8 | 114 | needs the trailer soon |
| Van | 5 | Door x3 7, Engine 32, WheelSet 14, Glass 8, Cargo Panels 12, Frame 14 | 115 | big weight |
| Pickup | 5 | Hood 10, Door x2 7, Engine 34, WheelSet 16, Bed Panels 14, Frame 16 | 120 | frames for RESTORE |
| Bus | 7 | Door x2 10, Engine 60, WheelSet x2 20, Glass x2 12, Seats 24, Roof 20, Frame 30 | 238 | tow or crane only |
| Classic | 6 | Chrome Trim 40, Engine 70, Body Panels 50, Interior 40, Badge 80, Frame 40 | 320 | barn and Classic zones, Rare+ floor |
| Industrial | 6 | Motor 50, Steel Plate x4 14, Copper Coil 40, Frame 40 | 190 | Ironworks, heavy |
Wreck expected value (tier A, Sedan) is 75 coins by the odds above, B 91, C 116, D 208, E 125. A strip is about 40 seconds, so roughly 100 coins per minute before hauling, in line with docs/ECONOMY.md.
After the last part drops the SHELL remains (the stump): it can be towed to the Car Crusher (see ROUTES doc) for a cube.

## 5. Where rarity shows
Part colour and glow, a nameplate when carried ("Mint Engine, Rare, 190 coins"), a sound sting per tier, codex entries for first Rare of each category and every Legendary, trophies, and a server-wide gold chime for Legendary (name and part shown, never any private data).

## 6. Barn finds and locked garages (rare trees)
Source tier D. Locked door needs a key (found in other wrecks, bought, or earned by a small puzzle); the garage holds one whole Classic or Pickup with a Rare+ floor and a hidden Frame for RESTORE. One per player per respawn window (long timer) so they stay special. The Buried Tailfin stays the one-of Legendary.

## 7. Telemetry
part_spawned (class, tier, rarity, condition), pity_trigger, rare_found (rarity, category), strip_seconds. Watch for: Rare+ per hour per player outside 1 to 4, Legendary per 10 hours outside 0 to 2.

## 8. Tests
Pure functions in a shared module: rollRarity(tier, pity, rng), rollCondition(weather, rng), partValue(inst). Run 100,000 rolls: observed rates within 5 percent relative of the table; pity never exceeds the table by more than 50 percent; seeded rolls repeat for the same seed.
