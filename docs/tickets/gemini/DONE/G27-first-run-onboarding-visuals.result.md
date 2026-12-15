# Result: G27 — First-Run Onboarding Visuals

- **Status:** DONE (`stylua`, `selene src`, `luau-compile`, and offline `test_guide.luau` passed)
- **Changes:**
  - Extended [src/shared/Config/Guide.luau](../../../src/shared/Config/Guide.luau) with `Guide.FIRST_15_CARDS` (8 Session 1 milestones mapped to `docs/GAME_BIBLE.md` section 4), `Guide.cardForSession`, `Guide.motionBobOffset`, and `Guide.ringPulseScale`.
  - Updated [src/client/Guide.client.luau](../../../src/client/Guide.client.luau) with `GuideHighlightRing` world indicator around active `GuideTarget`, `UiKit.PALETTE` dark ink + gold rim directional marker styling, session-timed 15-minute tip cards on the non-blocking skippable overlay, and full `Settings.reducedMotion` / `GuiService.ReducedMotionEnabled` motion suppression.
  - Extended [tests/test_guide.luau](../../../tests/test_guide.luau) for all 8 first-15-minute cards, expiry/tier gates, and reduced-motion static outputs.
- **Checks:** `stylua --check src`, `selene src` (0 errors/warnings), `python -u tools/run_tests.py --require-types` (`PASS test_guide.luau`).
