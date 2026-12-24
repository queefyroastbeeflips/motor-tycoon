# G95 Result — Right-HUD & Popup Live Palette / Reduced-Motion Audit

- **Backlog item:** G95 (`CarShowBoard`, `EventResult`, `WeeklyBoard`, `ComebackPopup`, `PassToast` live `UiKit.PALETTE` sync, WCAG AA semantic contrast, `ComebackPopup` focus/B-close connection & tween cleanup, and `WeeklyBoard` G93 non-modal contract preservation)
- **Status:** DONE (offline checks pass; live Studio toggle verification not run)

## Changes Made
- `src/client/CarShowBoard.client.luau`:
  - Removed stale load-time `local P = UiKit.PALETTE` cache and added `applyPalette()` subscribed to `UiKit.onPaletteChanged` reading live `local pal = UiKit.PALETTE` (`pal.CARD` background, `pal.TEXT` foreground, `pal.GOLD` `UIStroke`), while marking `label.Active = false` and `label.Selectable = false` and preserving `WeeklyBoardHelper.rightBoardOffsetY` docking and `Strings` usage.
- `src/client/EventResult.client.luau`:
  - Removed stale load-time `local P = UiKit.PALETTE` cache and added `applyPalette()` subscribed to `UiKit.onPaletteChanged` reading live `local pal = UiKit.PALETTE` (`pal.CARD` background, `pal.TEXT` foreground, `pal.GOLD` `UIStroke`), while marking `label.Active = false` and `label.Selectable = false` and preserving `WeeklyBoardHelper.rightBoardOffsetY` docking.
- `src/client/WeeklyBoard.client.luau`:
  - Removed stale load-time `local P = UiKit.PALETTE` cache and added `applyPalette()` subscribed to `UiKit.onPaletteChanged` reading live `local pal = UiKit.PALETTE` (`pal.CARD` background, `pal.TEXT` foreground, `pal.GOLD` `UIStroke`), preserving G93 non-modal contracts (`label.Active = false`, `label.Selectable = false`, `label.TextSize = 14`) and `WeeklyBoardHelper.rightBoardOffsetY` docking.
- `src/client/ComebackPopup.client.luau`:
  - Removed stale load-time `local P = UiKit.PALETTE` cache and added `applyPalette()` subscribed to `UiKit.onPaletteChanged` reading live `local pal = UiKit.PALETTE` (`pal.INK` card, `pal.GOLD` stroke/title/button fill, `pal.TEXT` body, `pal.ON_GOLD` button text for >= 4.5:1 AA contrast on gold).
  - Moved `UiKit.focusOnOpen(card, ...)` and `UiKit.closeOnB(card)` out of `show()` so they register once at startup instead of leaking duplicate connections/actions on repeated `show()` calls; synced `gui.Enabled = card.Visible` with `card.Visible = false` initial state and `ok.Activated` closing via `card.Visible = false` so `focusOnOpen` and `closeOnB` clean up reliably.
  - Added token-guarded `cancelSlideTween()` / `activeSlideTween` cleanup on close (`card.Visible = false`), `Setting_reducedMotion` changes, and repeated `show()` calls while honoring `Motion.isReduced(player)`.
- `src/client/PassToast.client.luau`:
  - Removed stale load-time `local P = UiKit.PALETTE` cache and added `applyPalette()` subscribed to `UiKit.onPaletteChanged` reading live `local pal = UiKit.PALETTE` (`pal.CARD` background and semantic accent tokens `GOLD` for Pass XP, `SUCCESS_TEXT` for Pass claims & Crew paid, `INFO_TEXT` for Skill rank-up & Quest step).
  - Extracted `showBannerToast(...)` to apply the active semantic palette token cleanly without duplicated timer/sizing blocks, marked `label.Active = false` / `label.Selectable = false`, and bumped `claimToken` when an XP toast fires so stale banner delays cannot hide a newer XP toast.
- `tests/test_ui_contrast.luau`:
  - Added G95 static contract checks verifying `CarShowBoard.client.luau`, `EventResult.client.luau`, `WeeklyBoard.client.luau`, `ComebackPopup.client.luau`, and `PassToast.client.luau` drop `local P = UiKit.PALETTE`, subscribe to `UiKit.onPaletteChanged`, define/invoke `applyPalette()`, read `local pal = UiKit.PALETTE` dynamically, use expected semantic tokens, avoid duplicate `UiKit.focusOnOpen`/`UiKit.closeOnB` calls and cancel `activeSlideTween` cleanly in `ComebackPopup`, and preserve G93 non-modal contracts on `WeeklyBoard`.

## Checks
- `stylua src/client/CarShowBoard.client.luau src/client/EventResult.client.luau src/client/WeeklyBoard.client.luau src/client/ComebackPopup.client.luau src/client/PassToast.client.luau tests/test_ui_contrast.luau` -> exit `0`
- `stylua --check src` -> exit `0`
- `selene src/client/CarShowBoard.client.luau src/client/EventResult.client.luau src/client/WeeklyBoard.client.luau src/client/ComebackPopup.client.luau src/client/PassToast.client.luau` -> exit `0` (`0 errors, 0 warnings, 0 parse errors`)
- `python -u tools/run_tests.py --require-types` -> exit `0` (`compile: 382 ok, 0 failed`, `require cycles: 0`, `types: 0 new`, 163/163 test suites `PASS`)

## Not Verified
- Live Roblox Studio visual toggle of Colorblind Mode and Reduced Motion while the right-HUD boards, ComebackPopup, and PassToast are displayed.
