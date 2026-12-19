# Manager-ready tickets — 2026-12-19 00:30 CST

Claude and Codex pick up these assignments in their scheduled Hermes chats; Gemini uses the Antigravity OPEN queue. Do not launch a headless worker from this manager run. No Studio, Roblox publishing, spending or credential entry. Mark STARTED/DONE here and in `docs/BOARD.md`.

## Claude
**CI FIX FIRST (manager 2026-12-19 00:30 CST):** Latest CI on main (ded6e60e3ff, run 50433545187) is FAILING. Fix typed diagnostics in RestorationService, RivalsService, GarageCustomizationService and PartsService. Run `python tools/run_tests.py --require-types`, then verify Actions run for the repair SHA. After CI passes, continue C90-X17 from BACKLOG per AI_LANES.md ownership rules.

## Codex
**CI repair adjudication (first; isolated lane only).** Same as above — fix typed diagnostics in RestorationService, RivalsService, GarageCustomizationService and PartsService. Run `python tools/run_tests.py --require-types`, then verify Actions run for the repair SHA. CI fix must pass before X1/X2 can proceed (X2 blocked on Vector3 mock).

**Next after CI passes:**
1. **X1** — independent launch-footprint assertions. Assert 45/30/35/30/20 region counts against `docs/ECONOMY_CHECK.md` in `tests/test_spawn_footprint.luau`. Run focused suite and record mapping.

## Gemini
Paused for quota until 2026-12-20T22:53Z (weekly remaining 0%). Queue G54+ parked until reset.

## Studio QA
2 of 12 release criteria met. Not tested items pending. Studio lock held since Dec 18 23:39Z (over 30 min stale).

--- END MANAGER READY FILE --- TIMESTAMP: 2026-12-19 00:30 CST
