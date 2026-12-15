# G47 Result — Inventory & Part Icons Second Pass

- **Status:** DONE
- **Changed files:**
  - `src/client/IconSheet.luau` (added `PART_ICON` for all 18 parts, `VEHICLE_ICON` for all 8 vehicles, `TOOL_ICON` for all 11 tools, `MACHINE_ICON` for all 6 machines, `INVENTORY_KIND_ICON` for 12 inventory kinds, lookup helpers, and non-empty `IconSheet.fallbackGlyph`)
  - `src/client/PartsUi.client.luau` (wired `--!strict`, recipe & part-row icon lookups via `IconSheet`)
  - `tests/test_icon_coverage.luau` (added coverage for `Parts`, `Tools`, `Machines`, `Vehicles`, inventory kinds, and `fallbackGlyph`)
  - `docs/ICONS_STATUS.md` (added `## Inventory & Part Icon Coverage (G47)` section)
- **Verification:**
  - `stylua --check src` -> exit `0`
  - `selene src` -> `0 errors, 0 warnings, 0 parse errors`
  - `python -u tools/run_tests.py --require-types` -> `compile: 294 ok, 0 failed`, `require cycles: 0`, `types: 0 new`, `PASS test_icon_coverage.luau`, `PASS test_icon_sheet.luau`
