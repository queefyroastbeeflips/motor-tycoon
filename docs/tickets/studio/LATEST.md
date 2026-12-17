# Studio QA report 2026-12-17 00:58 CST (main 650a143, code = 3f087eb C161)

- Preflight: Studio connected via MCP, Rojo synced, scripts present (LegendGoal, CosmeticNext, WinchService, Ledger). Viewport is 1x1, so no pixel or device checks.
- Save/rejoin (`_TEST` store, unpublished Studio): Play, DevGrant +5 SteelSheet (82 -> 87), stop, Play again: SteelSheet 87, tier 5, HeavyPickup owned, 5 DismantleBay, streak 7 all came back. PASS. No Output errors from DataService.
- Fresh-profile run: NOT RUN this time (not exercised).
- C158/C159 client GUIs: LegendGoal and CosmeticNext exist; setting the player attribute shows the label with the right text, clearing hides it. PASS. Size and overlap NOT VERIFIED (1x1 viewport).
- C157 Ledger trial/legend kinds: not driven live (DataService accessor differs from what I tried; Ledger is not exposed that way). Headless: full suite 155 PASS, 0 FAIL.
- C160 goodSamaritan stat: not driven live; covered headless only (test_winch PASS).
- Newly-ON flags (recallFee, radioClues, wreckStories, ropeStrain, townRep, retention, moderation), daily streak days 3/7, convoy receipt, phone sweep, G17-G24: not driven live this run. Left open.
- Flags changed: none. Published save/rejoin remains blocked (needs a private test universe).
