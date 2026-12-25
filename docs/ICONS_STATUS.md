# Icons, Badges & Minimap Art Status (G5)

Generated and visually verified contact sheets:
- [icons_sheet.png](file:///C:/Users/Parker/Documents/MotorTycoon/assets/ui/icons/icons_sheet.png) — 33 icons (28 core + 5 bespoke vehicles; `256x256` RGBA PNGs on a 7x5 sheet) from `tools/art/make_icons.py`
- [badges_sheet.png](file:///C:/Users/Parker/Documents/MotorTycoon/assets/ui/badges/badges_sheet.png) — 33 badges (`512x512` circular RGBA PNGs: 28 core + 5 Season 1 feature badges `rescuer`, `good_neighbour`, `story_start`, `skilled`, `crew_boss`; `9 px` symmetrical padding) from `tools/art/make_badges.py`
- [minimap_sheet.png](file:///C:/Users/Parker/Documents/MotorTycoon/assets/ui/minimap/minimap_sheet.png) — 8 minimap/map markers (`128x128` RGBA PNGs; `>= 12 px` padding) from `tools/art/make_minimap_icons.py`
- Manifest: `assets/ui/icons/manifest.json`

## What Is Real (Meshy Art, Ready for Parker Upload)
Located in `assets/ui/icons/meshy/` (`512x512` PNGs):
- **Part slots / parts (8):** `engine`, `wheel`, `door`, `hood`, `seat`, `battery`, `exhaust`, `radiator` (note from `ICONS_MESHY.md`: a few cut-out parts still have faint ground shadows).
- **Skin crates (6):** `crate-common`, `crate-uncommon`, `crate-rare`, `crate-epic`, `crate-legendary`, `crate-mythic`.
- **Paint cans (6):** `paint-barn-red`, `paint-gold`, `paint-hazard-orange`, `paint-matte-olive`, `paint-ocean-blue`, `paint-sandstorm`.
- **Currency (1):** `gold-bolt`.

**Upload status:** None of the Meshy or Pillow icons are uploaded to Roblox Creator Hub yet (`rbxassetid://` IDs are not wired in `src/client/*`, and all 33 keys in `src/shared/Config/Badges.luau` — 28 `IDS` + 5 Season 1 `FEATURE_IDS` — still have id `0`).

## What Is Still a Vector Placeholder (Pillow Generated)
Generated cleanly for immediate prototyping / Studio upload until replaced by Meshy renders:
- **Materials (`Config/Materials.luau`):** `MixedScrap`, `SteelSheet`, `CopperWire`, `SteelBundle` (`icon_Bundle.png`), `CopperBundle`, `Aluminium`, `AluminiumBundle`, `ChromeTrim`, `GoldWire`, `VintageBadge`, `SpectralChrome`.
- **Truck slots & wreck part categories (`Config/Parts.luau`, `Config/PartCatalog.luau`):** `Glass`, `Cube`, `Bed`, `Bumper`, `Rack`, `Frame`, `Electrical` (while `Engine`, `Door`, `Hood`, `Wheel`, `Seats` have Meshy equivalents in `meshy/`).
- **Tools & UI (`Config/Tools.luau`):** `Coins`, `Gear`, `Torch`, `Winch`, `Bolts` (Meshy has `gold-bolt.png`).
- **Vehicles (`Config/Vehicles.luau`):** 5 bespoke vehicle silhouettes (`RecoveryBuggy`, `HeavyWrecker`, `RollbackWrecker`, `DumpTruck`, `DuneBuggy` on row 4 of the 7x5 sheet).
- **Badges (`Config/Badges.luau`):** All 33 circular `512x512` badges (`badge_<key>.png`: 28 core + 5 Season 1 `FEATURE_IDS`). Visually inspected: all 33 are distinct (`rush_hour` uses a stopwatch motif separate from `storm_chaser`; `rescuer`, `good_neighbour`, `story_start`, `skilled`, `crew_boss` have dedicated Season 1 emblems).
- **Minimap & map markers (`Minimap.client.luau`, `MapScreen.client.luau`):** All 8 `128x128` markers (`you`, `truck`, `dealer`, `yard`, `goal_star`, `wreck_dot`, `gold_wreck_dot`, `unknown`). Visually inspected: `dealer` renders as a crisp `$` on green.
- **Map regions, legend & locked-frontier overlays (`MapZones.luau`, `MapScreen.client.luau`, `Minimap.client.luau`, G20, G127):** Generated under `assets/ui/map/` via `tools/art/make_map_art.py` (`assets/ui/map/manifest.json`) with padded rim/drop-shadow safe margins (`0` edge clipping):
  - **Region icons (`256x256` RGBA):** `region_Westfield.png`, `region_Ironworks.png`, `region_PineRidge.png`, `region_CrusherQuarry.png`, `region_OldSmokey.png`, `region_Dustbowl.png`, `region_Bogwater.png` (all 7 non-secret regions; `11 px` symmetrical rim/shadow margins; `WhiteoutValley` stays secret).
  - **Locked-frontier overlays:** `zone_locked_overlay.png` (`256x256` intentionally full-bleed hatched amber overlay with padlock) and `zone_lock_badge.png` (`128x128` padlock badge; `9 px` symmetrical margins).
  - **Map legend tiles (`128x128` RGBA):** `legend_you.png`, `legend_highway.png`, `legend_dirt_road.png`, `legend_open_zone.png`, `legend_locked_zone.png`, `legend_region_hub.png`, `legend_mystery.png` (`>= 9 px` margins on all sides).
  - **Contact sheets:** [map_zones_sheet.png](file:///C:/Users/Parker/Documents/MotorTycoon/assets/ui/map/map_zones_sheet.png) and [map_legend_sheet.png](file:///C:/Users/Parker/Documents/MotorTycoon/assets/ui/map/map_legend_sheet.png).

## Fallback Icon Mappings (G37)
Enforced by `tests/test_icon_coverage.luau` against `src/client/IconSheet.luau`. When multiple items share one of the 33 `IconSheet.TILES` atlas tiles, `IconSheet` provides both the atlas tile fallback code (`FALLBACK_TAG`) and domain-specific fallback codes (`tagForBadge`, `tagForRegion`).

### Badges (`Config/Badges.IDS` + `FEATURE_IDS`, 33 keys)
- **Starter & Progression:** `welcome` → `VintageBadge` (`BDG` / `WL`), `first_paycheck` → `Coins` (`CSH` / `$1`), `wheels` → `Wheel` (`TIR` / `TRK`), `tool_time` → `Torch` (`CUT` / `TOL`), `open_for_business` → `Gear` (`MCH` / `MCH`), `tier_1`..`tier_5` → shared `VintageBadge` (`BDG` / `T1`..`T5`).
- **Finds & Salvage:** `lucky_find` → `ChromeTrim` (`TRM` / `RAR`), `purple_haze` → `SpectralChrome` (`SPC` / `EPC`), `gold_rush` → `GoldWire` (`GLD` / `LGD`), `tow_pro` → `Winch` (`WIN` / `TOW`), `night_shift` → `Electrical` (`DET` / `NGT`), `storm_chaser` → `Torch` (`CUT` / `STM`).
- **Secrets:** `i_believe` → `SpectralChrome` (`SPC` / `GHO`), `tuned_in` → `Electrical` (`DET` / `RAD`), `grave_digger` → `Hood` (`HOD` / `DIG`), `barn_finder` → `Door` (`DOR` / `BRN`).
- **Milestones:** `team_player` → `Bed` (`BED` / `CNV`), `week_warrior` → `Coins` (`CSH` / `7D`), `rush_hour` → `Engine` (`ENG` / `RSH`), `bookworm` → `MixedScrap` (`SCR` / `CDX`), `full_load` → `Bundle` (`BND` / `90%`), `combo_king` → `Cube` (`PRS` / `x10`), `sky_high` → `Bumper` (`BMP` / `150`), `last_hauler` → `Winch` (`WIN` / `END`).
- **Season 1 Features (`Badges.FEATURE_IDS`):** `rescuer` → `Winch` (`WIN` / `RES`), `good_neighbour` → `Door` (`DOR` / `NBR`), `story_start` → `MixedScrap` (`SCR` / `QST`), `skilled` → `Gear` (`MCH` / `SKL`), `crew_boss` → `Frame` (`FRK` / `CRW`).

### Season Pass (`Config/Pass.LEVELS`, 40 tiers)
- **Direct tier `iconKey` tiles:** `Coins` (`CSH`), `Engine` (`ENG`), `ChromeTrim` (`TRM`), `Bundle` (`BND`), `Wheel` (`TIR`), `VintageBadge` (`BDG`), `Hood` (`HOD`), `SpectralChrome` (`SPC`), `Electrical` (`DET`), `Bolts` (`ITM`), `Winch` (`WIN`).
- **Reward `kind` fallbacks (`keyForPassReward`):** `coins` → `Coins` (`CSH`), `crate` → `Bundle` (`BND`), `paint` → `ChromeTrim` (`TRM`), `skin` → `Hood` (`HOD`), `decor` → `Electrical` (`DET`), `title` → `VintageBadge` (`BDG`), `slot` → `Bolts` (`ITM`), `vehicle` → `Winch` (`WIN`).

### Shop Items (`Config/Shops`, 24 items)
- **Vehicles:** `HeavyPickup`, `Offroad4x4`, `MudCrawler` → `Wheel` (`TIR`); `TowTruck` → `Winch` (`WIN`); `UtilityTrailer`, `Flatbed` → `Bed` (`BED`); `Forklift` → `Frame` (`FRK`); `RecoveryBuggy` → `RecoveryBuggy` (`BUG`); `HeavyWrecker` → `HeavyWrecker` (`WRK`); `RollbackWrecker` → `RollbackWrecker` (`RBK`); `DumpTruck` → `DumpTruck` (`DMP`); `DuneBuggy` → `DuneBuggy` (`DUN`).
- **Tools:** `CuttingTorch`, `PlasmaCutter`, `HydraulicShear`, `DemolitionRig` → `Torch` (`CUT`); `IndustrialShredder` → `Gear` (`MCH`); `WreckingCrane`, `WinchRope`, `SteelCable`, `HeavyWinch` → `Winch` (`WIN`); `HandCart` → `Frame` (`FRK`); `MetalDetector` → `Electrical` (`DET`).
- **Machines:** `SortingConveyor` → `SteelSheet` (`CNV`); `MetalPress`, `Crusher` → `Cube` (`PRS`); `Shredder` → `Gear` (`MCH`); `RestorationBench` → `Engine` (`ENG`); `DismantleBay` → `Door` (`DOR`).
- **Kind fallbacks (`keyForShopItem`):** `Vehicle` → `Wheel` (`TIR`), `Tool` → `Torch` (`CUT`), `Machine` → `Gear` (`MCH`), default → `Bolts` (`ITM`).

### Regions (`Config/Regions.list`, 7 non-secret + secret fallback)
- **Non-secret regions:** `Westfield` → `Door` (`DOR` / `WF`), `Ironworks` → `Gear` (`MCH` / `IW`), `PineRidge` → `Rack` (`RCK` / `PR`), `CrusherQuarry` → `Cube` (`PRS` / `CQ`), `OldSmokey` → `Torch` (`CUT` / `OS`), `Dustbowl` → `Wheel` (`TIR` / `DB`), `Bogwater` → `Winch` (`WIN` / `BW`).
- **Secret region fallback (`secret = true`, incl. `WhiteoutValley`):** `SpectralChrome` (`SPC` / `???`).

## Inventory & Part Icon Coverage (G47)
Added explicit domain lookup tables and helpers (`hasPart`/`keyForPart`, `hasTool`/`keyForTool`, `hasMachine`/`keyForMachine`, `hasVehicle`/`keyForVehicle`, `hasInventoryKind`/`keyForInventory`, and `fallbackGlyph`) in `src/client/IconSheet.luau`, wired per-part resolution into `src/client/PartsUi.client.luau`, and enforced full coverage in `tests/test_icon_coverage.luau`.

### Truck Parts & Slots (`Config/Parts`, 5 slots + 18 parts)
- **Slots (`SLOT_ICON`):** `tires` → `Wheel` (`TIR`), `engine` → `Engine` (`ENG`), `bed` → `Bed` (`BED`), `bumper` → `Bumper` (`BMP`), `rack` → `Rack` (`RCK`).
- **Tires (`PART_ICON`):** `StreetTires`, `AllTerrainTires`, `MudTires`, `MonsterTires` → `Wheel` (`TIR`).
- **Engines (`PART_ICON`):** `StockEngine`, `TunedEngine`, `TurboEngine`, `ApexEngine`, `V8MonsterEngine` → `Engine` (`ENG`).
- **Beds (`PART_ICON`):** `StockBed`, `HaulerBed`, `HeavyBed` → `Bed` (`BED`).
- **Bumpers (`PART_ICON`):** `StockBumper`, `BullBar` → `Bumper` (`BMP`); `WinchBumper` → `Winch` (`WIN`).
- **Roof / Racks (`PART_ICON`):** `NoRack`, `RoofRack` → `Rack` (`RCK`); `LightBar` → `Electrical` (`DET`).
- **Default (`keyForPart` fallback):** `Gear` (`MCH`).

### Tools (`Config/Tools`, 11 tools)
- `CuttingTorch`, `PlasmaCutter`, `HydraulicShear`, `DemolitionRig` → `Torch` (`CUT`).
- `IndustrialShredder` → `Gear` (`MCH`).
- `WreckingCrane`, `WinchRope`, `SteelCable`, `HeavyWinch` → `Winch` (`WIN`).
- `HandCart` → `Frame` (`FRK`).
- `MetalDetector` → `Electrical` (`DET`).
- **Default (`keyForTool` fallback):** `Torch` (`CUT`).

### Machines (`Config/Machines`, 6 machines)
- `DismantleBay` → `Door` (`DOR`).
- `Crusher`, `MetalPress` → `Cube` (`PRS`).
- `RestorationBench` → `Engine` (`ENG`).
- `Shredder` → `Gear` (`MCH`).
- `SortingConveyor` → `SteelSheet` (`CNV`).
- **Default (`keyForMachine` fallback):** `Gear` (`MCH`).

### Vehicles (`Config/Vehicles`, 13 vehicles)
- **Bespoke vehicle tiles:** `RecoveryBuggy` → `RecoveryBuggy` (`BUG`), `HeavyWrecker` → `HeavyWrecker` (`WRK`), `RollbackWrecker` → `RollbackWrecker` (`RBK`), `DumpTruck` → `DumpTruck` (`DMP`), `DuneBuggy` → `DuneBuggy` (`DUN`).
- **Shared fallback tiles:**
  - `StarterPickup`, `HeavyPickup`, `Offroad4x4`, `MudCrawler` → `Wheel` (`TIR`).
  - `UtilityTrailer`, `Flatbed` → `Bed` (`BED`).
  - `TowTruck` → `Winch` (`WIN`).
  - `Forklift` → `Frame` (`FRK`).
- **Default (`keyForVehicle` fallback):** `Wheel` (`TIR`).

### Generic Inventory Item Kinds (`keyForInventory`, 12 kinds) & Fallback Glyphs (`fallbackGlyph`)
- `vehicle` → `Wheel` (`TIR`) *(or specific `keyForVehicle(id)` when `id` is mapped)*
- `part` → `Gear` (`MCH`) *(or specific `keyForPart(id)` when `id` is mapped)*
- `tool` → `Torch` (`CUT`) *(or specific `keyForTool(id)` when `id` is mapped)*
- `machine` → `Gear` (`MCH`) *(or specific `keyForMachine(id)` when `id` is mapped)*
- `crate` → `Bundle` (`BND`)
- `bolt` → `Bolts` (`ITM`)
- `cash` → `Coins` (`CSH`)
- `plate` → `SteelSheet` (`CNV`)
- `skin` → `Hood` (`HOD`)
- `decal` → `ChromeTrim` (`TRM`)
- `bundle` → `Bundle` (`BND`) *(or exact `IconSheet.TILES[id]` such as `CopperBundle` → `CBD` / `AluminiumBundle` → `ABD`)*
- `wreck` → `MixedScrap` (`SCR`)
- **Unknown / missing keys (`fallbackGlyph`):** resolves any atlas tile, part/slot, tool, machine, vehicle, inventory kind, pass kind, badge, or region to its short non-empty readable tag, and safely returns `"ITM"` (`FALLBACK_TAG.Bolts`) for unknown, empty, or `nil` keys.

## Next Owner (Parker) Steps
1. Upload `assets/ui/icons/icons_sheet.png` (`7x5`, `1792x1280`, 33 aligned `256x256` tiles with `>= 10 px` safe padding and zero shadow clipping) in Roblox Studio Asset Manager and paste `rbxassetid://...` into `IconSheet.SHEET_ID` (`src/client/IconSheet.luau`).
2. Upload any desired `assets/ui/icons/meshy/*.png` (`21` files), `assets/ui/icons/icon_*.png`, and `assets/ui/minimap/minimap_*.png` assets in Studio Asset Manager.
3. Upload `assets/ui/map/region_*.png`, `assets/ui/map/zone_locked_overlay.png`, `assets/ui/map/zone_lock_badge.png`, and `assets/ui/map/legend_*.png` in Studio Asset Manager and paste the resulting `rbxassetid://` strings into `src/client/MapZones.luau` (`assetId` slots; procedural vector badges/overlays remain active whenever `assetId == ""`).
4. Create all 33 badges in Creator Hub using `assets/ui/badges/badge_<key>.png` and paste the badge IDs into `src/shared/Config/Badges.luau` (`IDS` + `FEATURE_IDS`).
