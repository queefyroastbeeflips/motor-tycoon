# UI Audit Result (Gate 3, QA 51-54)

Offline code and layout-math audit across target viewports (`360x640` portrait phone, `640x360` landscape phone, `1920x1080` desktop), touch targets (`>= 44x44` px), gamepad focus (`SelectionGroup`, `SelectionBehavior = Stop`, `focusOnOpen`, `B` to close), and bottom-bar clearance (`CarryHud` + bottom buttons).

## Shared Layout Helper (`src/client/UiKit.luau`)
- **Finding:** `UiKit.fit` previously centered panels at `(0.5, 0, 0.5, 40)` with `Size (0.92, 0, 0.8, -24)` regardless of viewport, causing `420px`-tall and `520px`-tall panels (`StatsUi`, `SettingsUi`, `Codex`) to overlap `CarryHud` (`1, -64`, `y = 546..576` on `360x640`, `y = 266..296` on `640x360`). `UiKit.focusOnOpen` also lacked `SelectionGroup` / `SelectionBehavior = Stop` and `ScrollingFrame.Selectable = false`.
- **Fix:** `UiKit.fit` now tracks fitted frames and updates on `ViewportSize` / `CurrentCamera` changes:
  - `Y < 500` (`640x360`): `AnchorPoint (0.5, 1)`, `Position (0.5, 0, 1, -100)`, `Size (0.92, 0, 1, -108)` -> panel spans `y <= 260`, `6 px` clear above `CarryHud` (`266..296`), max height `252 px` (`>= MinSize 220`).
  - `X < 1530, Y >= 500` (`360x640`): `AnchorPoint (0.5, 1)`, `Position (0.5, 0, 1, -100)`, `Size (0.92, 0, 1, -198)` -> panel spans `y = [98..540]`, `6 px` clear above `CarryHud` (`546..576`) and clear of `toast`/`objective` (`12..92`).
  - `X >= 1530, Y >= 500` (`1920x1080`): centered `AnchorPoint (0.5, 0.5)`, `Position (0.5, 0, 0.5, 20)`, `Size (0.92, 0, 0.8, -24)`.
- `UiKit.focusOnOpen` now sets `SelectionGroup = true`, `SelectionBehaviorUp/Down/Left/Right = Enum.SelectionBehavior.Stop`, and disables `Selectable` on descendant `ScrollingFrame`s.

## Group A (G1): Shop, Contract Board, Settings, Stats, Codex, Daily Chip

| Surface | File | 44 px Targets | 360x640 | 640x360 | 1920x1080 | Gamepad (`SelectionGroup` / `B`) | Bottom Bar Clear |
|---|---|---|---|---|---|---|---|
| **Shop** | `src/client/init.client.luau` | Pass (`Close` 44x44, `Pin` 44x44, `Buy` 104x44, `UiKit.enforce`) | `331x360` (`y=180..540`) | `380x252` (`y=8..260`) | `380x360` (`y=380..740`) | Pass (`SelectionGroup` + `firstButton` + `DescendantAdded` restore + `ButtonB`) | Fixed (removed `compact` `1, -8` override over `CarryHud`; `toast.ZIndex = 10`) |
| **Contract Board** | `src/client/init.client.luau` | Pass (`Close` 44x44, `Deliver` 110x56, `UiKit.enforce`) | `331x330` (`y=210..540`) | `420x252` (`y=8..260`) | `420x330` (`y=395..725`) | Pass (`SelectionGroup` + `keep` restore on 1s tick + `ButtonB`) | Fixed (removed `compact` `1, -8` override over `CarryHud`) |
| **Settings** | `src/client/SettingsUi.client.luau` | Pass (`SettingsButton` 110x44, `Close` 44x44, `On/Off` 72x44, `+`/`-` 44x44, `Redeem` 84x44) | `331x442` (`y=98..540`, scrolls) | `360x252` (`y=8..260`, scrolls) | `360x520` (`y=300..820`) | Pass (`SelectionGroup`, `list.Selectable = false`, `focusOnOpen` -> first control, `closeOnB`) | Fixed (`UiKit.fit` clears `CarryHud`; `gui.DisplayOrder` toggles `6` only when open; label `TextScaled`+truncate) |
| **Stats** | `src/client/StatsUi.client.luau` | Fixed (`Close` 34x34 -> 44x44 at `1, -50`; title rows 34 -> 44 px) | `331x420` (`y=120..540`, scrolls) | `460x252` (`y=8..260`, unified `bodyScroll`) | `460x420` (`y=350..770`) | Fixed (`SelectionGroup`, `close.Name = "Close"`, fallback to `close`, `bodyScroll.Selectable = false`, `closeOnB`) | Fixed (`UiKit.fit` clears `CarryHud`; header `title`/`stats` no longer overlap at 360px) |
| **Codex** | `src/client/init.client.luau` | Fixed (`codexTabRow` 8x40px tabs -> horizontal `ScrollingFrame` of `44x44` tabs; added `44x44` `X` close button; tiles 96x46) | `331x380` (`y=160..540`, tabs scroll X) | `440x252` (`y=8..260`, all 8 tabs fit in 1 row) | `440x380` (`y=370..750`, all 8 tabs fit in 1 row) | Pass (`SelectionGroup`, `focusOnOpen` -> `Tab_all`, `ButtonB`) | Fixed (removed `compact` `1, -8` override; clears `CarryHud`) |
| **Daily Chip** | `src/client/DailyChip.client.luau` | N/A (display-only chip, auto-hides 12s) | `(12, 205)` `230x26` | `(12, 204)` `230x26` | `(12, 205)` `230x26` | N/A | Pass (clears `Stats` 100/240, `Sound` 152/292, `Settings` 256/344, `CarryHud`, `ConvoyChip`; added `TextScaled` + `UIPadding` + camera rebind) |

## Not Verified Offline (Needs Studio / Device QA 51-54)
- Live Studio playtest at `360x640`, `640x360`, and `1920x1080` (`RunUiAudit` attribute check, scrolling ergonomics, and visual inspection with `extra` HUD notes active).
- Physical gamepad D-pad traversal, `SelectionGroup` containment, and `ButtonB` closing across all Group A panels.
