# Icons, Badges & Minimap Art Status (G5)

Generated and visually verified contact sheets:
- [icons_sheet.png](file:///C:/Users/Parker/Documents/MotorTycoon/assets/ui/icons/icons_sheet.png) — 28 icons (`256x256` RGBA PNGs) from `tools/art/make_icons.py`
- [badges_sheet.png](file:///C:/Users/Parker/Documents/MotorTycoon/assets/ui/badges/badges_sheet.png) — 28 badges (`512x512` circular RGBA PNGs) from `tools/art/make_badges.py`
- [minimap_sheet.png](file:///C:/Users/Parker/Documents/MotorTycoon/assets/ui/minimap/minimap_sheet.png) — 8 minimap/map markers (`128x128` RGBA PNGs) from `tools/art/make_minimap_icons.py`
- Manifest: `assets/ui/icons/manifest.json`

## What Is Real (Meshy Art, Ready for Parker Upload)
Located in `assets/ui/icons/meshy/` (`512x512` PNGs):
- **Part slots / parts (8):** `engine`, `wheel`, `door`, `hood`, `seat`, `battery`, `exhaust`, `radiator` (note from `ICONS_MESHY.md`: a few cut-out parts still have faint ground shadows).
- **Skin crates (6):** `crate-common`, `crate-uncommon`, `crate-rare`, `crate-epic`, `crate-legendary`, `crate-mythic`.
- **Paint cans (6):** `paint-barn-red`, `paint-gold`, `paint-hazard-orange`, `paint-matte-olive`, `paint-ocean-blue`, `paint-sandstorm`.
- **Currency (1):** `gold-bolt`.

**Upload status:** None of the Meshy or Pillow icons are uploaded to Roblox Creator Hub yet (`rbxassetid://` IDs are not wired in `src/client/*`, and all 28 keys in `src/shared/Config/Badges.luau` still have id `0`).

## What Is Still a Vector Placeholder (Pillow Generated)
Generated cleanly for immediate prototyping / Studio upload until replaced by Meshy renders:
- **Materials (`Config/Materials.luau`):** `MixedScrap`, `SteelSheet`, `CopperWire`, `SteelBundle` (`icon_Bundle.png`), `CopperBundle`, `Aluminium`, `AluminiumBundle`, `ChromeTrim`, `GoldWire`, `VintageBadge`, `SpectralChrome`.
- **Truck slots & wreck part categories (`Config/Parts.luau`, `Config/PartCatalog.luau`):** `Glass`, `Cube`, `Bed`, `Bumper`, `Rack`, `Frame`, `Electrical` (while `Engine`, `Door`, `Hood`, `Wheel`, `Seats` have Meshy equivalents in `meshy/`).
- **Tools & UI (`Config/Tools.luau`):** `Coins`, `Gear`, `Torch`, `Winch`, `Bolts` (Meshy has `gold-bolt.png`).
- **Badges (`Config/Badges.luau`):** All 28 circular `512x512` badges (`badge_<key>.png`). Visually inspected: all 28 are unique after giving `rush_hour` a distinct stopwatch motif separate from `storm_chaser`.
- **Minimap & map markers (`Minimap.client.luau`, `MapScreen.client.luau`):** All 8 `128x128` markers (`you`, `truck`, `dealer`, `yard`, `goal_star`, `wreck_dot`, `gold_wreck_dot`, `unknown`). Visually inspected: `dealer` renders as a crisp `$` on green.

## Next Owner (Parker) Steps
1. Upload the 21 `assets/ui/icons/meshy/*.png` assets and desired `assets/ui/icons/icon_*.png` / `assets/ui/minimap/minimap_*.png` assets in Roblox Studio Asset Manager.
2. Create the 28 badges in Creator Hub using `assets/ui/badges/badge_<key>.png` and paste the badge IDs into `src/shared/Config/Badges.luau`.
