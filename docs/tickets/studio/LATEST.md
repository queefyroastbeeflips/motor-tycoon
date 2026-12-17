# Studio QA report

Run: 2026-12-17 06:46 local (2026-12-17 12:46 UTC). Build checked: main 1731b5a (G63 route line on map; HEAD at run start was ff2bc86 plus the lock commit). Studio had it: yes (RegionWelcome, RegionWelcomeHelper, WinchHelper, MapZones, JobsUi, ConvoyUi, Strings present; RegionWelcome source length 1828 = repo). Rojo on 34880 (pid 11820). Place 104536036654705, universe 10780541589, Edit then Play, nothing published or saved.

- DevQA (ServerStorage.DevQA:Invoke in Play): VERIFIED 17/17 PASS. MapAudit: VERIFIED ALL PASS (572 pass, 0 fail, 921 road parts). Region salvage spots: Westfield 27, OpenCountry 30, Ironworks 35, PineRidge 30, CrusherQuarry 32, OldSmokey 32, Dustbowl 32, LakeRust 20.
- Save/rejoin (PlayerData_v1_TEST, ephemeral=false): VERIFIED. DevGrant CopperWire +7 (16 to 23), stop Play, Play again: CopperWire 23, money 505493, trial_westfield 7.68, 10 placed machines, schema 17, streak 7, tier_5 true.
- Fresh profile (ServerStorage FreshProfile=true): VERIFIED. ephemeral=true, money 150, 0 placed machines, 0 unlocks, schema 17. Attribute cleared afterwards (nil).
- G63 region welcome banner (client): VERIFIED by script. Moved the character to Ironworks: label "Welcome to Ironworks District", visible, 420x36 abs; hidden after 4 s; returning to Westfield (already seen) shows nothing; Pine Ridge shows "Welcome to Pine Ridge". Pixel position/phone size NOT VERIFIED (viewport 1x1).
- G63 map route line (client): VERIFIED by script. Setting player attribute MapPinPos (500,0,600) from Westfield made MapScreen RouteLine visible (size 33x2, rotation -51.1); clearing the attribute hid it. Visual look on the open map, and line length on a real canvas, NOT VERIFIED (map not opened, viewport 1x1).
- C168 winch progress text: PARTIAL. WinchHelper.title is correct in the client ("Rope  -  100 studs to go (0%)", 40 left = 60%, 0 left = 100%, nil start = 0%). A live winch pull was NOT TESTED (needs a stranded truck, hook and reel; no scripted drive in this run).
- C157 trial Ledger payout: NOT TESTED again (trialpaid_westfield already claimed in the test profile; use a fresh profile + DevFlag timeTrials to exercise the payout).
- Output: no red errors in either Play session. Only [MoveGuard] teleport lines from my own CFrame moves (expected, not a bug) and the Studio Assistant plugin version warning.
- NOT TESTED (not possible here): phone/controller sweep, convoy receipt layout, G17-G53 panels at real sizes, daily streak days 3/7 advance, flags newly ON beyond DevQA headless rows. Reason: Play viewport reads 1x1 through MCP and no screen control was granted in this unattended run.

## Failures for lanes
- None.

## Needs screen control
- Map open at 360x640 and 1920x1080: pin set, RouteLine thickness and direction toward the pin, PinReadout not overlapping.
- Region welcome banner at 360x640: 420x36 max, y=52, must not overlap HUD or toast column.
- Winch panel during a real pull: percent text fits at 360x640.
- Convoy receipt, phone/controller sweep, G17-G53 list in MANAGER_READY.md.

## Suggested next checks
- Fresh profile + DevFlag timeTrials true: start/finish Westfield Dash, Output must not show "[Ledger] unknown kind trial".
- DevWinch "mud" then hook and reel a real pull to read the percent text.
- Daily streak: DevDaily reset, advance to day 3 and 7.
- Tooling note: DevData "dump" captured through LogService.MessageOut inside execute_luau and JSON-decoded is a compact way to read a profile.
