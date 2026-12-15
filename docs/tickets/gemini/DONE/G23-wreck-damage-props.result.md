# Result: G23 — Wreck Damage Variants & Extra Regional Props

- **Status:** DONE (Blender 5.3.1 OBJ exports, bounds check, `docs/CONTENT/MESH_MANIFEST.md` regenerated, 34 new 800x500 previews rendered and visually inspected)
- **Changes:**
  - Extended [tools/art/wreck_kit.py](../../../tools/art/wreck_kit.py) with `DAMAGE_TIERS` (`D1` light fender/panel dent, `D2` medium nose/roof sag, `D3` heavy totalled crush) across all 9 wreck vehicles (`Coupe`, `Cruiser`, `Hatchback`, `Muscle`, `Pickup`, `Sedan`, `Trail`, `Van`, `Wagon`), generating `27` new damage-tier wreck kits (`Wreck_<Car>D1..D3_*`) while preserving base wrecks (`Wreck_<Car>_*`).
  - Extended [tools/art/prop_kit.py](../../../tools/art/prop_kit.py) with 7 extra regional props (barrels, tyres, fences): `BarrelRust`, `BarrelHazard`, `TyreWall`, `TyreBig`, `FenceWood`, `FenceRust`, and `FenceSteel`.
  - Updated [tools/art/render_previews.py](../../../tools/art/render_previews.py) `PROP_COLORS` for all 7 new props and rendered `34` new `800x500` previews (`Wreck_*D1..D3.png` + `Prop_*.png`) into `assets/previews/`.
  - Regenerated [docs/CONTENT/MESH_MANIFEST.md](../../../docs/CONTENT/MESH_MANIFEST.md) via `tools/art/manifest.py` (`9 groups, 559,455 faces`).
- **Checks:**
  - `python tools/art/mesh_bounds.py assets/meshes/wrecks` & `assets/meshes/props`: clean progressive lengths/heights on `D1`..`D3` and grounded `y = 0` bases on all 7 new props.
  - Visual inspection via `read_file` of `Wreck_SedanD1..D3`, `Prop_BarrelHazard`, `Prop_BarrelRust`, `Prop_FenceWood`, `Prop_FenceRust`, `Prop_FenceSteel`, `Prop_TyreWall`, `Prop_TyreBig`.
  - `stylua --check src`, `selene src`, `python -u tools/run_tests.py --require-types` -> 77/77 `PASS`, `types: 0 new`.
