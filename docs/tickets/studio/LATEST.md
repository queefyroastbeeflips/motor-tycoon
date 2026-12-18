# Studio QA — Latest

2026-12-18T23:39Z · `ec565c2` checkout with local changes · place `104536036654705` · universe `10780541589`

- VERIFIED: Rojo reachable on canonical `34880` for the Studio session.
- VERIFIED: one local Studio player joined; DataService selects `PlayerData_v1_TEST` in Studio and `FreshProfile=true` reached the server. This does not prove persistence or a successful fresh-profile load.
- FAILED: server bootstrap at `ReplicatedStorage.Shared.Config.Parts:5: attempt to index nil with 'STOCK_CARGO_SLOWDOWN'`, cascading into VehicleService and other systems; `ServerStorage.DevQA` was absent.
- NOT TESTED: cash/vehicle Stop–rejoin persistence; bootstrap prevented the round trip.
- NOT TESTED: fresh-profile gameplay; marker reached the server, but startup failed. Play stopped and the temporary marker was removed.
- NOT TESTED: queued gameplay and flag behavior (including trial, winch rescue, daily rewards and HUD flag flows), blocked by startup.

Next: Codex should reconcile `Parts.luau` initialization/exports with VehicleService, test the config, then request a Rojo-synced smoke test and repeat both save scenarios. Keep existing flags unchanged.

## Needs screen control
- NOT TESTED: C187/C181/C186, C158/C159, G63/C168, G2 and controller/colorblind checks. Studio host was 1936×1048 but the MCP client camera reported 1×1; verify a usable play viewport after fixing startup.

## Needs a published test place
- NOT TESTED: published save/rejoin, shutdown and multiplayer; `TEST_PLACE_ID` and `TEST_UNIVERSE_ID` are blank. The open universe is not a private published QA target.

Studio returned to Edit; lock released. No publishing, live data access or spending.
