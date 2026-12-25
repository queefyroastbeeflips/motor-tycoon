# G139 Result — `ExploreHud`, `LapTimer`, `RegionWelcome` & `HappeningBanner` Phone `360x640` / `640x360` Clearance & Live Palette Extension

**Status:** Complete  
**Date:** 2026-12-25  
**Scope:** `src/client/ExploreHud.client.luau`, `src/client/LapTimer.client.luau`, `src/client/RegionWelcome.client.luau`, `src/client/HappeningBanner.client.luau`, `tests/test_region_welcome.luau`, `tests/test_happening_ui.luau`, `tests/test_ui_contrast.luau`, `docs/tickets/gemini/DONE/G139-mobile-hud-clearance-palette.result.md`

## Audit & Fixes

- **`src/client/ExploreHud.client.luau`**:
  - Bound `layoutChip()` to `Workspace.CurrentCamera`, `ViewportSize`, and `GuiService:GetPropertyChangedSignal("PreferredTextSize")` so `ExploredLabel` initializes and updates immediately below `MinimapRing` (`y = 14 + minimapSize + 6`: `140` on `360x640`, `120` on `640x360`, `190` on desktop) and stays clear of `WeeklyBoardHelper.rightDockTopY` (`176` / `156` / `226`).
  - Narrowed `360x640` chip width (`math.clamp(view.X - 236, 120, 148)` -> `124 px`, `x = 222..346`) so it clears the `Guide` portrait tutorial overlay (`x <= 214`), and set `140 px` on `640x360` (`x = 486..626`).
  - Enabled `TextScaled = true`, `TextTruncate = Enum.TextTruncate.AtEnd`, `UIPadding`, `UITextSizeConstraint` (`MinTextSize = UiKit.MIN_BODY_TEXT`, `MaxTextSize = math.max(UiKit.MIN_BODY_TEXT, UiKit.fontSize(16))`), `Active = false`, `Selectable = false`, and added a `UIStroke` synced via `applyPalette()` + `UiKit.onPaletteChanged(applyPalette)`. Zero tweens (`Motion.isReduced` compliant by construction).

- **`src/client/LapTimer.client.luau`**:
  - Raised `UITextSizeConstraint.MinTextSize` from `11` to `UiKit.MIN_BODY_TEXT` (`14 px`) with `MaxTextSize = math.max(UiKit.MIN_BODY_TEXT, UiKit.fontSize(18))`, added `UIPadding`, `TextTruncate = Enum.TextTruncate.AtEnd`, `Active = false`, `Selectable = false`, and a `UIStroke` synced in `applyPalette()` via `UiKit.onPaletteChanged(applyPalette)`.
  - Added narrow `360x640` phone placement (`view.X < 500`, `AnchorPoint = (0, 0)`, `x = 15..216`, `y = 104..140`) so `LapTimer` no longer overlaps `MinimapRing` (`x = 226..346`) or `ExploreHud` (`x = 222..346`), while keeping `640x360` centered at `y = 104` (`x = 210..430`, clear of `MenuToggle`, `ObjectiveLine`, `MinimapRing`, `WeatherChip`, `ExploreHud`, `DriveHud`, and `HudBar`). Bound to `ViewportSize`, `CurrentCamera`, and `PreferredTextSize`. Zero tweens.

- **`src/client/RegionWelcome.client.luau`**:
  - Replaced static top-center `y = 52`, `0.8` width placement (which overlapped `MinimapRing` on `360x640` and `MenuToggle`/`MinimapRing`/`NightWreckMarker` on `640x360`) with responsive `layoutBanner()` bound to `ViewportSize`, `CurrentCamera`, and `PreferredTextSize` (before the `while true do` loop):
    - `360x640`: `x = 15..172`, `y = 144..198` (clears `UiKit.safeAreaInsets`, `MenuToggle`, `LapTimer`, `MinimapRing`, `ExploreHud`, `WeatherChip`, right boards `x >= 174`, and `DailyChip` `y >= 205`).
    - `640x360`: `x = 26..240`, `y = 146..190` (clears `UiKit.safeAreaInsets`, `MenuToggle`, `LapTimer`, `DriveHud`, column-2 right boards, `DailyChip`, and `HudBar`).
    - Tablet/desktop: centered cleanly (`y = 96` below `1100 px`, `y = 52` on desktop).
  - Enabled `TextWrapped = true`, `TextScaled = true`, `TextTruncate = Enum.TextTruncate.AtEnd`, `UIPadding`, `UITextSizeConstraint` (`MinTextSize = UiKit.MIN_BODY_TEXT`), `Active = false`, `Selectable = false`, and `UIStroke` synced via `UiKit.onPaletteChanged(applyPalette)`. Zero tweens.

- **`src/client/HappeningBanner.client.luau`**:
  - Replaced full-center `0.9` width `y = 4` placement (which overlapped `MinimapRing` on `360x640` and `WeatherChip`/`MinimapRing` on `640x360`) with responsive `layoutBanner()`:
    - `360x640`: `x = 15..215`, `y = 4..48` (clears `UiKit.safeAreaInsets`, `MinimapRing` `x >= 226`, `MenuToggle` `y >= 56`, and `ObjectiveLine` `y >= 62`).
    - `640x360`: `x = 26..358`, `y = 4..48` (clears `UiKit.safeAreaInsets`, `WeatherChip` `x >= 370`, `MinimapRing` `x >= 526`, `MenuToggle`, and `ObjectiveLine`).
    - Intermediate `< 1220 px` docks left clear of `WeatherChip` + `MinimapRing`; `>= 1220 px` centers cleanly.
  - Enabled `TextWrapped = true`, `TextScaled = true`, `TextTruncate = Enum.TextTruncate.AtEnd`, `UIPadding`, `UITextSizeConstraint` (`MinTextSize = UiKit.MIN_BODY_TEXT`), `Active = false`, `Selectable = false`, and `UIStroke` synced via `UiKit.onPaletteChanged(applyPalette)`. Zero tweens.

- **Tests**:
  - `tests/test_region_welcome.luau`: Extended with `RegionWelcome` `360x640` / `640x360` safe-area & sibling HUD clearance assertions, `>= 14 px` / wrapped / scaled / non-modal checks, zero-tween check, and live `UiKit.setColorblindSafe(true/false)` contrast checks.
  - `tests/test_happening_ui.luau`: Extended with `HappeningBanner` `360x640` / `640x360` safe-area & sibling HUD clearance assertions, `>= 14 px` / wrapped / scaled / non-modal checks, zero-tween check, and live `UiKit.setColorblindSafe(true/false)` contrast checks.
  - `tests/test_ui_contrast.luau`: Added G139 audit covering all 4 scripts (`ExploreHud`, `LapTimer`, `RegionWelcome`, `HappeningBanner`) for `360x640` & `640x360` clearance, `>= 14 px` typography, zero tweens, and live `UiKit.onPaletteChanged` + `UiKit.setColorblindSafe(true/false)` token updates (`INK`, `TEXT`, `GOLD`).

## Verification

- `stylua` on all 7 changed `.luau` files & `stylua --check src`: PASS (`exit 0`).
- `selene` on `ExploreHud.client.luau`, `LapTimer.client.luau`, `RegionWelcome.client.luau`, `HappeningBanner.client.luau`: PASS (`0 errors, 0 warnings, 0 parse errors`).
- `python tools/run_tests.py --require-types`:
  - `compile: 382 ok, 0 failed`
  - `require cycles: 0`
  - All Luau tests including `test_region_welcome.luau`, `test_happening_ui.luau`, `test_ui_contrast.luau`, and `test_ui_contracts.luau`: PASS (every test printed `PASS`).
  - `types: 1 new` — strictly in concurrent/out-of-scope `src/client/MenuToggle.client.luau` (`TypeError: Expected this to be 'GuiObject', but got 'GuiButton?'`); `0` new type diagnostics in any G139-edited file.
