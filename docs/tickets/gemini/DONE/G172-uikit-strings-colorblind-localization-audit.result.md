# G172: UiKit & Strings Offline Colorblind/Contrast & Localization Completeness Audit

- **Ticket:** `G172`
- **Status:** Complete
- **Files Changed:**
  - `src/client/UiKit.luau`
  - `src/client/Strings.luau`
  - `tests/test_strings.luau`
  - `tests/test_ui_contrast.luau`

## Summary of Fixes
1. **`UiKit.luau`:**
   - Raised `PALETTE_RGB.RED` (`{150, 55, 55}` -> `{182, 62, 62}`) and `COLORBLIND_RGB.RED` (`{174, 52, 38}` -> `{186, 58, 42}`) so all semantic button/stroke accents (`GOLD`, `GREEN`, `BLUE`, `AMBER`, `RED`) clear BOTH `>= 3.0:1` WCAG AA non-text UI component contrast against `INK` (`3.05:1` std / `3.09:1` cb) and `>= 4.5:1` AA text contrast under `TEXT` (`5.17:1` std / `5.29:1` cb).
   - Exported `UiKit.contrastRatioColor3(a, b)` for runtime/test `Color3` contrast verification and hardened `UiKit.fontSize(base)` against non-finite inputs.
2. **`Strings.luau`:**
   - Audited all `405` static `Strings.t` / `Strings.fmt` calls across `src/` against all `492` keys defined in `Strings.TEXT` (`0` missing keys), added `Strings.has(key)`, and wrapped `Strings.fmt` with a `pcall(string.format, ...)` template fallback.
3. **Tests:** Added G172 non-text UI contrast (`>= 3.0:1`), `contrastRatioColor3`, `Strings.has`, format safety, and full `ALL_CLIENT_SOURCES` localization completeness assertions to `tests/test_strings.luau` and `tests/test_ui_contrast.luau`.
