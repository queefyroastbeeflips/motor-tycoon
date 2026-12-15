# Studio QA report
Run: 2026-12-15T06:43Z (scheduled). Build: repo main at a1a4459; Studio had JobsUi and ConvoyUi (current build for UI scripts). Place 104536036654705 (dev place), Edit then Play via MCP, stopped after. No Roblox publish or save.

## Checks
- MapAudit at server start: VERIFIED. ALL PASS, pass 572, fail 0, parts 25364, road parts 921, busiest chunk 364. RegionBeacons placed 6, missing none. RegionSpawn filled Westfield 27, OpenCountry 30, Ironworks 35, PineRidge 30, LakeRust 20.
- Spawn at Westfield pad: PARTLY. Player spawned at (-14, 3.38, -68) with no errors. Clipping not judged visually.
- Daily streak (DevDaily hook): VERIFIED. reset -> next x7 gave streak 1..7, tint true from 3, plate true at 7, and the DailyChip showed "Daily streak 7 (best 7) - next +$50".
- sfxVolume obeyed by AudioFx: VERIFIED. Setting 0.25 / 0 / 1 set SoundGroup MotorTycoonSfx to 0.25 / 0 / 1.
- reducedMotion setting read path: VERIFIED for the attribute and Settings.get (true/false). Celebrate confetti/tween behaviour NOT TESTED (needs a celebration trigger).
- PreferredTextSize rescale (G9): NOT TESTED. GuiService.PreferredTextSize is read-only from scripts, and UiKit.textScale() returned 1 at Medium. Needs the owner to change the Roblox in-app text size.
- Loading / retry / empty states for Auction, Trade, Roll, Daily, Stats (G7): NOT TESTED. Viewport was 1x1 and I could not open the panels or stall server state through MCP.
- Drive routes Westfield to Open Country / Ironworks / Pine Ridge / Lake Rust: NOT TESTED. No drivable vehicle input via MCP this run (no keyboard drive was tried). MapAudit's road checks passed.
- Size checks 360x640, 640x360, 1920x1080 (G10/G11/G12): NOT TESTED, "not verified: viewport" (viewport 1x1).
- Mesh/icon uploads (G8a, G8b, G10, G13, G14): NOT TESTED, owner-side uploads per docs/OWNER_TODO.md.

## Failures for lanes
- None FAILED. DevDaily hook had no problems. One of my own probe scripts errored (wrong module path), which is not a game bug.

## Suggested next checks
- Add a Studio dev hook that opens each panel (Auction, Trade, Roll, Daily, Stats) and stalls the remote, so G7 can be checked without a human.
- Add a dev hook for Celebrate so reducedMotion can be checked.
- Give the QA runner a way to set a real viewport size (the 1x1 viewport blocks every size check).
- Stray Rojo servers still on ports 34872 and 34942 (should be only 34880). Not touched: they are not mine to kill.
