# UI Color Contrast & Colorblind-Safe Audit (`G30`)

WCAG 2.1 Level AA audit (`>= 4.5:1` minimum contrast for normal text and button label pairs) across every `UiKit.PALETTE` surface, text, and action color token in `src/client/UiKit.luau` and `src/client/UiSkin.client.luau`.

## Findings & Fixes (Standard Palette)

| Token Pair | Before RGB | Before Ratio | After RGB | After Ratio | Status |
|---|---|---|---|---|---|
| `TEXT` on `GREEN` (button fill) | `(50, 140, 80)` | `3.87:1` (FAIL) | `(34, 126, 66)` | `4.72:1` | Fixed (AA Pass) |
| `TEXT` on `AMBER` (button fill) | `(215, 145, 45)` | `2.43:1` (FAIL) | `(166, 92, 16)` | `5.25:1` | Fixed (AA Pass) |
| `BLUE` button fill (`TEXT` on `BLUE`) | `(60, 110, 170)` | `4.84:1` | `(54, 106, 168)` | `5.15:1` | Hardened (AA Pass) |
| `MUTED` on `ROW_ACTIVE` | `(175, 182, 196)` | `5.01:1` | `(182, 190, 204)` | `5.44:1` | Tuned (AA Pass) |
| `ERROR` on `ROW_ACTIVE` | `(255, 140, 130)` | `4.53:1` | `(255, 148, 138)` | `4.86:1` | Hardened (AA Pass) |
| Status text on dark panels (`INK`..`ROW_ACTIVE`) | Used `GREEN`/`AMBER`/`BLUE` directly | `1.94..4.27:1` (FAIL) | Added `SUCCESS_TEXT`, `INFO_TEXT`, `WARN_TEXT` | `4.72..14.1:1` | Fixed (AA Pass) |

## All Dark Surface Matrix (Standard Palette, Verified `>= 4.5:1`, `0` Failures)
- Surfaces: `INK` `(24,28,36)`, `CARD` `(36,41,52)`, `ROW` `(46,52,66)`, `ROW_ALT` `(44,50,64)`, `ROW_ACTIVE` `(48,66,92)`, `TRACK` `(20,23,30)`
- Foregrounds: `TEXT` `(246,246,240)`, `MUTED` `(182,190,204)`, `GOLD` `(255,205,60)`, `ERROR` `(255,148,138)`, `SUCCESS_TEXT` `(106,222,146)`, `INFO_TEXT` `(132,194,255)`, `WARN_TEXT` `(255,196,88)`
- Action Fills (`TEXT` foreground) & Gold Chip (`ON_GOLD` `(24,28,36)` on `GOLD`): every pair exceeds `4.5:1` AA (`4.72:1`–`16.53:1`).

## Colorblind-Safe Palette (`UiKit.COLORBLIND_PALETTE`)
- Uses Okabe-Ito-inspired hue separation to eliminate red-green ambiguity for deuteranopia/protanopia/tritanopia:
  - `GREEN` -> Teal Cyan `(0, 124, 116)` (`TEXT` ratio `4.90:1`)
  - `RED` -> Vermilion `(174, 52, 38)` (`TEXT` ratio `5.45:1`)
  - `BLUE` -> Cerulean `(34, 104, 174)` (`TEXT` ratio `5.25:1`)
  - `AMBER` -> Burnt Orange `(176, 84, 14)` (`TEXT` ratio `5.32:1`)
  - `SUCCESS_TEXT` `(104, 226, 210)` & `ERROR` `(255, 172, 118)` cleanly separated in luminance and blue-orange channel.
- Toggled via `Client_ColorblindSafe` attribute (`UiKit.setColorblindSafe`) and live-applied across existing GUIs in `UiSkin.client.luau`.
- Automated regression test: [tests/test_ui_contrast.luau](../tests/test_ui_contrast.luau) fails CI if any foreground/surface/button contrast pair drops below `4.5:1`.
