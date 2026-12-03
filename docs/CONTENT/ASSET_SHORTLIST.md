# Asset shortlist (planner, from research 2026-12-02 22:50). Every row still needs an ASSET_POLICY register entry before it goes in a commit.
Source: Claude deep research report (primary pages: kenney.nl, itch.io pages, quaternius.com, Roblox Creator Docs). Not re-measured by us; triangle counts come from a third-party audit (OpenRCsimulator, Oct 2026). Treat numbers as estimates.

## Changes to earlier plans
- **Paint**: Kenney and KayKit vehicles bake colour into one shared atlas, so Paint.luau recolour will NOT work on them as they are. Quaternius' 2018 "Cars Pack" (CC0 on its pack page, 8 cars, ~3k tris, 6-8 flat named materials, no textures) recolours with MeshPart.Color. So plan CM now prefers Quaternius cars for player cars and wrecks, and Kenney's Car Kit only for NPC traffic, distant wrecks, cones and boxes.
- **Quaternius licence changed**: new "QAL v1.0" effective 2026-08-28 (no reselling or redistributing the assets). Older pack pages still say CC0. Using either inside a Roblox game is fine; never publish those meshes to the Creator Store or a public repo. Save zip + page snapshot + SHA-256 for every Quaternius download in third_party/.
- **Audio**: Roblox's own licensed library (Toolbox > Audio; APM, Monstercat, Pro Sound Effects etc.) needs no upload and no copyright exposure. It is the first choice for music, engine, machinery, wind, rain, storm. Limits: up to 250 distinct licensed tracks per experience; add a music mute toggle. Our Kenney uploads stay for UI, impacts, casino.
- Audio upload limits per Roblox docs: 2,000 per 30 days if ID verified, 100 if not (older pages say 100/10, check the account in Studio).

## USE NOW
| Need | Pack | Notes |
|---|---|---|
| Buildings, processing yard skyline | Kenney City Kit (Industrial), 40 assets, CC0 | one colormap per kit |
| Props: barrels, crates, signs, workbench, sheet metal | Kenney Survival Kit, 80 models, CC0 | 44-456 tris each |
| Trees, rocks, fences | Kenney Nature Kit, CC0 | flat materials, no texture |
| Roads, town blocks | KayKit City Builder Bits, CC0 | toy scale, needs rescale |
| Processed goods (bars, ingots) | KayKit Resource Bits, 75+ models, CC0 | |
| Player cars and wrecks | Quaternius Cars Pack 2018 | see paint note |
| NPC traffic, cones, boxes | Kenney Car Kit | atlas, no paint |
| Ground, road, rust, metal textures | ambientCG (CC0, use 1K) | MaterialVariants |
| Sky | Poly Haven HDRI (CC0) converted to 6 cube faces | dusk/overcast suits a junkyard |
| Fonts | Roblox built-in (Bungee, Teko, Montserrat) | cannot import fonts |
| UI frames, icons, particles | Kenney UI Pack, Game Icons, Particle Pack | read each page's licence line first |
| Audio | Roblox licensed library; Kenney Impact, Interface, UI, Casino | |
| Dev tools | Rojo, Selene, StyLua (already used), Jest Lua (new), Trove (optional) | |

## USE LATER
Kenney City Kit Suburban, Quaternius LowPoly Modular Street, Kenney RPG/Digital Audio, OpenGameArt CC0 engine loops (placeholder only), Signal, Quaternius Pickup Truck (check which kit it came from, may be QAL).

## Not available free, build ourselves
Tow truck, flatbed wrecker, crusher, shredder, furnace, conveyor, magnet crane, crushed-car wrecks. Keep to Kenney style: flat colours, 1-3k tris. Crushed wrecks can be made by deforming the Quaternius cars and swapping their colours to rust and primer.

## Budgets (our recommendation, not a Roblox rule)
Hard Roblox cap 20,000 tris per mesh. Hero vehicle 3-5k including wheels, traffic/wreck under 1.5k, props under 500. One material per mesh. Leave RenderFidelity on Automatic (Performance for small props).

## SKIP
Poly Haven models (too heavy, photoreal), Kenney Toy Car Kit (wrong genre), ProfileStore/ReplicaService (we have DataService), A-Chassis/OpenChassis (own chassis), TestEZ (use Jest Lua), importing Google Fonts (impossible).

## DO NOT USE
Poly Pizza "Poly by Google" models (CC-BY 3.0); qubodup engine loop (CC-BY/GPL); Entity RA chassis (GPL-3.0); farm packs with contradictory licences; any CC-BY, CC-BY-SA, GPL, NC audio; mirror and ad-gated re-hosts (download from kenney.nl, kaylousberg.itch.io, quaternius.com/itch, ambientcg.com, polyhaven.com only); any Toolbox model containing scripts; real-brand vehicles or logos; publishing QAL meshes publicly.

## Unverified
Roblox audio copyright false-positive behaviour on CC0 files (not documented; keep provenance files); Selene/StyLua exact latest versions; salvage-game techniques from other Roblox games (none documented).

## Optional new build item T (after gates): Jest Lua tests for Ledger maths, sale pricing, scrap yields, RateLimit windows. Money bugs hide there. Needs rokit/wally setup; not a release gate.

## Mesh upload findings (planner pilot, 2026-12-02 22:55)
- Creator Hub's web uploader does NOT accept meshes or models (it takes decals, audio, video only; the page says import models in Studio). Meshes must go in through Studio (Asset Manager > Bulk Import, or the 3D Importer) or the Open Cloud Assets API (needs an API key; not used).
- tools/make_tow_truck_mesh.py generates a 336-triangle tow truck body in four untextured parts (TT_Body = paint colour, TT_Deck = chassis colour, TT_Trim dark, TT_Glass). Sized to VehicleService's chassis (6 x 1 x 12, front -Z, wheels stay code-built). Output copied to the owner's PC at Downloads\MotorTycoonMeshes. Not yet imported.
- Driving Studio through computer use is fragile: `open_application "Roblox Studio"` opened a second Studio start window and the click tool then treated the desktop shell as frontmost. Next try: owner brings the place window forward himself, or imports with Studio's own Bulk Import while watching.
- Alternative that needs no upload at all: build the same body from Parts and WedgeParts in Luau (no moderation, no asset ids, instantly paintable). Good fallback for the tow truck, flatbed and crusher.
