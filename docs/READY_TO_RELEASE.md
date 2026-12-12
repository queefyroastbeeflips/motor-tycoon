> READ FIRST (2026-12-08): docs/GAME_BIBLE.md is the top plan for every lane (vision, pillars, rules, decisions) and docs/SYSTEMS_SPEC.md says how every system works. Where this file disagrees with the bible, the bible wins.

# Ready to release: the gate list (planner, 2026-12-02)
Owner said: it is not ready to play publicly, do whatever makes it ready quickest. This is the shortest path. Feature work is PAUSED
for the build lane until Gates 1 to 4 are green, except bug fixes found by these tests. The map lane keeps building the map but must
finish its Studio audits (MapAudit, MapDrive, performance) before Gate 4.

## Release schedule and work order (2026-12-11)

**Accelerated target:** December 23, 2026 invited playtest, January 9, 2027 public release at 2 p.m. Central.
**Fallback:** January 23 at 2 p.m. Central if a gate fails or the playtest lacks enough evidence.

| Window | Work | Evidence needed |
| --- | --- | --- |
| Dec 11–18 | Save reliability and driving | Published TEST server shutdown and fast rejoin preserve progress. Starter pickup drives empty and loaded. Launch routes pass without disabling collisions. |
| Dec 15–22 | First-session pacing, economy, controls, map and art | Fresh-player first sale in 5 min and first purchase in 8 min. Four-player salvage keeps up. Core loop works on phone and controller. Store art and Creator Hub setup ready. |
| Dec 23–Jan 8 | Invited playtest and fixes | Review saves, wallet changes, first-sale funnel and repeat sessions. Retest fixes on the candidate. |
| Jan 9 | Public release and Scrap Rush | All gates below pass. Move to the fallback date if evidence is incomplete. |

Record what was played, the build or commit tested, the device and the result in the relevant QA or timed
run notes. Keep Update 1 and trading changes separate from the launch build.

## Gate 1: nothing loses a player's progress (build lane, needs the TEST place, now available)
- [ ] (2026-12-03 planner: QA 32, 33, 34, 38 VERIFIED in Studio TEST place by build lane, one player; 35 Stop-save and 36 simulated also verified; still needs real published server and real client rejoin, QA 37 analytics) QA_CHECKLIST 32 to 38: rejoin keeps money, vehicles, tools, paint, codex, yard, titles, daily, hp. Old save migrates.
- [ ] QA 35 and 36: real server shutdown and fast rejoin never produce an empty profile. Data-lock wait-and-retry BUILT and VERIFIED in Studio (lock freed after 3 s no longer kicks). Real server shutdown and fast rejoin (QA 35, 36) still need the TEST place.
- [x] Kill switch (item LC): src/server/Flags.luau, daily flag VERIFIED in Studio 2026-12-03; towing/convoys/events off at start only read, not run. No remote editing yet (needs a Studio or code change to flip), fine for now.
- [x] QUESTIONS Q23 (planner audit): failed leave-save is retried, late autosave cannot overwrite. Reviewed 2026-12-03, Studio against a fake store; a real DataStore rejoin is still QA 35 to 37.
Owner: none needed.

## Gate 2: first 10 minutes work for a stranger (build lane, then owner)
- [ ] QA 1 to 3, 11, 31 solo run by someone who has not seen the game. Owner or a friend, phone if possible. Fix every "I did not know what to do".
- [~] Tutorial: first sale inside 5 minutes, first purchase inside 8 (item F finish, Q3 first-sale celebration). 2026-12-06 build: celebration built; first sale measured about 90 s by the builder in Studio on a fresh profile. Still needs a stranger's run to confirm the first purchase time.
- [ ] Pacing check (E4, DevPacing): tier 1 about 1 hour, no dead ends. (2026-12-06 build: tools/balance_sim.py scenario C gives tier 1 at 0.2 h, tier 2 at 1.0 h, tier 3 at 3.7 h; a real timed fresh-profile run by a person is still needed.)
  **Planner 2026-12-08: the balance_sim result above does not hold.** It assumes every region pays 75 coins a minute
  times a region index (Ironworks and Pine Ridge 2.5), but no region except the Westfield field has any regular salvage
  in the code, and its tier thresholds (10,000 / 40,000) are not the code's (60,000 / 300,000). Measured from Config,
  the whole server can earn about 184-433 coins a minute. docs/ECONOMY_CHECK.md has the numbers and the fix.
- [~] **Region spawner, richness and Aluminium built** (ECONOMY_CHECK E2, E3; launch blocker): salvage spots in every
  launch region, MapAudit counts them. 2026-12-08: spots (map lane) and spawner, richness, Aluminium, contract scaling
  (planner build) are on main with offline tests passing; still needs one Studio check (HANDOFF ~17:30).
- [ ] **TIMED_RUN Run A done** (today's step and walk times, written in docs/TIMED_RUN.md results table).
- [ ] **TIMED_RUN Run B passes** (Westfield about 125 coins/min, Ironworks about 660, within 25%) and **Run C passes**
  (4 players, nobody waits more than 3 times in 15 minutes). Then the planner sets the tier thresholds (bible
  decision 16).
- [ ] Objective chain in the new order (LAUNCH_SPECS L11): pickup inside 3 minutes, the torch is the first purchase.

## Gate 3: phone and controller (build lane + owner)
- [ ] QA 51 to 54, item M1 (44 px buttons, panel sizes, controller focus). Most Roblox players are on phones, a broken phone UI loses most of them.

- [ ] QUESTIONS Q27 (controller prompts), Q28 (placement on touch and controller), Q29 (phone layout), Q32 (button over the thumbstick). Merged 2026-12-03; touch placement and iPhone 14 panels seen in Studio, controller and real devices not tested.

## Gate 4: two players and exploit safety (needs the owner or a friend)
- [ ] QA 42 to 50 with a friend as an early tester. Tow, convoy, crate, bay refusals.
- [x] (2026-12-06 build: audit_remotes OK, selene 0/0, stylua clean; the 30 minute Ledger session is still open) tools/audit_remotes.ps1 and the CI check pass (Q14 fixed the Npcs.luau talk prompt, now behind RateLimit.connectPrompt; re-run audit_remotes to confirm 0). Ledger flags quiet in a 30 minute normal session.

- [x] QUESTIONS Q20 (unused sell, process and dismantle remotes removed): reviewed 2026-12-03, Studio one player.
- [x] QUESTIONS Q21 (despawned towed wreck): reviewed 2026-12-03, Studio one player.
- [x] QUESTIONS Q22 (loot stealing): reviewed 2026-12-03, Studio two players.
- [x] QUESTIONS Q25 and Q31 (way out of the gorge, trailer included): reviewed 2026-12-03, Studio one player, loaded trailer.
- [x] QUESTIONS Q26 (unfinished frontier closed): reviewed 2026-12-03, barriers and plate toggle checked in Studio by the map lane; by-eye and map screen check still open.

## Gate 5: owner admin (owner, about 30 minutes, can be done any time)
- [ ] Maturity and Compliance questionnaire (Creator Dashboard, Audience, Maturity and Compliance).
- [ ] Upload icon and thumbnail from docs/LAUNCH_KIT/art, write description from LAUNCH_KIT/STORE_PAGE.md.
- [ ] Choose the game name, check it is free in search.

## Release path
1. All gates green: release via Experience Betas (select audience, no Home recommendations) for 1 to 2 weeks.
2. Soft launch gates in LAUNCH.md Phase 3 pass: then release publicly on a Saturday at 2 PM Central with the Scrap Rush event.
Do NOT chase more content before this. Roblox now scores 28 day retention, so a stable, clear game on day one beats a bigger buggy one.
