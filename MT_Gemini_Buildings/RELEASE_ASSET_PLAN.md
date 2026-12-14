# Motor Tycoon — Release-Ready 3D Asset Production Plan (Gemini / Blender 5.3)

All models follow Motor Tycoon's exact world coordinates (`src/server/World/Westfield.luau`, `docs/WORLD_LAYOUT.md`), Roblox scale (`1 unit = 1 stud`, `+Y` up, `-Z` forward), low-poly silhouette readability, per-material `MeshPart` splits (`parts_by_material/`), simplified collision proxies (`*_Col.obj`), and Studio Command Bar assembly scripts.

## Standards for Every Release-Ready Asset
- **Scale & Pivot:** `1 unit = 1 stud`; buildings/props pivot at ground center `(0, 0, 0)`; hand tools pivot at grip center `(0, 0, 0)`.
- **Bigger, Enterable & Unique Buildings:** Full walk-in Roblox avatar scale (`~28–42` studs wide, `20–30` studs deep, `16–28` studs tall), real wall thickness (`0.9–1.0` stud), wide open doorways/bays (`6–12` studs wide × `9–12` studs tall), finished interiors (floors, counters, shelving, gantry cranes, weigh scales), distinct rooflines/silhouettes per business, and hollow walkable multi-box `*_Col.obj` collision proxies.
- **Export Bundle:** Combined `.obj`/`.mtl`, per-material split `.obj`s for untextured Roblox `MeshPart.Color` tinting, hollow walkable `*_Col.obj` collision proxy, `.blend` master file, and `*_Geometry.luau` bounds table.
- **Zero Risk:** 100% original geometry, zero third-party scripts or textures, no edits to Codex-owned `src/` or `docs/` files until integration.

## Batch Schedule
1. **Batch 1 — Starter Tool & Yard Props (DONE)**
   - `MT_Gemini_CuttingTorch`, `MT_Gemini_ScrapSortingBin`, `MT_Gemini_MillersSupplyCrate` (`MT_Gemini_Props/`)
2. **Batch 2 — Westfield Trader Row Part 1 (DONE — v2 Bigger & Enterable)**
   - `MT_Gemini_MillersHardware` (`33.6 × 20.6 × 31.4` studs, stepped porch + gable + walk-in counter & shelving)
   - `MT_Gemini_IronworksEquipment` (`35.6 × 27.7 × 30.2` studs, monitor skylight roof + open 12×11.5 bay + gantry crane)
   - `MT_Gemini_LocalScrapDealer` (`29.6 × 17.2 × 23.2` studs, covered weigh-scale pavilion + walk-in salvage cabin)
3. **Batch 3 — Westfield Trader Row Part 2 & Fuel Station (DONE — Bigger & Enterable)**
   - `MT_Gemini_CountyTrailerSales` (timber ranch sales office + covered drive-through trailer hitching bay)
   - `MT_Gemini_WestfieldMotors` (glass-front auto showroom + interior turntable/desk + drive-in service bay w/ 2-post lift)
   - `MT_Gemini_WestfieldFuelStation` (12.5-stud truck-clearance fuel canopy, 2 pump islands / 4 dispensers + walk-in convenience kiosk)
4. **Batch 4 — Ironworks District Buildings (DONE — Bigger & Enterable)**
   - `MT_Gemini_IndustrialBuyerOffice` (walk-in industrial steel materials buyer HQ + armored payout counter & back vault)
   - `MT_Gemini_IronworksGateHouse` (walk-in 360° security gate booth + 20×15.5 truck-clearance steel district arch & raised barrier)
   - `MT_Gemini_IronworksWarehouse` (walk-in modular loading dock warehouse with stairs, bumpers, 3 open roller bays & pallet racking)
5. **Batch 5 — Pine Ridge Landmarks (DONE — Bigger & Enterable)**
   - `MT_Gemini_PineRidgeSawmill` (walk-in timber sawmill hall with covered log deck, saw carriage, blade hood & sawdust chute)
   - `MT_Gemini_AbandonedGarageRow` (enterable weathered 3-bay rural garage with sagging corrugated roof, hanging door & workbenches)
   - `MT_Gemini_HiddenMerchantStand` (walk-in forest clearing trading shack, canvas tarp, lantern post, stump counter & rare chest)
6. **Batch 6 — Shop Tools (DONE — Hand-Held + Attachment Anchors)**
   - `MT_Gemini_PlasmaCutter`, `MT_Gemini_HydraulicShear`, `MT_Gemini_HandCart`, `MT_Gemini_MetalDetector`, `MT_Gemini_HeavyWinch` (`MT_Gemini_Equipment/`)
7. **Batch 7 — Player Yard Machines (DONE — Interactive Industrial Scale)**
   - `MT_Gemini_SortingConveyor`, `MT_Gemini_MetalPress`, `MT_Gemini_Shredder`, `MT_Gemini_Crusher`, `MT_Gemini_RestorationBench`, `MT_Gemini_DismantleBay` (`MT_Gemini_Equipment/`)
8. **Batch 8 — Final Integration & Master Catalog (DONE)**
   - Unified `MT_Gemini_MasterCatalog.luau` + `MT_Gemini_MasterStudioImport.luau` + reusable `tools/art/MT_Gemini_generate_master_catalog.py` auditor covering all 23 release-ready models.

## Pass 2 — High-Detail Polish & Detail Upgrade (NEXT)
Go back over every batch to elevate visual polish, silhouette richness, and interior/exterior set-dressing while staying cleanly inside Roblox low-poly tri budgets:
- **Polish Pass A (Westfield Trader Row — Batches 2 & 3) — DONE:** Added exterior warm wall sconces/bay floodlights, signboard brackets, porch supply crates, rooftop HVAC/AC units, weigh-scale digital readout pillar, canopy recessed downlights, island trash/wash bins, interior ceiling light strips, checkout POS monitors, stocked shelf toolboxes, showroom dual monitors, and service bay air compressor.
- **Polish Pass B (Ironworks & Pine Ridge — Batches 4 & 5) — DONE:** Added canopy/gantry/bay floodlights, entry safety bollards, HVAC manifold ducts, glowing POS/security/dispatch monitors, vault wheel & keypad, booth AC & comms mast, dock stair handrails, stocked warehouse pallet racking, sawmill log rollers, circular saw blade disc, stacked cut planks, sawdust exhaust pipe, garage work-lamp hoods & toolboxes, and hidden merchant lantern cage, tabletop lantern & stocked curio shelves.
- **Polish Pass C (Props, Tools & Yard Machines — Batches 1, 6 & 7) — DONE:** Added cooling louvers, pressure dials, dual hydraulic hoses, bolted flanges, wheel fenders, battery packs, motor fins, freespool clutch levers, vertical hydraulic supply pipes, E-stop switches, warning beacons, overhead bay LEDs, hanging hoist hooks, pegboard wrenches, drawer pulls, and re-rendered all 14 Blender 3D UI icons.
- **Batch 9 (Core Gameplay Hubs & Landmarks) — DONE:** Built `MT_Gemini_StarterGarage` (enterable `14×11.5` drive-in bay, floor lift pad, tire rack, parts counter & diag monitor), `MT_Gemini_ContractBoardHub` (covered twin-board town kiosk w/ lamps & bench), and `MT_Gemini_FoundryFurnace` (twin-stack Ironworks foundry w/ 3 glowing molten furnace bays & steel catwalk).
- **Batch 10 — World Street & Yard Set-Dressing Pack (DONE):** Built 6 modular street/yard props (`MT_Gemini_StreetLamp`, `MT_Gemini_ScrapCarCube`, `MT_Gemini_OilDrumPallet`, `MT_Gemini_ToolCabinet`, `MT_Gemini_YardFenceSection`, `MT_Gemini_HighwaySignpost`) in `MT_Gemini_WorldProps/` with per-material splits and collision proxies, refreshed `MT_Gemini_MasterCatalog.luau`, and unified `Loading.client.luau` with `UiTheme`.
