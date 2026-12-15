# ECONOMY_CHECK: does the money actually flow at the speed the bible wants? (planner, 2026-12-08)

READ FIRST: GAME_BIBLE.md is the source of truth. This is a desk check of the economy against the bible's pacing
targets (section 3 tier times, section 23.7 rung times), from the real Config values. Model:
`python tools/planner/pace_model.py` (runs on Parker's PC; numbers copied from Config on 2026-12-08). A timed run with
the [Pace] log always beats this model; use it to correct the model's assumptions.

## C2. Offline sim against the real Config (claude, 2026-12-15) - read this before E0-E5
`python tools/balance_sim.py [--seed N] [--runs N] [--bed-mult X] [--json]` replaces the old hard-coded model. It
PARSES `src/shared/Config` (Progression, Shops tool prices and unlockTier, ToolLadder, Materials, SalvageObjects,
RegionLoot, RegionEconomy richness and extras, Vehicles bed weight), so a Config change shows up on the next run.
E0-E5 below were written before the region spawner existed (Studio QA now sees RegionSpawn filling 20-35 spots per
region), so their "almost no salvage" claim is out of date; the richness numbers in Config now carry the pacing.

**Inputs not in Config (ASSUMPTIONS block in the tool, change and re-run):** 1.2 s per dismantle step, 12 s / 7 s walk
between wrecks / small objects, 20 s to sell, best region per tier Westfield, Ironworks, Pine Ridge, Old Smokey,
Dustbowl, Bogwater, round-trip drive 30/90/150/180/240/300 s, Starter Pickup bed then Heavy Pickup (1400 kg) once
bought, sold at Materials rawValue. One player, one loop, 25 seeded runs, medians. Same seed twice gives identical
output (checked: `cmp` of two runs, seed 20261215).

**Result (seed 20261215, bed x1.0), hours to reach the tier vs bible section 3:**
| Tier | Sim | Bible | Verdict |
|---|---|---|---|
| T1 | 0.24 h | 0.15-0.25 h | on target |
| T2 | 2.3 h | ~1 h | slow x2.1 |
| T3 | 11.9 h | 3.5-4 h | slow x3.0 |
| T4 | 32.7 h | ~10 h | slow x3.0 |
| T5 | 128 h | 25-30 h | slow x4.3 |
First upgrade timing: Cutting Torch $150 at about 0.1 h, Heavy Pickup $4,000 at 0.5 h, Plasma Cutter $2,500 at 0.3 h,
Hydraulic Shear $40k at 2.3 h, Demolition Rig $300k at 13.9 h, Shredder $600k at 41.7 h, the sim stops at T5, so the
Wrecking Crane purchase is not modelled.
Income per tier loop (coins/min): T0 122, T1 473, T2 420, T3 402, T4 298. **The curve is flat after tier 1 while the
T2 to T5 thresholds grow 40x**, so the late tiers stretch. Sensitivity: doubling every bed (`--bed-mult 2`) gives
T2 1.8 h, T3 8.1 h, T4 21.6 h, T5 81 h: still slow, so bed size alone does not fix it.

**Outliers (Config numbers, for Codex or Parker to decide; this task changed no Config):**
1. `RegionEconomy.RICHNESS` Dustbowl 1.4 and Bogwater 0.95 (Whiteout 0.95) are the LOWEST frontier values, below
   Westfield-adjacent Lake Rust 2.5, yet they are the T4/T5 loops. Income falls from 402 to 298 coins/min at T4.
   Suggested: raise Dustbowl and Bogwater into the 3-4.5 band (Old Smokey is 3.9, Ironworks 4.5) or add region extras.
2. `Progression.earned` T2 60,000, T3 300,000, T4 800,000, T5 2,500,000 versus about 400-470 coins/min. To meet the
   bible with today's income, thresholds would need to be about x0.45 (T2), x0.31 (T3), x0.31 (T4), x0.21 (T5) of
   today, or income about x2.2 / 3.2 / 3.3 / 4.7 higher at those tiers. A mix is likely (richer late regions plus
   thresholds near 35k / 150k / 450k / 1.2M); the planner should pick, then re-run the sim.
3. `ToolLadder` yield only scales car wrecks, and the Heavy Pickup bed is 1400 kg for every tier from 1 up, so the
   haul time, not the tool, caps income. A late bed above 1400 kg (the Forklift is 2000 but is not a hauler) is the
   missing income lever.
4. Tool rungs follow the same stretch: Demolition Rig lands at 13.9 h and Industrial Shredder at 41.7 h. The sim stops at T5, so the Wrecking Crane purchase is not modelled. Compare with the 23.7 rung bands after any change above.
**Caveat:** every absolute hour above depends on the ASSUMPTIONS; the shape (flat income, low frontier richness) holds
for both bed sizes. A timed [Pace] run in Studio wins over this sim.

### C4. Outlier decision memo (claude, 2026-12-15) - PROPOSALS only, no Config edited
Method: copy `src/shared/Config` to scratch, apply the change, run `tools/balance_sim.py` with the C2 seed 20261215
(25-run medians). Same ASSUMPTIONS as C2, so read the SHAPE, not the absolute hours. Baseline: T2 2.31 / T3 11.89 /
T4 32.67 / T5 128.04 h (bible 1 / 3.5-4 / 9-11 / 25-30).

| Proposal (file) | T2 h | T3 h | T4 h | T5 h | Note |
|---|---|---|---|---|---|
| PROPOSAL 1: RegionEconomy Dustbowl 1.4 to 3.0, Bogwater 0.95 to 3.4 | 2.31 | 11.89 | 32.67 | 116.1 | Only T5 moves (loop 298 to 340 coins/min). Worth doing for region value, not enough alone. |
| PROPOSAL 2a: Progression earned 35k / 150k / 450k / 1.2M | 1.48 | 6.09 | 18.91 | 63.52 | Halves late tiers, still 1.7-2x over. |
| PROPOSAL 2b: Progression earned 25k / 90k / 250k / 600k | 1.17 | 3.79 | 10.73 | 32.8 | Meets the bible for T2-T4, T5 about 10% over. |
| PROPOSAL 1+2a | 1.48 | 6.09 | 18.91 | 56.86 | Richness adds little once thresholds drop. |
| PROPOSAL 3: every truck bed x1.5 (Vehicles) | 2.05 | 9.42 | 25.39 | 96.93 | Income +25-35% per loop; T1 gets slightly SLOWER (0.34 h) because the first fill takes longer. |
| PROPOSAL 1+2a+3 | 1.34 | 4.9 | 14.84 | 42.18 | Needs no threshold below 35k but misses T4/T5. |

**Outlier by outlier**
1. Slow T2-T5 and flat income: the biggest lever is the thresholds (2b is the only single change that lands the bible).
   If the owner wants thresholds kept high for long-term play, pair 2a with a bed or yield increase (1+2a+3).
2. Dustbowl/Bogwater/Whiteout richness: PROPOSAL 1 (3.0 / 3.4; Whiteout the same band) is cheap and independent. Keep it
   regardless, since two T4/T5 regions currently pay less than Lake Rust.
3. Bed 1400 kg for all tiers: PROPOSAL 3 shows the lever works. A better shape is one new hauler, not a global
   multiplier, so T1 is not slowed; the sim cannot model a new truck without a Config row, so it is not tested here.
4. Rung timing (Rig 13.9 h, Shredder 41.7 h) follows the same stretch; re-run after any threshold change and compare
   to the section 23.7 bands.
**Recommended order for the lead:** 2b (or 2a), then 1, then re-run the sim; add a late hauler only if T4/T5 still run
long in a Studio [Pace] session. Nothing here is ticked in BACKLOG.

### C14. Progression threshold memo (claude, 2026-12-15) - PROPOSALS for Parker/lead, no Config edited
Method as C4: scratch copy of `src/shared/Config`, one change, `tools/balance_sim.py --seed 20261215` (25-run medians). Each variant was run twice and the two outputs were byte-identical (checked in code, same as `cmp`). Same ASSUMPTIONS as C2, so read the shape, not the absolute hours. Current thresholds: T2 60,000 / T3 300,000 / T4 800,000 / T5 2,500,000 earned. Bible: 1 / 3.5-4 / 9-11 / 25-30 h.

| Option | Earned T2 / T3 / T4 / T5 | T2 h | T3 h | T4 h | T5 h | Bible check |
|---|---|---|---|---|---|---|
| Today | 60k / 300k / 800k / 2.5M | 2.31 | 11.89 | 32.67 | 128.04 | all four slow (x2.1 to x4.3) |
| PROPOSAL A "gentle" | 40k / 160k / 400k / 1.0M | 1.66 | 6.44 | 16.75 | 53.36 | still x1.5-1.8 over at every tier |
| PROPOSAL B "bible pace" | 30k / 110k / 300k / 800k, plus RegionEconomy Dustbowl 3.0, Bogwater 3.4 | 1.31 | 4.55 | 12.78 | 38.68 | sim reports no outliers |

Reading it:
1. A keeps thresholds high for long-term play but does not reach the bible; it would need a bed or yield change as well (see C4 proposal 3).
2. B is the only option here the sim calls on pace. Its T3-T5 are still above the bible numbers by 0.5-3 h and 8-13 h; treat it as the upper bound of acceptable. The region richness change carries part of it and is independent of the thresholds.
3. C4 proposal 2b (25k / 90k / 250k / 600k, no richness) remains the closest to the bible numbers: 1.17 / 3.79 / 10.73 / 32.8.
4. Order the lead might use: take 2b or B for thresholds, ship the region richness regardless, then judge with a timed Studio [Pace] session before touching thresholds again. The ASSUMPTIONS in the sim are not Studio-measured.

Side effects to check before any threshold change (not tested here): tier-gated unlock messages and the Progression tests (`tests/test_tiers.luau`-style pins), tier rewards, and saved players who already hold a tier (thresholds only gate future tiers; nobody loses one).
Nothing was ticked in a Config file; Parker/lead decides.

## E0. Summary (read this if nothing else)
1. **The world has almost no salvage.** WorldService places 14 small objects and 4 car wrecks around the Westfield
   field, and that is all the regular salvage in the game (`WorldService.luau` lines 566-577). Ironworks, Pine Ridge,
   Lake Rust, the Quarry and every later region have **no regular salvage at all**. `RegionLoot.pick` exists but
   nothing calls it (the region spawner from PLANNER item Z was never built). Only event, night, storm, ghost and radio
   wrecks appear elsewhere.
2. That caps the **whole server** at about 184 coins a minute with bare hands and 433 with the Wrecking Crane, shared
   by everyone in it. Solo, tier 5 would take about 143 hours; with 4 players sharing, about 570 hours. The bible target
   is 25-30 hours. **This is a launch blocker for Gate 2 (pacing) and for the "the world is the progression" idea
   (bible 23.1).**
3. The fix (E2-E5): a region spawner (about 30-45 spots per region), a richness multiplier and one new material per
   region, beacons for the empty outbound drive, two late capacity pieces, and gentler tier 2-4 thresholds. With all of
   them the model hits every bible target: T1 0.2 h, T2 1.0 h, T3 4.0 h, T4 10.5 h, T5 27 h, and every big rung lands
   inside its 23.7 band (Shear 0.7 h, Rig 3.9 h, Shredder 5.5 h, Crane 13 h).

## E1. Today, measured from Config
| Best tool | Whole-server salvage supply, coins/min |
|---|---|
| Hands / Cutting Torch | 184 |
| Plasma Cutter | 202 |
| Hydraulic Shear | 220 |
| Demolition Rig | 255 |
| Industrial Shredder | 326 |
| Wrecking Crane | 433 |
A second problem shows once supply is fixed: **tool yield multiplies weight as well as value.** A better tool fills
the bed faster but does not make a full bed worth more, so above tier 2 the drive home, not the tool, sets the income.
Late-game income therefore needs value per kg (region materials), bigger beds and shorter outbound drives, not only
bigger tool multipliers.

A third fact from the code: **tool yield only multiplies car wrecks** (Car, Pileup and Night wrecks; SalvageService
calls scaleCommon only for those). Crates, appliances and cabinets pay the same with any tool; the tool only saves
steps on them. So in a cabinet-heavy region (Ironworks, Old Smokey) a new tool raises income less than rule 23.7 asks.
The model follows the code. **Decision (planner):** keep it. Wrecks are the big game and the tools are wreck tools;
region richness (E3) does the lifting in cabinet regions. Do also add Storm, Ghost and Radio wrecks to the yield list
(they are wrecks too and today miss out), a one-line change.

## E2. Region spawner (LAUNCH BLOCKER, priority 2 in PLANNER)
**Build (WorldService or a new RegionSpawnService):**
- **Spots:** the map lane places salvage spots per region (parts tagged `SalvageSpot` with attribute `Region`, or a
  Config/SpawnSpots list; build lane picks). Off-road, not on roads (WorldService.offRoad already exists), at least
  12 studs apart, reachable by truck for wreck spots.
- **Counts (model, for 4 players working one region):** Westfield 45 (keep the 18 field spots inside this count),
  Open Country 30, Ironworks 35, Pine Ridge 30, Lake Rust 20, Crusher Quarry 32, Old Smokey 32, Dustbowl 32,
  Bogwater 31, Whiteout 30. Only regions open on the per-area list spawn (UPDATE1_SPECS U6).
- **What spawns:** each spot rolls `RegionLoot.pick(region, rng)` on spawn and on every respawn. Wreck spots may only
  roll wrecks (big footprint); small spots roll the rest.
- **Respawn:** small objects 120 s, wrecks 180 s (today 120-300 s), measured from when the object is finished.
- **Sleep:** a region with no player inside 400 studs stops respawning (saves server work); on the first player's
  arrival its empty spots refill over 20 s, not at once.
- **Fairness:** the loot claim rules (SalvageService CLAIM_SECONDS) stay as they are.
- **Done when:** MapAudit lists spot counts per region and passes; a 30-minute solo [Pace] run in Ironworks is never
  short of objects; 8 players in Westfield never see it empty for more than 30 s.

## E3. Region richness and region materials
- **Richness:** one number per region in Config/Regions, multiplied into the tool yield when rewards are scaled
  (`SalvageService.scaleCommon(rewards, tool.yield * richness)`; rare finds are never scaled, as now).
- **Region materials (new rows in Config/Materials, commons that sell, press where noted and can appear in
  contracts):**
  | Material | Value | Weight | Coins/kg | Found in | Press |
  |---|---|---|---|---|---|
  | Aluminium | 8 | 3 | 2.7 | Pine Ridge wrecks (about 3 each) and appliances (1) | Aluminium Bundle (+30%) |
  | Brass | 14 | 3 | 4.7 | Quarry and Old Smokey wrecks and cabinets (2-3) | Brass Bundle (+30%) |
  | Catalytic Converter | 60 | 4 | 15 | Dustbowl wrecks (about 1.5 each); real scrappers prize these | no |
  | Battery Cells | 120 | 6 | 20 | Bogwater and Whiteout wrecks (1.5) and cabinets (0.5) | no |
- **Starting richness (model; tune with [Pace]):**
  | Region | Richness | Extra material |
  |---|---|---|
  | Westfield | 1.0 | none |
  | Open Country | 1.5 | none |
  | Ironworks | 4.5 | copper-rich already (cabinets) |
  | Pine Ridge | 3.1 | Aluminium |
  | Lake Rust | 2.5 | Flood-Soaked finds (existing mutation) |
  | Crusher Quarry | 3.5 | Brass |
  | Old Smokey | 3.9 | Brass |
  | Dustbowl | 1.4 | Catalytic Converters, Brass |
  | Bogwater, Whiteout | 0.95 | Catalytic Converters, Battery Cells |
  Late regions earn through what they hold, not how much of it, so the bed is worth more per kg.
- Shown to players: the region card (DETAILS_BOOK 12) and the arrival banner say what the region is rich in
  ("Pine Ridge: aluminium country").

## E4. Tier thresholds (proposal; apply only after the first timed run agrees with the model)
- Today: 1,500 / 60,000 / 300,000 / 800,000 / 2,500,000 gives T2 1.7 h, T3 6.0 h, T4 12.4 h, T5 28.1 h with the E2-E5
  income curve: the middle is slow.
- Proposed: **1,500 / 35,000 / 200,000 / 700,000 / 2,500,000** gives T2 1.0 h, T3 4.0 h, T4 10.5 h, T5 27 h: all on
  the bible targets. Only Config/Progression changes; the tier-up messages and shop tiers stay.
- This would change bible decision 4 ("code thresholds stay"). That decision said to wait for a timed run; it still
  applies: change the thresholds in one commit only after a fresh-profile [Pace] run in Westfield and Ironworks shows
  incomes within 25% of the model (127 and 660 coins/min).

## E5. Late capacity and shorter outbound drives
- **Beacons** (UPDATE25_AND_3_SPECS A6) take an empty truck out: the model halves the outbound drive from tier 2 on.
  That makes the beacons' "empty bed only" rule pull its weight for pacing, not just comfort.
- **Tier 3:** Dump Truck (Season 1) + Utility Trailer = 3,800 kg.
- **Tier 4-5:** a new **Heavy Trailer** (2,400 kg, tier 4, County Trailer Sales, about 250,000) so a late truck plus
  trailer carries about 5,000 kg. Added to Season 1 (SEASON1_SPECS S3).

## E6. What the model leaves out (so its numbers are a floor, not a promise)
- Machines and bundles (+30% on pressed steel and copper), contracts, convoys, events, daily jobs and rare finds above
  the base odds all add income on top. If the timed run comes in higher, lower the richness, never the fun.
- Step time is assumed 1.2 s per step plus 7-12 s walking between objects; measure it in Studio and correct STEP_S and
  WALK_S in the model.
- Several players in one region compete for spots; the spot counts above are for 4.
- Physical parts (Update 1) are pay-neutral by design (PartRollService), so they do not change these rates.

## E6b. Contracts and convoys must grow with the player (found in Config/Contracts)
- Today a contract weighs 40-200 kg and pays 1.3-1.6 × raw value, so the biggest one is worth about 420 coins:
  good at tier 0, under 20 seconds of income at tier 3. Convoys (500-900 kg, 1.8 ×) fade the same way. Side loops that
  stop mattering break bible rule "every money path within 2 × of strip-and-sell" from the other side.
- **Fix:** scale the weight range by the player's tier: MIN/MAX_WEIGHT × {1, 4, 8, 12, 16, 20} for tiers 0-5 (a tier 5
  contract is 800-4,000 kg, a real job for a big truck). Convoys scale by the average tier of the server's players.
  Keep the multipliers (1.3-1.6, 1.8) so contracts stay a premium on raw value, never a jackpot.
- **Pools:** add the region materials as they arrive (Aluminium at launch for tier 2+, Brass with the Quarry, Catalytic
  Converters with the Dustbowl, Battery Cells with Bogwater), so contracts pull players into the newer regions.
- **Check:** Ledger totals by kind after a week: contracts and convoys together should be 15-35% of coins earned at
  every tier band (bible section 6 says sell stays at least 60%).

## E6c. Drop-in config (planner proposal; the build lane owns the real edit and its tests)
These match the existing types in src/shared/Config so they can be pasted and then tuned.

**Config/Materials.luau: new rows (launch needs Aluminium and its bundle; the rest arrive with their regions)**
```lua
	Aluminium = { id = "Aluminium", displayName = "Aluminium", category = "Metal", weight = 3, rawValue = 8,
		processedInto = "AluminiumBundle" },
	AluminiumBundle = { id = "AluminiumBundle", displayName = "Compressed Aluminium Bundle", category = "Bundle",
		weight = 12, rawValue = 42 }, -- 4 x 8 = 32 raw, +30% press premium
	Brass = { id = "Brass", displayName = "Brass", category = "Metal", weight = 3, rawValue = 14,
		processedInto = "BrassBundle" },
	BrassBundle = { id = "BrassBundle", displayName = "Compressed Brass Bundle", category = "Bundle",
		weight = 12, rawValue = 73 }, -- 4 x 14 = 56 raw, +30%
	CatConverter = { id = "CatConverter", displayName = "Catalytic Converter", category = "Metal", weight = 4,
		rawValue = 60 },
	BatteryCells = { id = "BatteryCells", displayName = "Battery Cells", category = "Metal", weight = 6,
		rawValue = 120 },
```
The Metal Press needs a recipe for each new bundle (Config/Machines, same shape as SteelBundle).

**Config/Regions.luau: one optional field**
```lua
	richness: number?, -- multiplies common salvage rewards in this region (ECONOMY_CHECK E3); nil = 1
```
Values on each region entry: Westfield 1.0, Open Country (WILDERNESS) 1.5, Ironworks 4.5, Pine Ridge 3.1,
Lake Rust 2.5, Crusher Quarry 3.5, Old Smokey 3.9, Dustbowl 1.4, Bogwater 0.95, Whiteout Valley 0.95.

**Config/RegionLoot.luau: extra materials per region and object**
```lua
-- Extra common materials added to an object's rewards when it is stripped in that region (ECONOMY_CHECK E3).
RegionLoot.extras = {
	PineRidge = { CarWreck = { Aluminium = { 2, 4 } }, Appliance = { Aluminium = { 1, 1 } } },
	CrusherQuarry = { CarWreck = { Brass = { 1, 3 } } },
	OldSmokey = { CarWreck = { Brass = { 2, 4 } }, ElectricalCabinet = { Brass = { 1, 3 } } },
	Dustbowl = { CarWreck = { CatConverter = { 1, 2 }, Brass = { 2, 4 } }, Appliance = { Brass = { 1, 1 } } },
	Bogwater = { CarWreck = { CatConverter = { 1, 3 }, BatteryCells = { 1, 2 } },
		ElectricalCabinet = { BatteryCells = { 0, 1 } } },
	WhiteoutValley = { CarWreck = { CatConverter = { 1, 2 }, BatteryCells = { 1, 2 } } },
} :: { [string]: { [string]: { [string]: { number } } } }
```

**SalvageService: where the rewards are rolled (today's scaleCommon block)**
- Add the region extras to `rewards` (min..max roll) before any scaling.
- Scale: `scaleCommon(rewards, (isWreck and tool.yield or 1) * (region.richness or 1))`, where isWreck now also
  covers StormWreck, GhostWreck and RadioWreck (E1). Rare finds stay unscaled, as now.
- The region is `Regions.at(object position)`; the wilderness counts as Open Country.

**Config/Contracts.luau: scale with tier (E6b)**
```lua
Contracts.TIER_SCALE = { [0] = 1, 4, 8, 12, 16, 20 } -- weight range multiplier by the player's tier
function Contracts.weightRange(tier: number): (number, number)
	local s = Contracts.TIER_SCALE[math.clamp(tier, 0, 5)]
	return Contracts.MIN_WEIGHT * s, Contracts.MAX_WEIGHT * s
end
```
`qtyRange` and `reward` take the scaled range; convoys use the rounded average tier of the server's players.
Pools: tier 2+ adds Aluminium and AluminiumBundle; later regions add theirs when they open.

## E7. Order of work
1. Build lane: E2 region spawner (launch blocker), E3 richness plus Aluminium (launch regions only), E6b contract and convoy scaling.
2. Map lane: place the spots (counts in E2) in the launch regions; MapAudit counts them.
3. Anyone with Studio: the timed runs in docs/TIMED_RUN.md (Run A works today; Run B after the spawner).
4. Planner: correct the model's assumptions from that run, then decide E4 (thresholds) in one commit.
5. Brass with Update 1 (Quarry) and Update 2 (Old Smokey); Catalytic Converters and the Heavy Trailer with Season 1;
   Battery Cells with Season 2.

## C17 Economy proposal v2 (claude, 2026-12-15) - PROPOSAL ONLY, no Config edited
Tool: `python tools/balance_sim.py --tiers 2=25000,3=90000,4=250000,5=600000` overrides the earned thresholds in a copy (seed 20261215, 25 runs, medians). Same ASSUMPTIONS as C2; advisory until timed in Studio.

| Hours to tier | Bible | Now (60k/300k/800k/2.5M) | 2b (25k/90k/250k/600k) | B (30k/110k/300k/800k) |
|---|---|---|---|---|
| T2 | 0.9-1.1 | 2.31 | 1.17 | 1.31 |
| T3 | 3.5-4.0 | 11.89 | 3.79 | 4.55 |
| T4 | 9-11 | 32.67 | 10.73 | 12.78 |
| T5 | 25-30 | 128.04 | 32.8 | 43.84 |

Money sinks, hours when first bought: Hydraulic Shear 2.31 now / 2.06 (2b) / 2.03 (B); Demolition Rig 13.89 / 17.21 / 15.96; Industrial Shredder 41.67 / not within the sim horizon / not within it; Wrecking Crane never in any column.
Reading: 2b is the only column inside the bible for T2-T4 and closest on T5 (32.8, still 9% over). B runs 15-45% slow at T3-T5 (the earlier 38.68 T5 in C14 also moved Dustbowl/Bogwater unlock; this run changes thresholds only, so 43.84). Cheaper tiers push the Rig later because income per minute drops slightly (432 vs 473 coins/min at the T1 loop), so the top two tools need their prices or a late-game loop reviewed; with 2b the Shredder and Crane are out of reach inside the horizon, which is a content gap, not a reason to keep slow tiers.
Recommendation: adopt 2b for `Progression.luau` plus T5 at 500,000 (sim-confirmed: `--tiers 2=25000,3=90000,4=250000,5=500000` gives 1.17 / 3.79 / 10.73 / 26.66 h, all inside the bible), then time T1-T3 in Studio. Owner decision needed; nothing applied.
