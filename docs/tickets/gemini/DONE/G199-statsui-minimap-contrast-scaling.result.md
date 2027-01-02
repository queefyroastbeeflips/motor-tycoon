# G199 Result: `StatsUi` & `Minimap` Badge/Title Contrast & `PreferredTextSize = Largest` (`1.4x`) Headroom

## Changes
- `src/client/StatsUi.client.luau`:
  - Scaled `createBadgeCard` vertical layout (`nameH`, `progH`, `lockPill.Size`, `descLbl` span, `track` anchor offset) using `UiKit.textScale()` so `360x640` 2-column badge cards expand cleanly up to `1.4x` without clipping title, description, or progress text.
  - Raised locked fallback badge emblem opacity (`TextTransparency = 0.15` vs `0.55`) to preserve contrast on `CARD`/`TRACK`.
  - Scaled `showBadgeToast` banner/title/subtitle heights, `badgeSummary` height (`+ TextWrapped = true`), `addMessageRow` height, and `titleRowH` (`+ row.TextWrapped = true`) for `1.4x` `Largest` headroom.
- `src/client/Minimap.client.luau`:
  - Updated `applyTextScale()` to grow `north.Size` (`max(16, northPx+4) x max(14, northPx+3)`) and `zoneBadge.Size` height (`max(clearance.zoneBadge.height, zonePx+4)`) dynamically when `PreferredTextSize = Largest` (`1.4x`) pushes `zonePx` / `northPx` above `14 px`.
- `tests/test_badges_ui.luau` & `tests/test_minimap.luau`:
  - Added contrast checks (`>= 4.5:1`) across both Standard and Colorblind Safe palettes and regression assertions for `1.4x` container/text sizing.

## Verification
- `stylua --check src tests`: 0 failures.
- `selene src`: 0 errors, 0 warnings.
- `luau-compile` + `luau` subset suite (`tests/test_badges_ui.luau`, `tests/test_minimap.luau`, `tests/test_ui_contrast.luau`, `tests/test_ui_contracts.luau`): all 4 suites PASS.
