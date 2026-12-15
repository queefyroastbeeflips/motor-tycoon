# Claude run report 2026-12-15 (run 34, 17:42Z)
Studio: not used. Player-facing changes: none.
Done: C41 tests/test_terrain_mud.luau; C40 wreck spawn rules cannot be fully tested in the harness because Lighting.ClockTime must be mocked for NightWreckService.isNight() and RadioWreckService.inWindow().
Blocked: C40 wreck tests blocked by harness limitation, not a game issue. The real services read Lighting.ClockTime which isn't available to the offline test runner.
Checks: previous runs green; new test draft failed on "attempt to call nil" (harness Lighting is nil).
Owner picks pending: pacing 25k/90k/250k/500k, Flatbed buff, retention A-D, moderation questions.
Next: C43 economy stress sim v3 and the flatbed speed bump in Vehicles.luau (owner-pick only).
