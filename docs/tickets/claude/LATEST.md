# Claude run report 2026-12-15 (run 25, 15:12Z)
Studio: not used. Player-facing changes: none.
Done: C26 tests/test_events.luau (participation payout once, stale records dropped, bonus 100+50/extra capped 400, event config sane); C27 tests/test_balance_sim.py (fixed seed gives identical output).
Checks: --require-types exit 0, 105 PASS, types 0 new; stylua --check src 0; test_balance_sim OK.
Note: EventService.run itself spawns Instances and is not offline-testable; only its pure parts are covered.
Blocked: none. Next open for me: C28 moderation tests (C28 already covered by test_moderation), C29-C36 older duplicates mostly done.
Owner picks pending: pacing 25k/90k/250k/500k, Flatbed buff, retention A-D, moderation questions.
Next: 1) C35 config sanity test. 2) C32/C34 edge tests. 3) Apply pacing pick once chosen.
