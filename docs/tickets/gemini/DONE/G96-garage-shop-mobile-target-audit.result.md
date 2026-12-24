# G96 Result — Garage & Shop Mobile Layout (`360x640`) & `>= 44 px` Touch-Target Audit

- **Backlog item:** G96 (`Starter.client.luau`, `ShopCardHelper.luau`, `tests/test_shop_ui.luau`, `tests/test_ui_contracts.luau`)
- **Status:** DONE (offline checks pass; live Roblox Studio / device emulator visual inspection not run)

## Audit Findings & Changes Made
- [src/client/Starter.client.luau](../../../src/client/Starter.client.luau):
  - Removed the stale top-level `local P = UiKit.PALETTE` cache and subscribed to `UiKit.onPaletteChanged` so `HelpButton`, an open `Welcome` card (`card`, `stroke`, `Badge`, `Title`, `Body` scrollbar, `tagline`, step cards/badges/labels, `hint`, `Go`), and `DriveHint` refresh live when the colorblind palette toggles, while `pop()` reads `UiKit.PALETTE.SUCCESS_TEXT`.
  - Enforced `>= 14 px` readable text across `StarterUi` on `360x640` mobile: clamped `LoadingHelper.welcomeLayout` `bodySize` (13 on compact) and `hintSize` (12 on compact) via `UiKit.enforceMinBodyText(...)` on initial render and `refreshLayout()`, set `titleLimit.MinTextSize = UiKit.MIN_BODY_TEXT` (`14`), bumped `Badge` (`32x26`, `TextSize = 14`), step number pills (`24x24`, `TextSize = 14`), and raised `DriveHint` minimum `TextSize` clamp from `12` to `UiKit.MIN_BODY_TEXT` (`14`).
  - Hardened `360x640` wrapping/clearance and `>= 44 px` targets: added `go.TextWrapped = true`, `goPad` (`8 px` left/right), `helpLimit` (`MinSize = Vector2.new(44, 44)`), `DriveHint` `AutomaticSize = Enum.AutomaticSize.Y` with `UIPadding` and `MaxSize = Vector2.new(440, 80)`, and preserved `UiKit.fit`, `UiKit.enforce`, `UiKit.focusOnOpen`, `UiKit.closeOnB`, `Body.Selectable = false`, and `LoadingHelper.welcomeLayout` metrics.
- [src/client/ShopCardHelper.luau](../../../src/client/ShopCardHelper.luau):
  - Added `ShopCardHelper.MIN_TEXT_SIZE = UiKit.MIN_BODY_TEXT` (`14`) alongside `ShopCardHelper.MIN_TOUCH_TARGET = 44`.
  - Added `detailText` (`"$price  ·  Owned: ..."`), `statusNote` (`Owned` / unlock requirement / shortfall / `Buy`), and `ShopCardHelper.describeCard(cardState, blurb)` for consistent card descriptions with trimmed blurbs, and updated `detailColor` to use WCAG AA tokens (`P.SUCCESS_TEXT` when owned, `P.WARN_TEXT` when short).
  - Extended `ShopCardHelper.summarizeVisible` with `isFiniteNumber` NaN guards, `canReset`, and `resetText` (`Strings.t("SHOP_FILTER_RESET")` when a non-`"all"` filter matches `0` items).
  - Added `ShopCardHelper.filterChipWidth(filterKey, compact)` and `ShopCardHelper.mobileMetrics(viewportW, viewportH)` returning `>= 44 px` touch targets (`filterBarHeight`, `filterChipHeight`, `resetButtonWidth`, `resetButtonHeight`, `pinButtonSize`, `buyButtonWidth`, `buyButtonHeight`) and `>= 14 px` `minTextSize` validated against `UiKit.fitRect` at `360x640`, `640x360`, and `1920x1080`.
- [tests/test_shop_ui.luau](../../../tests/test_shop_ui.luau) & [tests/test_ui_contracts.luau](../../../tests/test_ui_contracts.luau):
  - Extended `test_shop_ui.luau` (Section 7) with `mobileMetrics` (`360x640`, `640x360`, `1920x1080`), `filterChipWidth >= 44 px`, `summarizeVisible` reset CTA & NaN guards, `describeCard` / `detailText` / `statusNote`, live colorblind palette updates, and `init.client.luau` Shop filter/reset/Pin/Close `>= 44 px` & `>= 14 px` checks.
  - Extended `test_ui_contracts.luau` (Section 12) verifying `Starter.client.luau` (`360x640` fit, `>= 44 px` `Go`/`HelpButton`, `>= 14 px` text, wrapping/auto-size, live palette), `ShopCardHelper` + `init.client.luau` Shop filter/empty reset `>= 44 px` & `>= 14 px`, and `GarageInspect.luau` `360x640` `UiKit.fit`, `UiKit.enforce`, `UiKit.onPaletteChanged`, and `>= 44 px` empty/error/Close buttons.
- **Read-only Scope Notes (`init.client.luau` & `GarageInspect.luau`, not modified):**
  - Shop (`init.client.luau`) and Garage (`GarageInspect.luau`) panels already fit within `360x640` via `UiKit.fit`/`UiKit.enforce` and use `44 px` heights on `ShopFilterBar`, filter chips, `ResetFilter`, `Pin`, `Buy`, `Close`, and Garage `RefreshButton`/`RetryButton`. Secondary badge/chip text constraints in those out-of-scope files (`ShopCount` `12`, `chipLimit` `13`, `RarityBadge` `11`, `KindTag` `12`, `GarageInspect` `Turn*Btn` `13`, swatches `11-12`) remain below `14 px` and were left untouched per ticket file scope.

## Checks
- `stylua` on `src/client/Starter.client.luau`, `src/client/ShopCardHelper.luau`, `tests/test_shop_ui.luau`, `tests/test_ui_contracts.luau` -> exit `0`
- `stylua --check src` -> exit `0`
- `selene src/client/Starter.client.luau src/client/ShopCardHelper.luau` -> exit `0` (`0 errors, 0 warnings, 0 parse errors`)
- `python -u tools/run_tests.py --require-types` -> exit `0` (`compile: 382 ok, 0 failed`, `require cycles: 0`, `types: 0 new`, `163/163` test suites `PASS`)

## Not Verified
- Live Roblox Studio / mobile device emulator visual check at `360x640` and `640x360`.
