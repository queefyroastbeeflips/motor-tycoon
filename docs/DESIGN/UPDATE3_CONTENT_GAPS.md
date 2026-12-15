# Update 3 content gap check (claude C44, 2026-12-15)
Tool: `python tools/content_gaps.py` (advisory, regex based, edits nothing).

Checked: each vehicle has an IconSheet key, a Shops entry and (if it tows) a TowRules rating; each of the 8 regions has rows in
RegionEconomy, RegionLoot, RegionTaglines and RegionAtmosphere; roster tow vehicles with tow 4+ exist in Config.

Result: 10 vehicles and 8 regions, no icon, shop or region gaps.
- FIXED: `TowRules.RATING` had key `Offroad`, but the vehicle id is `Offroad4x4`, so its rating was 0. Renamed; the key now matches.
  `tests/test_tow_rules.luau` now fails if a rating key is not a vehicle or a canTow vehicle is unrated.
- OPEN (roster vehicles tow 4+ not in Config): Rollback Wrecker (tier 2), Tractor (2), Bulldozer (3), Monster Truck (4, legendary), Semi Tractor (4).
  Heavy Wrecker and Recovery Buggy were added in C50. The rest need meshes or new physics (FA articulated, FE equipment) so are not Claude-lane builds.
- Parts and strings: the existing test_icon_coverage and test_string_keys cover those; not duplicated here.
