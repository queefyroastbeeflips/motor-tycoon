# Studio QA report
Run: 2026-12-17 09:40 CST (15:40 UTC). Build on main: eeef1ce (HEAD at run start 2fbc00c, C181). Studio did NOT have it: **Studio build stale**. Place 104536036654705, universe 10780541589. Edit then Play, nothing published or saved.

## Build sync
- Rojo serve on 34880 (pid 14844, started 09:16 CST) has no established client. Studio Output: "[Rojo-Warn] Disconnected ... 09:12:16" (server restart), no auto-reconnect.
- Studio has GoalsBoard.client and GoalsService (GoalsService source 4338 bytes vs repo 4365), but no WeeklyBoard, TownPerks, WeeklyBoardService or Config/WeeklyBoard. Studio Flags and Server init have no goalsBoard / GoalsService wiring (DevFlag goalsBoard true printed, but GoalsDaily/GoalsWeekly/GoalsStreak stayed nil after 12 s).
- Self-fix tried once: widget clicks via user_mouse_input on Rojo panel Disconnect (plugin_gui_id edit_cloud_13916111004_Rojo 7.7.1): "Success" but panel state unchanged ("32 minutes ago" label never updated, capture_plugin_gui returns the Properties panel, panel renders blank). computer_use click refused (UIPI: Studio is High integrity). Not retried (no retry loops). OWNER_TODO line updated.

## Checks
- DevQA (ServerStorage.DevQA:Invoke in Play): VERIFIED 17/17 PASS (recall fee near 0 far 225, radio clue, wreck story, rope strain clear 1 rain 1.15, town rep, comeback away 1000 same-day 0, kill switch, Good Samaritan bonus 40, MoveGuard grace, happenings Storm Week, vehicle wear schema 17, health rules, zero false alerts in 10 min session, Season 1 round trip, pass level 1 at 310, yard crew tier 3 fee 25000, next goal Tier 1 at $1,500). Run on the stale build, but none of these touch C181/C186/C187.
- MapAudit: VERIFIED ALL PASS (572 pass, 0 fail, 921 road parts, 25364 parts). Salvage spots Westfield 27, OpenCountry 30, Ironworks 35, PineRidge 30, CrusherQuarry 32, OldSmokey 32, Dustbowl 32, LakeRust 20.
- Output: no red errors; only [Rojo-Warn] disconnect and the Studio Assistant plugin version warning.
- C187 goals board: NOT TESTED. Blocked: stale build, wiring missing in Studio (above).
- C181 weekly board: NOT TESTED. Blocked: stale build, files missing.
- C186 town perks: NOT TESTED. Blocked: stale build, file missing.
- Save/rejoin (_TEST store) and fresh profile: NOT TESTED this run (no code on those paths changed since 1731b5a; both VERIFIED there). Studio started with FreshProfile in-memory.
- G63 pixel checks, C168 live winch, C157 trial payout, phone/controller sweep, convoy receipt, G17-G53 panels, daily streak 3/7: NOT TESTED (viewport 1x1 via MCP, no screen control; C157 needs fresh profile plus DevFlag timeTrials).

## Needs screen control
- Same list as the 06:46 report (map 360x640 and 1920x1080, banner 360x640, winch panel, convoy receipt, G17-G53, phone/controller sweep), plus GoalsButton (84x28 at 12,236), GoalsPanel (300x220 at 12,268) and WeeklyBoard label (190x80 right edge, y 240) overlap check at 360x640 once synced.

## Failures for lanes
- None FAILED. One infrastructure blocker (owner / screen control): Rojo plugin not connected to localhost:34880, so C181, C186, C187 are unverifiable in Studio. Fix: in Studio open the Rojo panel (Plugins tab), press Connect to localhost:34880, Accept the sync prompt. Alternatively close and reopen the Studio place so Auto Reconnect fires while the server is up.

## Suggested next checks
- After Rojo is reconnected: DevFlag goalsBoard true (note two DevFlag BindableEvents exist in ServerStorage during Play; fire the one the Flags module created, or fire both) then read player attributes GoalsDaily, GoalsWeekly, GoalsStreak after 10 s; DevFlag weeklyBoard true then ReplicatedStorage attribute WeeklyBoard; check no double payout on rejoin.
- Fresh profile + DevFlag timeTrials true, Westfield Dash start and finish, expect no "[Ledger] unknown kind trial".
- Studio hygiene note for lanes: ServerStorage holds a duplicate DevFlag BindableEvent in Edit mode (saved in the place), so DevFlag:Fire from a script may hit the one with no listener.
