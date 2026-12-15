# G46 Result — Notification Toast Queue

- **Status:** DONE
- **Changed files:**
  - `src/client/HudPolish.luau` (added `TOAST_LIFE_SECONDS = 4`, `canShowToast(activeCount)`, and repeat deduplication against both queued and `activeTexts` in `enqueueToast`)
  - `src/client/init.client.luau` (tracked `activeTexts` alongside `activeToasts` for repeat dedupe, enforced `MAX_VISIBLE_TOASTS = 3`, and switched toast hold lifetime to `HudPolish.TOAST_LIFE_SECONDS`)
  - `tests/test_toast_queue.luau` (verifies `MAX_VISIBLE_TOASTS == 3`, `TOAST_LIFE_SECONDS == 4`, FIFO ordering, repeat dedupe across queue & active toasts, overflow eviction, non-overlapping slots, and `init.client.luau` wiring)
- **Verification:**
  - `stylua --check src` -> exit `0`
  - `selene src` -> `0 errors, 0 warnings, 0 parse errors`
  - `python -u tools/run_tests.py --require-types` -> `PASS test_toast_queue.luau`, `PASS test_hud_polish.luau`, `PASS test_motion.luau`, `types: 0 new`
