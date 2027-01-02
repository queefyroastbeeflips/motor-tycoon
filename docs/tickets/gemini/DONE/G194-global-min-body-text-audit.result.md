# G194 Result — Global `src/client/` `MIN_BODY_TEXT` & `MIN_READABLE_TEXT` Audit

- Status: DONE
- Files changed:
  - `src/client/UiKit.luau`
  - `tests/test_ui_contracts.luau`
- Summary:
  - Raised the deprecated `UiKit.MIN_READABLE_TEXT` compatibility alias in `src/client/UiKit.luau` to `UiKit.MIN_BODY_TEXT` (14 px).
  - Audited every module and script across `src/client/*.luau` and added a global regression invariant in `tests/test_ui_contracts.luau` verifying zero remaining `MIN_READABLE_TEXT` callers, zero `initPal` load-time palette caches, and `UiKit.MIN_BODY_TEXT >= 14`.
- Verification:
  - `stylua --check src/client/UiKit.luau tests/test_ui_contracts.luau`: exit 0.
  - `run_subset.py tests/test_ui_contracts.luau tests/test_ui_contrast.luau`: `compile: 7 ok`, `PASS tests/test_ui_contracts.luau`, `PASS tests/test_ui_contrast.luau`.
