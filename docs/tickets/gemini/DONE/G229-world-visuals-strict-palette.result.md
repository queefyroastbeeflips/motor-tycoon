# G229 Result — TowPrompts, PartDress, Visuals & WorldArt `--!strict`, Lighting `ReducedMotion` & Signage Sync

## Summary
Upgraded `TowPrompts.client.luau`, `PartDress.luau`, `Visuals.client.luau`, and `WorldArt.client.luau` to `--!strict`, added reactive `ReducedMotion` gating on `Visuals` post-processing (`BloomEffect`/`SunRaysEffect`), and wired `WorldArt` signage/status Neon indicators onto live `UiKit.PALETTE` updates via `PartDress` `paletteKey` specs.

## Changes
- `src/client/TowPrompts.client.luau`: Added `--!strict` and strict `ProximityPrompt` reach narrowing; audited zero `Color3.fromRGB` literals or animation loops.
- `src/client/PartDress.luau`: Added `--!strict`, exported `PieceSpec` (with optional `paletteKey: string?`), typed internal state, and returned `entry.parts` from `PartDress.add` so callers can recolor palette-linked props live.
- `src/client/Visuals.client.luau`: Added `--!strict`, typed `effect()` return (`PostEffect?`), and added `syncReducedMotion()` gating `softGlow`/`sunShafts` via `Motion.isReduced(player)` across `ReducedMotionEnabled`, `Setting_reducedMotion`, and `ReducedMotion` signals (preserving global 3D scene `Lighting` colors).
- `src/client/WorldArt.client.luau`: Added `--!strict`, typed all prop dressing builders and options, registered warning placards, garage header trim, safety strips/posts (`GOLD`), and active status lamps (`SUCCESS_TEXT`) via `paletteParts` in live `applyPalette()`, while preserving physical PBR prop material colors (`STEEL`, `DARK`, `RUST`, `LAMP`, `GLASS`, `CREAM`, `CORK`, `AMBER_BEACON`, `STALLS`, `SHOP_AWNING`).
- `tests/test_ui_contracts.luau`, `tests/test_ui_contrast.luau`, `tests/test_winch_ui.luau`: Added `G229` `--!strict`, `ReducedMotion` `Visuals` guard, and `WorldArt` signage `paletteKey` assertions.

## Verification
- `stylua --check src tests`: exit `0`.
- `selene src`: `0 errors`, `0 warnings`, `0 parse errors`.
- `luau-compile` & `luau-lsp analyze` (on all 4 files): `0` errors.
- `python -u tools/run_tests.py --require-types`: `compile: 382 ok, 0 failed`, `require cycles: 0`, `types: 0 new`, all tests passed (`PASS test_ui_contracts.luau`, `PASS test_ui_contrast.luau`, `PASS test_winch_ui.luau`).
