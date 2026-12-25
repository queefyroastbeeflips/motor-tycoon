# G117 — `ShopUi`, `GaragePanel`, and `ContractsUi` Empty-State, `360x640` Focus-Return & `B`-Dismiss Audit

**Status:** Complete  
**Date:** 2026-12-25  
**Scope:** `src/client/init.client.luau`, `src/client/GarageInspect.luau`, `src/client/Strings.luau`, `tests/test_ui_contracts.luau`, `tests/test_shop_ui.luau`

## Summary
- **`ContractsUi` (`ContractPanel` in `src/client/init.client.luau`):**
  - Replaced blank list when `#contractRows == 0` with a styled `EmptyContractsCard` showing `Strings.t("CONTRACT_EMPTY")` (`UIStroke`, `>= 14 px` wrapped copy).
  - Converted static `Color3.fromRGB` fills/text on `contractFrame`, `contractTitle`, row cards, reward/status lines, and `Deliver*` buttons to live `UiKit.PALETTE` tokens wired to `UiKit.onPaletteChanged`.
  - Added `CONTRACT_TITLE = "Contract Board"` in `Strings.luau`, `UiKit.MIN_READABLE_TEXT` floor on row lines & deliver buttons, `UiKit.wireFeedback` on `contractClose` (`"click"`) and `Deliver*` (`"click"` / `"error"`), and `NextSelection*` D-pad links between `contractClose` and `Deliver1..N`.
- **`ShopUi` (`shopFrame` in `src/client/init.client.luau`):**
  - Wired `UiKit.wireFeedback(closeButton, "click")` and full `NextSelection*` links across `closeButton`, `ShopFilterBar` chips (`Filter_*`), sorted shop rows, and `ResetFilter` on empty filtered views.
- **`GaragePanel` (`src/client/GarageInspect.luau`):**
  - Restored gamepad focus to the HUD `"Garage"` toggle button when `GaragePanel` hides (both via `Close` button and `UiKit.closeOnB`).
- Extended `tests/test_ui_contracts.luau` (Section 16) and `tests/test_shop_ui.luau` to assert empty-state card rendering, `360x640` fit, `wireFeedback` hooks, `NextSelection*` chains, and `GarageInspect` focus-return.

## Verification
- `stylua --check src`: PASS (exit `0`).
- `selene src/client/Strings.luau src/client/GarageInspect.luau src/client/init.client.luau`: PASS (`0 errors, 0 warnings, 0 parse errors`).
- `python tools/run_tests.py --require-types`: PASS (`compile: 382 ok, 0 failed`, `require cycles: 0`, `types: 0 new`, `163/163 PASS`).
