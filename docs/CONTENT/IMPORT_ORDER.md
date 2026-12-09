# What to import into Studio first (owner or build lane, TEST place only)

Roblox needs the meshes imported in Studio (Asset Manager, Bulk Import). The web uploader does not take meshes. Full file list with sizes: docs/CONTENT/MESH_MANIFEST.md.

1. **assets/meshes/cars/TowTruck_*.obj** (Body, Glass, Trim, Interior, LampF, LampR, Boom). Biggest unknown: how it sits on the real chassis. Put the ids into `Config/CarMeshes.IDS.TowTruck`, turn on `DevFlag("carMeshes")`. Check size, paint colouring and the doubled boom.
2. **assets/meshes/cars/Flatbed_*.obj** the same way.
3. **assets/meshes/parts/part_Tyre, part_Rim, part_Brake**. Compare against the code-built wheels. Not wired yet.
4. **assets/meshes/cars_narrow/** Hatchback, Sedan, Coupe: only useful once a vehicle uses `bodyWidth` (see HANDOFF). Import one car to check the look, not all.
5. **assets/meshes/props/**: Barrel, Crate, Pallet, Cone first (small and cheap). Avoid TyrePile and TyreStack (3.2k triangles each) until trimmed.
6. **assets/meshes/wrecks/** `*_Lite.obj` only, for background piles.

Rules: one import batch at a time, record ids in docs/CONTENT/VEHICLE_MESHES.md, do not publish, and take the Studio lock first (docs/STUDIO_LOCK.md).

## Wheels (after the Tow Truck and Flatbed)
Import assets/meshes/parts/part_Tyre.obj, part_Rim.obj and part_Brake.obj (Asset Manager, Bulk Import), then fill Config/WheelMeshes.IDS = { Tyre = "rbxassetid://...", Rim = ..., Brake = ... } and test with DevFlag("wheelMeshes") (QA 86). All four wheels use the same three meshes.

## Lite or full? (planner 2026-12-08)
Import the Lite files: `assets/meshes/cars_lite` (TowTruck and Flatbed, about 3k triangles each) and `assets/meshes/cars_narrow_lite` (the 17 road vehicles, about 2.5k each). CarMeshes.GEOMETRY already has them as TowTruckLite, FlatbedLite, SedanLite and so on. After importing, set `CarMeshes.SET_OF.TowTruck = "TowTruckLite"` and `CarMeshes.IDS.TowTruck = { Body = "rbxassetid://...", ... }`. The full sets (`cars`, `cars_narrow`) stay for close-up showcase use.

## Launch vehicles: which files (planner 2026-12-09)
Import in this order, from the folders named. SET_OF already points each vehicle at its set, so after importing only fill `CarMeshes.IDS.<VehicleId>`.
| Vehicle id | Set | Folder, file prefix |
|---|---|---|
| StarterPickup | PickupGameLite | assets/meshes/cars_game_lite, Pickup_ |
| HeavyPickup | CrewCabGameLite | assets/meshes/cars_game_lite, CrewCab_ |
| Offroad4x4 | TrailGameLite | assets/meshes/cars_game_lite, Trail_ |
| MudCrawler | CrawlerLite | assets/meshes/cars_narrow_lite, Crawler_ |
| TowTruck, Flatbed | TowTruck, Flatbed | assets/meshes/cars (or cars_lite for the lighter ones: set SET_OF to TowTruckLite, FlatbedLite) |
| Forklift, UtilityTrailer | same names | assets/meshes/work |
The GameLite bodies are built for the game's 6-wide chassis (wheels at x +-3.9), so the code wheels line up with the arches. The other lite sets are narrower; use them only once `bodyWidth` is set per vehicle.
