# G209 Result: `IconSheet`, `BadgeHelper`, & `ShopCardHelper` Contrast-Checked Live `UiKit` Tokens

## Changes
- `src/client/IconSheet.luau`:
  - Imported `UiKit` and added `IconSheet.badgeBackgroundColor(locked)` reading live `UiKit.PALETTE.TRACK` / `UiKit.PALETTE.INK` (replacing raw `Color3.fromRGB(28, 31, 40)` and `Color3.fromRGB(32, 37, 48)` in `createIconBadge`).
  - Guarded icon badge `UIStroke` and `FallbackTag` colors via `UiKit.meetsChromeContrast` / `UiKit.meetsTextContrast` (falling back to `UiKit.PALETTE.GOLD` / `UiKit.PALETTE.TEXT` if a caller supplies a low-contrast accent).
- `src/client/BadgeHelper.luau`:
  - Replaced raw `Color3.fromRGB` `rgb(...)` visual constants with `buildVisuals()` backed by live `UiKit.PALETTE` and `UiKit.PALETTE_RGB` / `UiKit.COLORBLIND_RGB` tokens (`TEXT`, `GOLD`, `ROW_ALT`, `INK`, `ROW`, `TRACK`, `BLUE`, `MUTED`) and subscribed to `UiKit.onPaletteChanged`.
- `src/client/ShopCardHelper.luau`:
  - Replaced all four raw `Color3.fromRGB` constants (`ROW_OWNED_BG`, `ROW_LOCKED_BG`, `SHORT_BTN_BG`, `BADGE_BG`) with `syncPaletteTokens()` reading `UiKit.PALETTE.ROW_ACTIVE`, `CARD`, `TRACK`, and `INK` and updating live via `UiKit.onPaletteChanged`.
  - Updated `confirm` button mode in `buttonState()` to check `UiKit.meetsTextContrast(ON_GOLD, AMBER)` (falling back to `TEXT` on `AMBER` with a `GOLD` border) so `Confirm?` meets `>= 4.5:1` WCAG text contrast.
- `tests/test_icon_sheet.luau` & `tests/test_shop_ui.luau`:
  - Added G209 assertions verifying zero raw `Color3.fromRGB` literals across `IconSheet.luau`, `BadgeHelper.luau`, and `ShopCardHelper.luau`, live colorblind token updates, `BadgeHelper` `>= 4.5:1` title contrast across both palettes, and `ShopCardHelper` short-button `>= 4.5:1` text contrast.

## Verification
- `stylua --check src tests`: exit `0`.
- `selene src/client/IconSheet.luau src/client/BadgeHelper.luau src/client/ShopCardHelper.luau`: exit `0` (`0 errors, 0 warnings, 0 parse errors`).
- `python -u tools/run_tests.py --require-types`: full suite `163/163 PASS` (`382 ok` compile, `0` require cycles, `0` new type errors).
