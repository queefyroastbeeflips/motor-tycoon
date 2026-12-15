# G38 Result — Convoy Receipt Layout Math

- **Status:** DONE
- **Changed files:**
  - `src/client/ConvoyHelper.luau` (pure responsive `fitPanelSize`, `contentHeightFor`, `computeForPanelSize`, and `computeLayout` for both `order` and `receipt` modes with `gap >= 8` px above `ReceiptFooter` and `doneHeight >= 44` px)
  - `src/client/ConvoyUi.client.luau` (wired `ConvoyHelper`, reactive viewport/panel resize listener, `ClipsDescendants = true`, `8 px` clearance above `footerLabel` and `receiptFooter`, `doneButton` >= `44 px`, scroll reset on list clear)
  - `tests/test_convoy_ui.luau` (verifies `360x640`, `640x360`, `1920x1080` panel bounds, `>= 8 px` clearance above `ReceiptFooter`/`Done` (44 px), 1-row fit, 6-row and 8-row overflow scrolling, and `ConvoyUi.client.luau` wiring)
- **Verification:**
  - `stylua --check src` -> exit `0`
  - `selene src` -> `0 errors, 0 warnings, 0 parse errors`
  - `python -u tools/run_tests.py --require-types` -> `compile: 290 ok, 0 failed`, `require cycles: 0`, `types: 0 new`, `PASS test_convoy_ui.luau` (all 97 test files passed)
