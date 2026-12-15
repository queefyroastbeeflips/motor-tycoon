# Result: G30 — Colorblind-Safe Palette & WCAG AA Contrast Audit

- **Status:** DONE (`stylua`, `selene`, `luau-compile`, and `test_ui_contrast.luau` passed)
- **Changes:**
  - Audited every foreground, surface, and button token in [src/client/UiKit.luau](../../../src/client/UiKit.luau); hardened `GREEN` (`4.72:1`), `AMBER` (`5.25:1`), `BLUE` (`5.15:1`), `MUTED`, `ERROR`, and added `SUCCESS_TEXT`, `INFO_TEXT`, `WARN_TEXT` so every dark-surface and button pair meets WCAG 2.1 AA (`>= 4.5:1`, `0` failures).
  - Added Okabe-Ito-based `UiKit.COLORBLIND_PALETTE` + `Client_ColorblindSafe` live toggle helpers (`setColorblindSafe`, `isColorblindSafe`, `activePalette`, `onPaletteChanged`, `contrastRatioRgb`).
  - Wired live retinting on `Client_ColorblindSafe` attribute change inside [src/client/UiSkin.client.luau](../../../src/client/UiSkin.client.luau).
  - Documented findings, before/after contrast ratios, and colorblind tokens in [docs/UI_AUDIT.md](../../../docs/UI_AUDIT.md).
  - Created [tests/test_ui_contrast.luau](../../../tests/test_ui_contrast.luau).
- **Checks:** `stylua --check src/client/UiKit.luau src/client/UiSkin.client.luau`, `selene` (0 errors/warnings), full `run_tests.py --require-types` pending after `G35`.
