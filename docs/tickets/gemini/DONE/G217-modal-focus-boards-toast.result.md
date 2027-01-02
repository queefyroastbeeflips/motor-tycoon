# G217 Result: ComebackPopup, PassToast, CarShowBoard, WeeklyBoard, and EventResult

## Changes
- **ComebackPopup Modal & Focus Hygiene (`src/client/ComebackPopup.client.luau`):**
  - Added dimmed `ModalBackdrop` (`TextButton`, `Active = true`, `Selectable = false`, `ZIndex = 1`) behind `card` (`ZIndex = 2`), syncing its `Visible` state and live `pal.INK` fill in `applyPalette()` and closing on backdrop click.
  - Added `lastExternalFocus` capture on open and deferred restore on close (if still a descendant of `PlayerGui` and focus was not claimed elsewhere), while keeping `UiKit.focusOnOpen` and `UiKit.closeOnB` registered once outside `show()`.
  - Raised `UITextSizeConstraint.MinTextSize` from `12` to `UiKit.MIN_BODY_TEXT` (`14`), added `TextTruncate.AtEnd`, and scaled title height / body offset proportionally at `1.4x` so text never clips above the OK button.
- **PassToast Phone & 1.4x Clearance (`src/client/PassToast.client.luau`):**
  - Added `UITextSizeConstraint` (`MinTextSize = UiKit.MIN_BODY_TEXT`, `MaxTextSize = math.max(UiKit.MIN_BODY_TEXT, UiKit.fontSize(15))`) and `TextTruncate.AtEnd`.
  - Updated `toastSize` and `applyTextScale()` to dock left-aligned clear of `MinimapRing` (`x >= 226`) and above `RegionWelcome` (`y >= 144`) on `< 520 px` narrow viewports (`360x640`), and center below `CosmeticNext` on wide viewports.
- **Right Boards 1.4x & Camera Cleanup (`CarShowBoard.client.luau`, `WeeklyBoard.client.luau`, `EventResult.client.luau`):**
  - Added `UITextSizeConstraint` (`MinTextSize = UiKit.MIN_BODY_TEXT`), `TextTruncate.AtEnd`, and clean `sizeConn:Disconnect()` camera rebinders in all three boards.
  - Updated `priorHeights` fallback minimum heights in `WeeklyBoard.client.luau` and `EventResult.client.luau` to scale with `UiKit.textScale()` so stacked boards clear each other before Roblox layout settles.
  - Verified zero raw `Color3.fromRGB` literals across all five files.
- **Tests Added:** Added `G217` checks in `tests/test_pass_toast.luau`, `tests/test_car_show.luau`, and `tests/test_weekly_board.luau`.

## Verification
- `stylua --check src tests` passed.
- `selene src` passed (`0 errors`, `0 warnings`).
- `python -u tools/run_tests.py --require-types` passed (`382 ok, 0 failed`, `0 new` type errors, all test suites passed).
