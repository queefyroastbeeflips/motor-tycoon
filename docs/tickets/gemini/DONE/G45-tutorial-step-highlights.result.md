# G45 Result — Tutorial Step Highlights

- **Status:** DONE
- **Changed files:**
  - `src/client/GuideHelper.luau` (step/card ordering helpers, `outlinePulse(elapsed, reducedMotion, baseThickness?)`, `syncOutline`, `highlightTarget`)
  - `src/client/Guide.client.luau` (wired `GuideHelper` and `Motion.isReduced` for card strokes and `GuideHighlightRing`)
  - `tests/test_guide.luau` (added tests for step ordering, reduced-motion invariant highlight vs active sine pulse, and static `Guide.client.luau` wiring)
- **Verification:**
  - `stylua --check src` -> exit `0`
  - `selene src` -> `0 errors, 0 warnings, 0 parse errors`
  - `python -u tools/run_tests.py --require-types` -> `compile: 294 ok, 0 failed`, `require cycles: 0`, `types: 0 new`, `PASS test_guide.luau`, `PASS test_motion.luau`
