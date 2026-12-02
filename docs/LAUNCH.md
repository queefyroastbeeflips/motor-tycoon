# Launch plan and checklist (planner, 2026-12-01)

Who does what: OWNER = Parker (needs his Roblox account), BUILDER = build chat or overnight run, PLANNER = this chat.
Nothing here publishes anything by itself. Publishing, credentials and spending are always the owner's.

## Phase 0: now (solo Studio)
- BUILDER: finish H, E2, E1, P from PLANNER.md NEXT UP.
- BUILDER: keep every HANDOFF section honest (VERIFIED vs NOT verified).

## Phase 1 STATUS (2026-12-02 19:52 UTC): DONE by the planner at the owner's request. Experience "Motor Tycoon TEST" created from Studio (private, only owner and collaborators), Studio Access to API Services ON, Team Create ON (default), Data Sharing left at the default (on), Rojo reconnected. Never click Release publicly. Studio now edits this cloud place, so File > Publish updates the TEST place only. Real DataStore tests (QA session 2) can run now.

## Phase 1: private test experience (OWNER, about 30 minutes, needed for real DataStore and 2 player tests)
1. Create a NEW experience (not the live one) named "Motor Tycoon TEST", private (only you and friends).
2. In Studio, File > Publish to Roblox... > choose that test experience. Never publish the real game here yet.
3. Enable Studio API Services: Game Settings > Security > Enable Studio Access to API Services.
4. Tell the planner when this is done. Then the builder can run: rejoin persistence, a real DataStore migration of an
   old save, forced-leave tests (mid-sale, mid-load, mid-crate, mid-contract), and 2-client Studio tests.
5. Invite 1 to 3 friends for a 45 minute test on mobile, PC and gamepad. Note bounce points.

## Phase 2: pre-launch checklist
- [ ] Maturity and Compliance questionnaire submitted (Creator Dashboard > Audience > Maturity and Compliance), no paid randomness
- [ ] Session lock verified by joining a second server mid-save (2 devices)
- [ ] Forced-leave tests pass, no dupes
- [ ] schemaVersion and migrations in place, test store names separated
- [ ] Every remote has validation and a rate limit (docs/REMOTES.md complete), no debug remotes shipped (Studio-only hooks stay in ServerStorage guarded by IsStudio)
- [ ] Speed and teleport guard in log-only mode for the first 48 h, then enforce
- [ ] Economy events firing (View Events), onboarding funnel live, cash per hour alert tested with a fake exploit
- [ ] Trading and gifting do not exist, or a kill switch is tested
- [ ] BanAsync flow tested on an alt in the test experience
- [ ] Custom icon 512x512 (bold single silhouette, tow truck hauling a crushed car) and at least 2 custom 16:9 thumbnails (loop, rare night wreck, convoy)
- [ ] Mobile: buttons at least 44 px, tested at 30+ FPS on a low-end phone, streaming enabled
- [ ] Gamepad: every menu reachable, highlight visible
- [ ] Discord, Roblox group, X account ready, launch code ready, patch notes template ready
- [ ] Recheck DevForum Announcements for policy changes right before launch

## Phase 3: soft launch (2 weeks)
Use Roblox Experience Betas (Creator Hub) so the game is playable by a select audience and does NOT appear in Home Recommendations until the gates below pass (found in research 3, 2026-12-02). Post each Saturday update in Creator Hub Events and Updates.
Gates: zero unexplained wallet jumps, save_failed under 0.1 percent of sessions, onboarding funnel above 60 percent through
first sale. Read D1 and D7 retention, first-play bounce. Ads only if retention is healthy: 5 to 7 USD a day for 7 to 10
days, judge by D1 and D7 of the ad cohort.

## 8 week live ops calendar (fixed update slot Saturday 2 pm US Central, matches Scrap Rush)
| Week | Weekly rotation (under 2 h) | Content or work | Community |
|---|---|---|---|
| 1 | Launch event: double Codex entry pay | Hotfixes only, watch save_failed, funnels, cash per hour | Launch code, Discord Q and A |
| 2 | Featured wreck: rusted sedans | Onboarding fixes from funnel drop-offs, first economy tuning | Patch notes 1 with Economy section |
| 3 | Night salvage weekend | Drop 1: new machine in an existing chain | Clip on X, group shout |
| 4 | Contract board: heavy haul bonus | Anti-exploit review of flags, mobile polish | Private server playtest with Discord |
| 5 | Weather event: storm wrecks | Drop 2: new trailer type and a mutation | Code at a visit milestone |
| 6 | Codex bounty: find 3 conditional rares | Performance pass on low-end phone, D7 and D28 review | Screenshot contest (cosmetic prize) |
| 7 | Featured wreck: trucks and buses | Start the bigger update, small ad test if healthy | Teaser clips |
| 8 | Seasonal paint set event | Bigger update: new region or tier | Big patch notes, YouTuber outreach with a secret hook |
Burnout guardrails: one no-release week per 6 to 8, weekly rotation work capped at 2 hours, hotfixes on weekdays only.
Patch notes format: headline feature with a clip, then New, Changed, Economy (explain every price change), Fixes, Known issues.
