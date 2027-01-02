# G236 Result — `init.client.luau` `--!strict`, Focus Rings & `Shop`/`Yard`/`Contracts`/`Codex` `1.4x` Polish

## Summary
Resolved all `--!strict` type diagnostics in `src/client/init.client.luau`, added shared `chromeAccentColor` contrast guards and `wireFocusRing` 3 px selection rings, and upgraded `ShopPanel`, `YardPanel`, `ContractPanel`, and `CodexPanel` for `360x640` `1.4x` wrapping and live palette sync.

## Changes
- `src/client/init.client.luau`:
  - Tightened strict types (`nextGhost` creation, numeric `GetAttribute` narrowing in `takenCells()`, `Shops.ShopItem` typing in `renderShop()`, `CurrentCamera` & `Origin` guards).
  - Added `chromeAccentColor` (`UiKit.meetsChromeContrast`) and `wireFocusRing` across `Shop`, `Yard`, `Contracts`, and `Codex`, plus `applyShopPalette()`, `applyYardPalette()`, `applyContractPalette()`, and `applyCodexPalette()`.
  - Fixed `360x640` `1.4x` `RarityBadge` vs `Pin` overlap in `ShopPanel`, expanded `ContractPanel` & `YardPanel` wrapped line heights, adapted `CodexPanel` grid to `2` columns on compact screens (`cols = if compact then 2 else 3`), preserved `codexScrollPad` `UIPadding`, and re-rendered visible `Codex`/`Yard` on `ViewportSize` changes.
- `tests/test_shop_ui.luau`: Added `G236` `--!strict`, `chromeAccentColor`, `wireFocusRing`, `apply*Palette()`, and compact Codex column checks.

## Verification
- `stylua --check src tests`: exit `0`; `selene src`: `0 errors`; `luau-compile` & `luau-lsp analyze`: `0` errors.
- `python -u tools/run_tests.py --require-types`: `compile: 382 ok, 0 failed`, `require cycles: 0`, `types: 0 new`, all tests `PASS`.
