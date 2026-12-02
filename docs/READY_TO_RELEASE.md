# Ready to release: the gate list (planner, 2026-12-02)
Owner said: it is not ready to play publicly, do whatever makes it ready quickest. This is the shortest path. Feature work is PAUSED
for the build lane until Gates 1 to 4 are green, except bug fixes found by these tests. The map lane keeps building the map but must
finish its Studio audits (MapAudit, MapDrive, performance) before Gate 4.

## Gate 1: nothing loses a player's progress (build lane, needs the TEST place, now available)
- [ ] QA_CHECKLIST 32 to 38: rejoin keeps money, vehicles, tools, paint, codex, yard, titles, daily, hp. Old save migrates.
- [ ] QA 35 and 36: real server shutdown and fast rejoin never produce an empty profile. Build the data-lock wait-and-retry (20 s).
- [ ] Kill switch (item LC, small): server-side flags in one config table to turn off towing, convoys, daily, events. A broken feature must be switchable in minutes.
Owner: none needed.

## Gate 2: first 10 minutes work for a stranger (build lane, then owner)
- [ ] QA 1 to 3, 11, 31 solo run by someone who has not seen the game. Owner or a friend, phone if possible. Fix every "I did not know what to do".
- [ ] Tutorial: first sale inside 5 minutes, first purchase inside 8 (item F finish, Q3 first-sale celebration).
- [ ] Pacing check (E4, DevPacing): tier 1 about 1 hour, no dead ends.

## Gate 3: phone and controller (build lane + owner)
- [ ] QA 51 to 54, item M1 (44 px buttons, panel sizes, controller focus). Most Roblox players are on phones, a broken phone UI loses most of them.

## Gate 4: two players and exploit safety (needs the owner or a friend)
- [ ] QA 42 to 50 with a friend as an early tester. Tow, convoy, crate, bay refusals.
- [ ] tools/audit_remotes.ps1 and the CI check pass. Ledger flags quiet in a 30 minute normal session.

## Gate 5: owner admin (owner, about 30 minutes, can be done any time)
- [ ] Maturity and Compliance questionnaire (Creator Dashboard, Audience, Maturity and Compliance).
- [ ] Upload icon and thumbnail from docs/LAUNCH_KIT/art, write description from LAUNCH_KIT/STORE_PAGE.md.
- [ ] Choose the game name, check it is free in search.

## Release path
1. All gates green: release via Experience Betas (select audience, no Home recommendations) for 1 to 2 weeks.
2. Soft launch gates in LAUNCH.md Phase 3 pass: then release publicly on a Saturday at 2 PM Central with the Scrap Rush event.
Do NOT chase more content before this. Roblox now scores 28 day retention, so a stable, clear game on day one beats a bigger buggy one.
