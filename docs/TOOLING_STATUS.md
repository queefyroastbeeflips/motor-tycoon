# Tooling status on Windows (claude C16, 2026-12-15)
`python tools/check_all.py` run twice from the repo root on Windows (Rokit-pinned tools, git-bash).

| Step | Run 1 | Run 2 |
|---|---|---|
| stylua format (src) | PASS | PASS |
| selene lint | PASS (0 errors, 0 warnings) | PASS |
| rojo build | PASS | PASS |
| remote rate-limit audit | PASS | PASS |
| money only via Ledger | PASS | PASS |
| compile + types + tests | FAIL: 3 type errors, all in Gemini's then-uncommitted client files (Minimap, StatsUi, GarageInspect) | PASS: 89 tests, types 0 new |

Exit codes: run 1 = 1, run 2 = 0. No step skipped, no tool missing.
Fix tickets: none needed. The run-1 failure cleared once Gemini committed its client fixes; the rule stands that a type error in another lane's file is reported to that lane, not fixed here.
Notes: check_all builds `MotorTycoon_check_all.rbxlx` in the repo root; it is not tracked (verified with git status). Studio is not involved.
