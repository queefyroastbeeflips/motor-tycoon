# G48 Result — HUD Cash/XP Count-Up Animation Helper

- **Status:** DONE
- **Changed files:**
  - `src/client/HudCountUp.luau` (`MAX_DURATION = 0.4`, `computeDuration`, `setTarget`, `step`, skipping immediately under `reducedMotion` / `Motion.isReduced`)
  - `src/client/HudBar.luau` (wired `moneyCount` and `xpCount` steppers through `HudCountUp` + `Motion.isReduced()`)
  - `tests/test_hud_countup.luau` (verifies `<= 0.4 s` duration cap across tiny/huge deltas, monotonic count-up, mid-flight retargeting, instant skip/snap under reduced motion, and `HudBar.luau` wiring)
- **Verification:**
  - `stylua --check src` -> exit `0`
  - `selene src` -> `0 errors, 0 warnings, 0 parse errors`
  - `python -u tools/run_tests.py --require-types` -> `PASS test_hud_countup.luau`, `PASS test_hud_polish.luau`, `PASS test_motion.luau`, `types: 0 new`
