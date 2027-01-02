# G231 Result — `SkinSwatches`, `ShopCardHelper` & `StatsUi` Contrast & `360x640` `1.4x` Audit

## Summary
Audited WCAG text/chrome contrast and `360x640` `1.4x` wrapping across `SkinSwatches.luau`, `ShopCardHelper.luau`, and `StatsUi.client.luau`, upgrading all rarity tiers, decal accents, shop card stroke/icon fallbacks, badge card locks, and compact stats grids across Standard and Colorblind Safe palettes.

## Changes
- `src/client/SkinSwatches.luau`:
  - Raised `RARITY_RGB` / `COLORBLIND_RARITY_RGB` tiers `0..6` to `>= 4.5:1` on `INK`/`CARD` and `>= 3.0:1` chrome on `ROW`, replaced `plate_founder` raw RGBs with `UiKit` tokens, brightened low-contrast decals (`decal_twotone_roof`, `decal_guild_emblem`) to `>= 4.5:1` with live Colorblind Safe accent sync, updated `readableTextOn` mid-tone white/black fallback, guarded `glowColor` via `UiKit.meetsChromeContrast`, and added `FinishTag` width + `DecalPickerRow` padding.
- `src/client/ShopCardHelper.luau`:
  - Guarded `computeCardState` strokes and icon accents with `UiKit.meetsChromeContrast` / `meetsTextContrast` (falling back to `SUCCESS_TEXT`/`WARN_TEXT`/`GOLD`), widened `filterChipWidth`, scaled `resetButtonWidth`/`pinButtonSize`, and added `1.4x` compact row headroom in `scaledRowHeight`.
- `src/client/StatsUi.client.luau`:
  - Replaced low-contrast `pal.ROW` strokes with `pal.MUTED`, guarded badge/lock strokes with `meetsChromeContrast`, switched compact stats summary grids (`< 460 px`) from 3 columns to 2 (`applyStatsGridMetrics`), left-aligned locked badge icons to clear `lockPill`, expanded `1.4x` header/card/toast/row heights with `TextWrapped = true`, and added `12 px` scroll bottom padding.
- `tests/test_skin_swatches.luau`, `tests/test_badges_ui.luau`, `tests/test_ui_contrast.luau`: Added `G231` contrast and layout checks.

## Verification
- `stylua --check src tests`: exit `0`.
- `selene src`: `0 errors`, `0 warnings`, `0 parse errors`.
- `python -u tools/run_tests.py --require-types`: `compile: 382 ok, 0 failed`, `require cycles: 0`, `types: 0 new`, all tests passed (`PASS test_skin_swatches.luau`, `PASS test_badges_ui.luau`, `PASS test_ui_contrast.luau`, `PASS test_shop_ui.luau`).
