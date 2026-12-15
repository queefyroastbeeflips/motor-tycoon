# Result: G10 - Shop and Parts screens

- Status: DONE
- Completed UTC: 2026-12-15 04:31 UTC

## Changes
- `src/client/IconSheet.luau`:
  - Added the 7x4 `256x256` tile atlas matching `tools/art/make_icons.py` / `assets/ui/icons/icons_sheet.png` (`IconSheet.SHEET_ID = ""` ready for one-line `rbxassetid://...` assignment once uploaded by Parker).
  - Mapped every `Shops` item and `Parts.SLOTS` category to an icon tile, plus crisp 3-letter fallback icon badges when `SHEET_ID == ""` so card spacing stays aligned across all viewports.
  - Added `IconSheet.unlockRequirement(needTier, progression, formatMoney)` formatting exact `Progression` earnings thresholds and `IconSheet.isCompactCard(viewportWidth)` responsive breakpoint (`< 460`).
- `src/client/init.client.luau`:
  - Upgraded `renderShop()` item cards with `IconSheet.createIconBadge`, explicit price + owned counts (`Owned: N` for repeatable machines, `Owned: 1/1` / `Owned: 0` for vehicles/tools), distinct card borders/tints, clear locked state (`Locked: Tier N ($X earned)`), responsive `360x640` two-band cards vs horizontal `640x360` / `1920x1080` cards, `UiKit.fit(shopFrame, 460, 380)`, and `ViewportSize` re-render on rotation/resize.
- `src/client/PartsUi.client.luau`:
  - Upgraded `render()` part & recipe cards with `IconSheet.createIconBadge`, slot header owned summaries (`(X/Y owned)`), price + owned count (`Stock (Free)` / `$price · Owned: ...`), clear locked tint + `Progression` unlock requirement (`Locked: Tier N ($X earned)`), `44x44` button constraints, responsive `360x640` vs `640x360` / `1920x1080` card sizing, `UiKit.fit(frame, 520, 420)`, and `ViewportSize` listener.
- `tests/test_icon_sheet.luau`:
  - Verified all `Parts.SLOTS` and `Shops` items map to valid 7x4 sheet coordinates (`256px` grid), restricted unlock strings include tier & `Progression` earnings thresholds, and `360`/`640`/`1920` viewport breakpoints.

## Verification
- `stylua src/client/IconSheet.luau src/client/init.client.luau src/client/PartsUi.client.luau tests/test_icon_sheet.luau` -> exit 0
- `stylua --check src` -> exit 0
- `selene src` -> `0 errors, 0 warnings, 0 parse errors` (exit 0)
- `python tools/run_tests.py --require-types` -> `compile: 272 ok, 0 failed`, `require cycles: 0`, `types: 0 new`, `66/66` tests PASS (`PASS test_icon_sheet.luau`, exit 0)
- Remaining visual/upload step: `IconSheet.SHEET_ID` is empty until Parker uploads `assets/ui/icons/icons_sheet.png` in Studio and live renders Shop/Parts across `360x640`, `640x360`, and `1920x1080`.
