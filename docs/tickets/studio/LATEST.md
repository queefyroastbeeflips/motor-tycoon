# Studio QA 2026-12-17T03:55Z (cron): DevQA 17/17, MapAudit ALL PASS, save/rejoin PASS, fresh profile PASS on main 281662a (C151-C156)
- Build checked: repo main 281662a (C151 to C156 since last tested 6a0340d). Studio b99ad2b3-..., place 104536036654705 (dev place; Play only, nothing published, saves went to PlayerData_v1_TEST). Build sync CURRENT: script lengths of TrialUi, CarShowBoard, HappeningBanner, PassToast, TimeTrialService, CarShowService all equal the repo.
- VERIFIED: MapAudit SUMMARY ALL PASS (pass 572, fail 0, parts 25364, road parts 921).
- VERIFIED: DevQA 17 of 17 passed (recall fee, radio clue, wreck story, rope strain 1 vs 1.15 in rain, town rep, comeback bonus, kill switch, Good Samaritan, wear schema 17, Season 1 round trip, crew hire, anti-exploit alerts 0). DevQA and the newly-ON flags are covered headless only (not driven live).
- VERIFIED: Save and rejoin in Studio (_TEST store). DevData dump showed store PlayerData_v1_TEST, ephemeral false, money 505493. Granted 5 SteelSheet with DevGrant (77 to 82), stopped Play, waited 15 s, Played again: Inv_SteelSheet 82, Money 505493, Tier 5, Owned_HeavyPickup true, 5 DismantleBay machines, DailyStreak 7 all came back. No DataStore errors in Output. Not covered: shutdown save, two servers, real rejoin timing (needs a published test place).
- VERIFIED: Fresh profile run (ServerStorage FreshProfile=true, then cleared): Output "FreshProfile: new in-memory profile, nothing will be saved"; Money 150, Tier 0, no Owned_ tools, Inv_SteelSheet 0, DailyStreak 1, NewDriver true.
- VERIFIED (C156, flag timeTrials via DevFlag): TrialUi shows "Start: Westfield Dash"; TrialAction start gives "Westfield Dash: go!" and the button becomes "Finish trial"; finish gives "Westfield Dash: 16.0s - par beaten", button hides, +60 coins paid (505433 to 505493), stats trial_westfield 15.97 and trialpaid_westfield saved. The 16 s run was a teleport (MoveGuard logged one teleport from my test move), so it proves the flow, not real driving.
- VERIFIED (C154/C155, flag carShow): CarShowBoard attribute appeared after about 50 s as "1. ProjectEvolution - 120"; the client panel is visible, "Car Show / 1. ProjectEvolution - 120", 190x110 px at (602,62).
- VERIFIED (C153): HappeningBanner shows "Storm Week - ends today. Rain makes ropes strain faster." at 520x40 when the three attributes are set by hand on ReplicatedStorage. The server publisher itself was NOT seen publishing (600 s loop; my 280 s wait ended first; a manual publish from the command-bar context read the flag as off).
- FAILED (minor): Output "[Ledger] unknown kind trial" when the time trial reward is paid. Ledger.KINDS has no "trial" entry, so the reward is paid but the analytics category falls back to Gameplay and the outlier median list is by an unregistered kind. Fix queued as C157 for Claude.
- NOT TESTED: C152 map legend last story row, C151 quest toast, C150 crew paid toast, C149 skill rank-up toast, C144 pass toast (no driven tow, crew hire or rank-up), the newly-ON flags in live Play (recallFee wait/charge/cancel, rope snaps in rain, town rep toast, report/block menu), convoy receipt at the three sizes, phone and controller sweep, daily streak day 3/7. The Studio viewport reads 1x1 for the client plugin context, so pixel sizes could not be checked.
- Console: no script errors; only the Assistant plugin version-change warning.

## Failures for lanes
- Claude (Ledger kinds, shared hook): time trial reward logs "[Ledger] unknown kind trial". Repro: DevFlag timeTrials true, TrialAction start westfield then finish. Suspected file: src/server/Services/Ledger.luau KINDS (add trial = "TimedReward" or "Gameplay"). Task C157.

## Suggested next checks
- Wait 10 minutes with happenings on and confirm HappeningsService publishes by itself; test the banner with the real attributes.
- Drive a real Westfield Dash (vehicle, not teleport) and confirm the par check.
- Drive a tow plus a crew hire and confirm the pass, rank-up and crew paid toasts show once.
- Open the Map legend and check the last story row (C152); open the Car Show board on a phone-size viewport.

Previous report follows.

# Studio QA 2026-12-17T00:45Z (cron): DevQA 17/17, MapAudit ALL PASS on main 6a0340d
- Build checked: repo main 6a0340d (C146 to C150 since last tested e7b73d3: pass toast, skill rank-up toast, crew paid toast, telemetry events). Studio b99ad2b3-..., place 104536036654705 (dev place; Play only, nothing saved or published). Build sync CURRENT: DevQAService 8207 chars = repo, YardCrewService 4821 = repo, PassHelper, PassToast and SkillsHelper present.
- VERIFIED: MapAudit SUMMARY ALL PASS (pass 572, fail 0, parts 25364, road parts 921).
- VERIFIED: DevQA 17 of 17 passed (wear schema 17 round trip, Season 1 save round trip, pass level 1 at 310, crew hire tier 3 fee 25000, anti-exploit alerts 0).
- VERIFIED: Client PlayerGui has PassToast, PassUi, SeasonPassUi, SkillsUi, CrewUi, JobsUi, ConvoyUi. Console shows no script errors; only the Assistant plugin version-change warning (Studio noise).
- NOT TESTED: the pass, skill rank-up and crew paid toasts firing in live Play (need a driven tow, a tier 3 crew hire with $25000 and a rank-up), telemetry events at runtime, DataStore save/rejoin in the _TEST store, C115 event bridge, Dustbowl radio rumour, pixel and size checks.

## Failures for lanes
- none

## Suggested next checks
- Drive a tow plus a crew hire in Play and confirm each toast shows once and cash drops by the fee.
- Play, buy, stop, Play for save/rejoin against the _TEST store.
- Watch output for telemetry lines after a contract, a tier up and a vehicle purchase.

Previous report follows.

# Studio QA 2026-12-16T21:42Z (cron): DevQA 17/17, MapAudit ALL PASS on main e7b73d3
- Build checked: repo main e7b73d3 (C143, C144, C145 since last tested 72cbea1). Studio b99ad2b3-..., place 104536036654705 (dev place; Play only, nothing saved or published). Build sync CURRENT: DevQAService 8207 chars = repo; CrewHelper, CrewUi, SkillsUi, PassUi, SeasonPassUi, JobsUi present in Edit; CrewHelper has the C145 wait text, YardCrewService has CrewWaiting.
- VERIFIED: MapAudit SUMMARY ALL PASS (pass 572, fail 0, parts 25364, road parts 921).
- VERIFIED: ServerStorage.DevQA:Invoke() 17 of 17 PASS. C143 fixed: "Season 1 progress survives a save round trip" now passes (pass level 1; headless check, not a DataStore round trip); "Season pass level steps" passes (level 1 at 310); "Yard crew hire needs tier 3, a free slot and the fee" passes (tier 3 fee 25000); vehicle wear schema 17 round trip passes; anti-exploit alerts 0.
- VERIFIED (partial): client Play datamodel has PassUi, SeasonPassUi, PassToast, SkillsUi, CrewUi, JobsUi, ConvoyUi ScreenGuis loaded with descendants (CrewUi 24, PassUi 19, SeasonPassUi 19, SkillsUi 15); no client script errors in the console. Panel layout and button behaviour NOT verified.
- NOT TESTED: C144 tow pass XP and C145 crew waiting line in live Play (no tow or crew hire driven; only source and headless checks), C115 event bridge behaviour, Dustbowl radio rumour, DataStore save/rejoin in Studio (_TEST store), pixel and size checks of the panels.
- Noise: Assistant plugin version-change warning only; no new errors.

## Failures for lanes
- None. C143 closed.

## Suggested next checks
- Drive a tow and a crew hire in Play (needs tier 3 and cash) to see the pass XP gain and the waiting-for-wages line; Play, buy, stop, Play again for the save/rejoin check.

Previous report follows.

# Studio QA 2026-12-16T18:41Z (cron): no player-facing changes since the last QA report
- Build checked: repo main ae30b65. Last report was built on 72cbea1; `git diff 72cbea1..HEAD -- src tests assets` shows only tests/test_remote_payloads.luau (C135 junk-payload test). No src or asset change, so Studio was not opened and the lock was not taken (owner: none).
- NOT TESTED (not retried this run, nothing changed since the 18:11Z attempt): client Play panels (C110 Skills, C111 Yard Crew, C112 Pass), C115 event bridge, Dustbowl radio rumour, DataStore save/rejoin in Studio. The 18:11Z run already ran DevQA 16/17 on a current build.
- Open defect still queued: DevQA row "Season 1 progress survives a save round trip" (passXp=250 vs level 1 needing 310 XP). Test-row bug, already queued as C143 (FIX FIRST) in MANAGER_READY.md for Claude. Re-run DevQA once C143 lands in src.

## Failures for lanes
- None new. C143 (Claude, src/server/Services/DevQAService.luau lines ~168-191) still open.

## Suggested next checks
- After C143 or any src change lands: build-sync check, DevQA:Invoke() (expect 17/17), then client panels C110/C111/C112 and C115, radio rumour, save/rejoin in Studio.

Previous report follows.

# Studio QA 2026-12-16T17:31Z (cron): STUDIO BUILD STALE (Rojo sync prompt pending, clicks do not land)
- Build checked: repo main 73688df (src same as c3003b2 + 4cf7d80 + e364d3d). Studio b99ad2b3-..., place 104536036654705, Edit mode.
- Build-sync check FAILED again: no SeasonPassUi, no Server.Radio, no ServerStorage.DevQA, DevQAService 4600 chars vs 7202 in repo. rojo serve on 34880 (pid 11820) is current; a stale serve on 34942 (pids 31472/37820, started 12/14) is still running.
- Self-fix (docs/ROJO_CONNECT.md) was tried: the Rojo plugin IS connected to 34880 and is showing "Sync changes for project 'MotorTycoon'" with Abort / Accept (ConfirmingPage.Visible = true; list shows Badges modified, CarShow/CosmeticTrack/Dustbowl added...). I sent Accept clicks through user_mouse_input with plugin_gui_id 'edit_cloud_13916111004_Rojo 7.7.1' at (614,265) (centre of the Accept button from AbsolutePosition), 4 variants (click, moveTo+down/up with waits, hover first, focus click first). Every call returned Success but the confirmation page stayed visible and nothing synced. So MCP clicks cannot reach this panel.
- Not tried: computer use (needs the owner's approval per ROJO_CONNECT.md; lock-holder rule), Rojo Settings change to "Never ask".
- NOT TESTED (blocked by stale build): DevQA:Invoke() table, save/rejoin round trip (vehicle wear, schema 17), C103-C108, C110 Skills panel, C111 Yard Crew panel, C112 Pass panel, C115 event bridge, Dustbowl radio rumour.
- Lock: taken ~17:25Z (file text wrongly said 23:27Z, my clock typo), released 2026-12-16T17:31Z.

## 2026-12-16T18:11Z Studio QA (cron) vs main 72cbea1
- Build sync: now CURRENT. DevQAService 8207 chars = repo 8207; SeasonPassUi, SkillsUi, JobsUi present; RadioWreckService present. The Rojo Accept blocker is gone (owner or plugin synced it). Studio id b99ad2b3-..., place 104536036654705 (LIVE place; Play only, nothing saved or published).
- Play run, server console: MapAudit ALL PASS (572/0). DevQA headless: 16 of 17 PASS (new C130 pass-level and crew-hire rows pass; vehicle wear schema 17 round trip passes; anti-exploit 0 false alerts).
- FAIL: "Season 1 progress survives a save round trip (pass, crew, skill, quest)" returns "pass level 0". Cause is the test row, not the game: it saves passXp=250 and requires levelFor(250) >= 1, but level 1 needs 310 XP (the "level steps" row shows level 1 at 310). The migrate keys all survive. Fix for Claude/Codex: use passXp/passEarned >= 310 (or assert level via xpToReach(1)) in DevQAService.luau lines ~171-191. Owner file: DevQAService (C130 lane).
- Noise: [Rojo-Warn] "Http requests can only be executed by game server" in Play (harmless); Assistant plugin version-change warning; several ContentId "Asset type does not match" / 911769342 not found warnings (asset ids not named, not new to this run; worth a manager look).
- NOT TESTED: DataStore save/rejoin round trip (live place, not allowed), client Play panels (C110 Skills, C111 Yard Crew, C112 Pass), C115 event bridge, Dustbowl radio rumour. Play ended before the client datamodel call, so no client UI evidence.
- Lock: taken 2026-12-16T18:11Z, released at end of run.

## Failures for lanes
- None FAILED in game code. Environment: Rojo is waiting for someone to press Accept in the Studio Rojo panel (visible in the plugin window). One click from the owner, then Studio QA can run a full pass.

## Suggested next checks
- Owner: press Accept in the Rojo panel (and set Rojo Settings > Confirmation to Initial/Never so it stops asking). Then next run: build-sync check, DevQA:Invoke() in Play, save/rejoin with vehicle wear, C110/C111/C112 panels, C115, radio rumour.
- Manager: a lane with approved computer use could press Accept; MCP clicks do not work on this widget. Kill the stale rojo serve on 34942 (pids 31472, 37820).

Previous report follows.

# Studio QA 2026-12-16T16:48Z (cron): STUDIO BUILD STALE (MCP is back)
- Build checked: repo main c3003b2 (src since last report 14fc8a2: 4cf7d80 Season 1 telemetry, e364d3d Dustbowl radio rumour). NOT the build in Studio.
- Studio MCP answers again: studio id changed to b99ad2b3-... (reopened ~16:39Z), place 104536036654705 (the LIVE place, not the TEST place), Edit mode, persistedToCloud true. get_studio_state and execute_luau (Edit) worked on the first try.
- Build-sync check FAILED: Studio has JobsUi, but no SeasonPassUi, no Server.Radio, no ServerStorage.DevQA; DevQAService source is 4600 chars vs 7202 in repo (no 'Season 1'). rojo serve is running (pid 11820, port 34880) but the Rojo plugin is not connected to it.
- Lock taken at 16:47Z, released at 2026-12-16T16:48Z. The owner was working at the PC (chat window on screen), so I did not drive the mouse to press Connect in the Rojo panel (needs screen approval, per docs/ROJO_CONNECT.md). Added the line to docs/OWNER_TODO.md and HANDOFF.
- NOT TESTED (blocked by stale build, not tried on the old build because they need new UI/code): DevQA:Invoke() table, save/rejoin round trip (vehicle wear, schema 17), C103-C108, C110 Skills panel, C111 Yard Crew panel, C112 Pass panel, C115 event bridge, Dustbowl radio rumour.

## Failures for lanes
- None FAILED in game code. Environment: Rojo plugin not synced in the reopened Studio. Owner: press Connect at localhost:34880 in the Rojo panel.
- Process: the open Studio window is the live place, not 'Motor Tycoon TEST' (tools/open_studio.ps1). Never save or publish it. TEST_PLACE_ID in docs/TEST_PLACE.md is still empty, so no publishing is possible anyway.

## Suggested next checks
- Next run: build-sync check first (SeasonPassUi, Radio, DevQA present). If present: DevQA:Invoke() in Play, save/rejoin with vehicle wear, C110/C111/C112 panels, C115, radio rumour line.
- Manager: Studio QA can resume its normal schedule (MCP works); it needs the owner's Rojo Connect click, or a window where the owner approves computer use.

Previous report follows.

# Studio QA 2026-12-16T14:50Z (cron): STUDIO UNAVAILABLE (6th run in a row)
- Build checked: repo main ca8d0a0 (not loaded into Studio; could not confirm). src changed since the last report (14fc8a2): 4cf7d80 (Season 1 telemetry events), e364d3d (Dustbowl radio rumour); the rest are tests only.
- list_roblox_studios works (place 104536036654705, studio id 5280fbee). get_studio_state timed out after 300 s again. One attempt, no retry. Lock never taken (owner: none).
- NOT TESTED (tried, blocked by the MCP timeout): DevQA:Invoke() table, save/rejoin round trip (vehicle wear, schema 17), build-sync check, C103-C108, C110 Skills panel, C111 Yard Crew panel, C112 Pass panel, C115 event bridge, Dustbowl radio rumour (e364d3d).

## Failures for lanes
- None FAILED. Environment: Studio MCP bridge hung since 00:51Z (14 h). Owner action already in docs/OWNER_TODO.md: restart Roblox Studio or its MCP plugin. QA does not kill Studio, since it may hold unsaved work.

## Suggested next checks
- Same as before: DevQA:Invoke() first, save/rejoin with vehicle wear, then C110/C111/C112 panels, then C115, then the radio rumour line.
- Manager: pause the Studio QA schedule until get_studio_state answers; each run only burns usage.

---
Previous report follows.

# Studio QA 2026-12-16T08:45Z (cron): STUDIO UNAVAILABLE (5th run in a row)
- Build checked: repo main 14fc8a2 (not loaded into Studio; could not confirm). src changed since the last report: b651616 (C112 season pass screen, UI contract fix) and 14fc8a2 (SeasonPassUi type errors, MODAL_PANELS indent).
- list_roblox_studios works (place 104536036654705, studio id 5280fbee). get_studio_state (with studio_id) timed out after 300 s again. One attempt, no retry. Lock never taken (owner: none).
- NOT TESTED (tried, blocked by the MCP timeout): DevQA:Invoke() table, save/rejoin round trip (vehicle wear, schema 17), build-sync check, C103-C108, C110 Skills panel, C111 Yard Crew panel, C112 Pass panel, C115 event bridge.
- Git: `git pull --rebase` hit "could not reset --hard" (stale lock message, no .git/*.lock present); repo is main ahead 2 with untracked analyze_test.py, test_gui_check.py, test_gui_count.py (not mine) and an autostash left at stash@{0}. Not touched.

## Failures for lanes
- None FAILED. Environment: Studio MCP bridge hung since 00:51Z (8 h). Owner action already in docs/OWNER_TODO.md: restart Roblox Studio or its MCP plugin. QA does not kill Studio, since it may hold unsaved work.

## Suggested next checks
- Same as before: DevQA:Invoke() first, save/rejoin with vehicle wear, then C110/C111/C112 panels, then C115.
- Manager: pause the Studio QA schedule until get_studio_state answers; each run only burns usage.

---
Previous report follows.

# Studio QA 2026-12-16T06:50Z (cron): STUDIO UNAVAILABLE (4th run in a row)
- Build checked: repo main 4de048e (not loaded into Studio; could not confirm). No src/tests/assets changes since b2686cf; only docs commits.
- list_roblox_studios works (place 104536036654705, studio id 5280fbee). get_studio_state timed out after 300 s again. One attempt, no retry. Lock never taken (owner: none).
- NOT TESTED (tried, blocked by the MCP timeout): DevQA:Invoke() table, save/rejoin round trip (vehicle wear, schema 17), build-sync check, C103-C108, C110 Skills panel, C111 Yard Crew panel, C112 Pass panel, C115 event bridge.

## Failures for lanes
- None FAILED. Environment: Studio MCP bridge hung since 00:51Z (6 h). Owner action already in docs/OWNER_TODO.md: restart Roblox Studio or its MCP plugin. QA does not kill Studio, since it may hold unsaved work.

## Suggested next checks
- Same as before: DevQA:Invoke() first, save/rejoin with vehicle wear, then C110/C111/C112 panels, then C115.
- Manager: further Studio QA runs only burn usage while get_studio_state hangs; pause the schedule until it answers.

---
Previous report follows.

# Studio QA 2026-12-16T04:41Z (cron): STUDIO UNAVAILABLE (3rd run in a row)
- Build checked: repo main 9026193 (not loaded into Studio; could not confirm). No src/tests/assets changes since b2686cf (the build of the last report); only docs commits.
- list_roblox_studios works (place 104536036654705, studio id 5280fbee). get_studio_state timed out after 300 s again. One attempt, no retry. Lock never taken (owner: none).
- NOT TESTED (tried, blocked by the MCP timeout): DevQA:Invoke() table, save/rejoin round trip (vehicle wear, schema 17), build-sync check, C103-C108, C110 Skills panel, C111 Yard Crew panel, C112 Pass panel, C115 event bridge.

## Failures for lanes
- None FAILED. Environment: Studio MCP bridge still hung since 00:51Z. Owner action needed (already in docs/OWNER_TODO.md): restart Roblox Studio or its MCP plugin. QA does not kill Studio itself, since it may hold unsaved work.

## Suggested next checks
- Same as the 02:41Z report: DevQA:Invoke() first, save/rejoin with vehicle wear, then C110/C111/C112 panels, then C115.
- Manager: while MCP is down, further QA runs only burn usage; consider pausing the Studio QA schedule until get_studio_state answers.

---
Previous report follows.

# Studio QA 2026-12-16T02:41Z (cron): STUDIO UNAVAILABLE (2nd run in a row)
- Build checked: repo main b2686cf (not loaded into Studio; could not confirm). Last report was built on b3c31af. Since then src changed: C110 SkillsUi, C111 CrewUi + YardCrewService, C112 PassUi/SeasonPassService rewrite, C115 event bridge (EconomyService, JobService).
- Studio window is listed (place 104536036654705, studio id 5280fbee) and RobloxStudioBeta.exe is running, but get_studio_state timed out after 300 s. list_roblox_studios works. One attempt, no retry. Lock never taken (owner: none, since 00:51Z).
- NOT TESTED (tried, blocked by the MCP timeout): DevQA:Invoke() table, save/rejoin round trip (vehicle wear, schema 17), build-sync check, C103-C108, C110 Skills panel (K), C111 Yard Crew panel (Y), C112 Pass panel (P), C115 event bridge.
- Rojo: 5 rojo.exe processes are running; only 34880 is expected. Not touched.

## Failures for lanes
- None FAILED. Environment: Studio MCP bridge still hung. docs/OWNER_TODO.md already says "restart Roblox Studio or its MCP plugin"; until then Studio checks cannot run. Offline tests (python tools/run_tests.py --require-types) are the only evidence lanes can produce.
- Fixed in MANAGER_READY.md: the C112 Studio check was listed three times and wrongly mentioned "Hire pays"; now once, corrected.

## Suggested next checks
- First thing once MCP responds: DevQA:Invoke(), save/rejoin with vehicle wear, then C110/C111/C112 panels (flags skillRanks, yardCrew, seasonPass), then C115 (pass XP and quest haul events).

---
Previous report follows.

# Studio QA 2026-12-16T00:51Z (cron): STUDIO UNAVAILABLE
- Build checked: repo main b3c31af (not loaded into Studio; could not confirm). Rojo on 34880 is listening with one client connected.
- Studio window listed (place 104536036654705) but every MCP call except list_roblox_studios (script_search, get_studio_state) timed out after 300 s. Tried twice, no retry loop. Lock released.
- NOT TESTED (tried, blocked by the MCP timeout): save/rejoin round trip, DevQA table, build-sync check, and checks for changes since the 22:50Z report: C103 three Season 1 vehicles, C104 quest runner, C105 Scrap Rush warning and Car Show caps, C106 server health sweeps, C107 badges, C108 schema 17 vehicle wear, Ledger/HealthService fix 8051cc7.

## Failures for lanes
- None FAILED. Environment: Studio MCP bridge hung. Owner may need to restart Studio or the MCP plugin (docs/OWNER_TODO.md).

## Suggested next checks
- Next run: DevQA:Invoke() first, then save/rejoin with vehicle wear (schema 17), quest runner flag, new vehicles in Shop and spawn.

---
Previous report follows.

# Studio QA 2026-12-15 22:50Z smoke (cron, Edit + Play, TEST place 104536036654705, no publish/save)
- VERIFIED: build synced (TelemetryService, MoveGuardService, Config GoodSamaritan and NextGoal present). Play start/stop OK. Console clean, no errors or warnings. MapAudit ALL PASS: pass 572, fail 0, parts 25364, road parts 921. RegionBeacons 6 placed, RegionSpawn filled. 36 ScreenGuis, 68 client script descendants. Test player Tier 5, NewDriver false.
- NOT TESTED: all size/visual checks (viewport 1x1), C84 first-sale banner, C90/C91 Good Samaritan live, MoveGuard teleport grace live, phone/controller, convoy receipt, report menu, comeback popup.
- NOT TESTED: published save/rejoin. The only universe recorded (10780541589) is public, so no private universe to use.
- Left: Play stopped, lock released, no rojo started or stopped (listeners 34872, 34880, 34942 as before).

# Studio QA latest

## 20:44Z smoke (cron, Edit + Play, TEST place 104536036654705, no publish/save, repo 2690463)
- Build synced after C59-C67. Edit mode confirmed client scripts GuideBeam, RainStorm, ComebackPopup, ReportMenu, WinchMarkers and PartsUi, plus server services ModerationService, BarnKeyService and WinchService.
- Play starts, and server and client start. MapAudit ALL PASS: pass 572, fail 0, parts 25364, road parts 921. RegionBeacons 6 placed. RegionSpawn filled.
- Console shows no errors or warnings. 36 ScreenGuis load, including the new ReportMenu, ReportOpen and ComebackPopup. Weather is Clear. The test player is Tier 5, so the guide beam is correctly hidden.
- NOT TESTED: the viewport read 1x1, so all size and visual checks were skipped. Also not tested: rain/storm visuals, report menu flow, comeback popup trigger, winch markers, new-driver guide beam. Published save/rejoin was not run because no private universe is recorded.
- Play stopped, lock released.

(Earlier report follows.)

## 14:42Z smoke (Edit + Play, TEST place 104536036654705, no publish/save)
- Build: synced src from after G36-G51 (Motion, JobsHelper, ConvoyHelper, PassHelper, GuideHelper present; GarageInspect has colorblind bars; MapScreen has legend filters).
- Play: starts, server and client start, MapAudit ALL PASS (pass 572, fail 0, parts 25364, road parts 921). 33 ScreenGuis load incl. JobsUi, ConvoyUi, RespawnFade, Celebrate. RegionBeacons 6, RegionSpawn filled.
- Console: no game errors or warnings. Only error was from my probe (UserGameSettings parent in AssistantCommand), not the game.
- Viewport read 1x1, so every size and visual check is NOT TESTED: convoy receipt layout, phone/controller sweep, G17-G35 visuals, G41 JobsUi states, G39 reducedMotion. The 9 "small buttons" reported are 0x0 MapScreen buttons (hidden panel, 1x1 viewport), not evidence of a bug.
- Not run: daily streak (DevDaily), published save/rejoin (no private universe ID; place universe 10780541589 is public).
- Play stopped, lock released.

---
Run: 2026-12-15T08:46Z (scheduled cron). Build: repo main at 085909a (Studio QA lock commit on top of 566abfc). Studio: one window, place 104536036654705 (dev place, universe 10780541589, "Motor Tycoon: Salvage and Haul"), Edit mode. No Play, no publish, no save, no save_place or close_place.
Lock: taken at 08:42Z (owner: qa), released at the end of this run.

## Build check
- VERIFIED: Studio loaded the current client scripts (JobsUi, ConvoyUi, Strings all present under StarterPlayer.StarterPlayerScripts.Client). Rojo on 34880 is listed.
- VERIFIED: DevFlag convoyV2 = true in Studio.
- Rojo: stray servers still listen on 34872 (pid 20664) and 34942 (pid 37820). Only 34880 is expected. Not touched.

## Checks
- MapAudit at server start: VERIFIED from the current Studio console log. ALL PASS, pass 572, fail 0, parts 25364, road parts 921, busiest chunk 364. RegionBeacons placed 6, none missing. RegionSpawn filled Westfield 27, OpenCountry 30, Ironworks 35, PineRidge 30, LakeRust 20.
- Daily streak (DevDaily): the console log shows the 1..7 run with tint from day 3 and plate at day 7. Not re-run this run.
- Convoy receipt (convoyV2 at 360x640, 640x360, 1920x1080): NOT TESTED. Needs a real viewport and a panel open.
- Phone/controller sweep (RunUiAudit panels): NOT TESTED. Needs a real viewport and screen control.
- Loading / pass / trade / auction / map / jobs UI: NOT TESTED. No Play run and no panel-open hook this run.
- Drive routes Westfield to Open Country / Ironworks / Pine Ridge / Lake Rust: NOT TESTED.
- Size checks (G10/G11/G12, 360x640, 640x360, 1920x1080): NOT VERIFIED: viewport. Camera ViewportSize reads 961x563, and the console log still shows a 1x1 viewport from the earlier session. A real device size cannot be set through MCP.
- PreferredTextSize (G9), reducedMotion Celebrate path, sfxVolume: NOT TESTED this run (sfxVolume was verified in the 06:43Z run).
- Mesh/icon uploads (G8a, G8b, G10, G13, G14): NOT TESTED, owner-side uploads per docs/OWNER_TODO.md.
- Published save/rejoin: BLOCKED. No private test universe is recorded. Not attempted.

## Console notes
- "Settings is not a valid member of Folder ReplicatedStorage.Shared" appeared in the Studio log. It came from the AssistantCommand script, and this run's probe also failed to find Config.Flags. Probe paths, not a verified game bug. Recheck with the correct module path.

## Failures for lanes
- None FAILED this run.

## Suggested next checks
- Set a real viewport (or device emulation) before the size checks. Without it, the size checks stay open.
- Add a dev hook that opens each panel (Auction, Trade, Roll, Daily, Stats) and stalls the remote, so G7 can be checked without a human.
- Add a dev hook for Celebrate so reducedMotion can be checked.
- Clean up the stray Rojo servers on 34872 and 34942 (owner or lane decision; not touched).

## Studio QA run 2026-12-15T10:42Z (smoke only)
- Studio: place 104536036654705 / universe 10780541589, Edit then Play, lock taken and released, nothing published or saved.
- PASSED: Play starts; console shows server and client started, MapAudit SUMMARY ALL PASS (572 pass, 0 fail, 25364 parts, busiest chunk 364, 921 road parts); 33 ScreenGuis load on the client; no errors or warnings in console.
- NOT VERIFIED: G10/G11/G12/G17 size checks (viewport reads 1x1). G7, G9, G8/G13/G14 uploads not tested (need dev hooks / owner uploads). Driving routes not tested.
- Note: the client has no "Loading" ScreenGui at 25s in; G17 title/loading screens (commit 8499905) not confirmed as shown in Studio, since Studio has no real viewport.

## Studio QA run 2026-12-15T12:45Z (smoke only, repeat of 10:42Z)
- Edit then Play on place 104536036654705; lock taken and released; nothing published or saved.
- PASSED: server and client started; MapAudit ALL PASS (572 pass, 0 fail, 25364 parts, 921 road parts); salvage spots filled per region (Westfield 27, OpenCountry 30, Ironworks 35, PineRidge 30, LakeRust 20); 35 ScreenGuis present incl. MapScreen, SettingsUi, JobsUi; no errors/warnings in console.
- NOT VERIFIED: all G10-G35 / G17 size and layout checks. Play-mode viewport is still 1x1 even after resizing the Studio window (window.ps1 gave 640x760, the client camera still reports 1,1), so the layout checks cannot run this way.
- Needs owner or lane decision: a real viewport (Studio's own device emulator, or Parker watching a live playtest) and dev hooks to open each panel. Re-running this smoke test every 3 hours adds nothing until then.

## Studio QA run 2026-12-15T16:40Z (skipped, no Studio opened)
- Build: main at 1a7cc15. No changes under src/, tests/ or assets/ since the last report (022b5f9). Every earlier check is already VERIFIED or still needs a real viewport or the owner (see the sections above).
- Studio lock not taken. Nothing published or saved.
- NOT TESTED: all size and layout checks (unchanged blocker: Play viewport reads 1x1). A dev hook to open each panel, or a screen-control run with Parker approving, is still needed.

## Run 2026-12-15 18:42Z (scheduled)
- Build: main at 9141a62 (C40 wreck clock to Config). Studio: one window, TEST place 104536036654705, Edit then Play, no publish or save. Lock taken and released.
- Play: server and client started, no errors or warnings. MapAudit ALL PASS (pass 572, fail 0, parts 25364, road parts 921). RegionBeacons 6, RegionSpawn filled. 33 ScreenGuis loaded.
- NOT TESTED: viewport read 1x1 in Play, so convoy receipt, phone/controller sweep, G-series visuals, G41 JobsUi states, reducedMotion all blocked. C58 weekly haul board (behind flag) not checked in Studio. Published save/rejoin blocked: no private universe ID.
