# G6 Result — UI consistency pass

- **Backlog item:** G6 (one palette and type scale in UiSkin and UiKit; replace one-off colours and fonts)
- **Status:** DONE (offline checks pass; Studio visual check needed)

## Changes Made
- `src/client/UiKit.luau`:
  - Added canonical `UiKit.PALETTE` (`INK`, `CARD`, `ROW`, `ROW_ALT`, `ROW_ACTIVE`, `TRACK`, `TEXT`, `MUTED`, `GOLD`, `GREEN`, `BLUE`, `AMBER`, `RED`, `DISABLED`), `UiKit.FONTS` (`TITLE`, `BOLD`, `BODY`, `REGULAR`), `UiKit.TYPE_SCALE` (`TITLE=20`, `HEADING=16`, `BODY=14`, `CAPTION=12`), and `UiKit.fontSize(base)`.
- `src/client/UiSkin.client.luau`:
  - Wired border stroke, font normalization (`SourceSans` -> `BODY`/`BOLD`), and `UITextSizeConstraint.MaxTextSize` (`UiKit.fontSize(TYPE_SCALE.TITLE)`) to `UiKit`.
- Replaced one-off dark ink/row/accent colors and raw `Enum.Font` / text sizes across `ConvoyUi`, `JobsUi`, `SettingsUi`, `StatsUi`, `AuctionUi`, `TradeUi`, `RollUi`, `DecorUi`, `PartsUi`, `PlotAccessUi`, `RouteUi`, `WinchUi`, `BuildUi`, `HudBar`, `HudDock`, `DailyChip`, `LapTimer`, `DriveHud`, and `init.client.luau` (`panelLook` + close buttons), preserving behaviour.
- `docs/UI_OVERHAUL.md`: documented the G6 consistency pass.

## Checks
- `stylua` on all 21 touched client files & `stylua --check src` -> exit `0`
- `luau-compile --null` on all 21 touched client files -> exit `0` (`7 KLOC`, `210 KB` bytecode)
- `python tools/run_tests.py --require-types` -> `compile: 270 ok, 0 failed`, `require cycles: 0`, `types: 0 new`, `64` existing tests `PASS` (exited `1` only on pre-existing untracked `tests/test_spawn_footprint.luau` missing Codex's `SpawnFootprint` module).

## Not Verified
- Visual appearance and theme consistency in Roblox Studio Play mode.
