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

## Feature flags at launch (refreshed 2026-12-16 from src/server/Flags.luau, claude C139)

63 flags: 22 on, 41 off. Off means the feature does nothing and shows nothing. Turning one on is an owner step in Flags.luau plus the evidence named in docs/RELEASE_CHECKLIST_FOR_OWNER.md. `python tools/check_all.py` fails if a flag is missing from this section.

Week 1 rule: ship the on list as is. Add at most one off flag per Saturday slot, smallest blast radius first, and watch wallet jumps and save_failed for a week before the next.

### On at launch

- `towing`: TowService: tow hitches, wreck hauling and the Dismantle Bay
- `convoys`: ConvoyService: the convoy order board
- `daily`: DailyService: the daily streak reward
- `events`: EventService and ScrapRushService: timed world events and Scrap Rush
- `friendsBonus`: FriendsService: +5% sales per friend in the server, up to +15% (owner turned on 2026-12-06)
- `sprint`: V2-13: sprint with stamina (SprintService)
- `plotBackups`: P-1: keep 3 rolling copies of the plot in the saved record (Config/PlotBackups), safety ne...
- `moderation`: owner 2026-12-15 on; C57: report/block remotes and trade block check (ModerationService)
- `retention`: owner 2026-12-15 on; C54: day-14 bolts and the come-back bonus in DailyService (Config/Dai...
- `guide`: the marker that points to the current goal (GuideService)
- `firstTips`: GAME_BIBLE 22.9: first-time tips, once each (FirstTipService, Config/FirstTips)
- `headlights`: LAUNCH_SPECS L3: truck headlights, auto at dusk (LightsService, Headlights.client)
- `timing`: LAUNCH_SPECS L10: Speedway lap clock and Stunt Park jump distance (CheckpointService)
- `arrivalBanner`: LAUNCH_SPECS L10: the region arrival banner (ArrivalService)
- `recallFee`: owner 2026-12-15: game was too easy; C71: Bring truck costs coins by distance, waits a few...
- `truckHelp`: LAUNCH_SPECS L9: Flip truck and Bring my truck (TruckHelpService)
- `regionSpawner`: ECONOMY_CHECK E2: fill the map lane's salvage spots in every open region
- `regionRichness`: ECONOMY_CHECK E3: region richness, region materials, tool yield on every wreck type
- `townRep`: owner 2026-12-15 on; C76: sales in a town earn favors and reputation levels (TownRepService)
- `wreckStories`: owner 2026-12-15 on; C74: salvaging a wreck reveals a found-history; logbook pays mileston...
- `radioClues`: owner 2026-12-15 on; C73: the old radio gives a vague spoken clue instead of coordinates (...
- `ropeStrain`: owner 2026-12-15 on; C75: rain and storm raise winch rope strain (Config/Winch.STRAIN_MULT)

### Off at launch (each needs its own go decision)

- `convoyV2`: ConvoyService v2: multi-material orders, team bonus, receipt, ConvoyState remote (docs/DES...
- `partRarity`: V2-1: wrecks roll part rarity and condition, which scales their material pay
- `physicalParts`: V2-3: stripped parts appear as objects to carry (needs partRarity)
- `plotAccess`: V2-8: trusted and blocked lists for yards (PermissionService)
- `wheelMeshes`: C-2: imported tyre, rim and brake meshes on the wheels (needs ids in Config/WheelMeshes.IDS)
- `carMeshes`: C-2: imported car meshes on the chassis (needs ids in Config/CarMeshes.IDS)
- `towRating`: C-1: vehicles need a tow rating for the wreck class (Config/TowRules)
- `recipes`: V2-11: upgrades built from parts at the Starter Garage (needs physicalParts)
- `building`: V2-9: building pieces on your own yard (BuildService)
- `wreckClasses`: V2-14: road wrecks come in several classes (needs physicalParts)
- `restore`: V2-10: the Restoration Bench (needs physicalParts)
- `barnKeys`: V2-15: garage keys and the locked garage in the hidden barn (needs physicalParts)
- `rolls`: Gold Bolts and crates (docs/DESIGN/ROLLS_AUCTION_PREMIUM.md)
- `vehicleSkins`: vehicle skin crate and garage preview (docs/DESIGN/VEHICLE_SKINS.md)
- `winch`: V2-12: winch your truck out of mud, and recovery jobs (WinchService)
- `auction`: the auction house on one server (AuctionService)
- `winchTiers`: C69: better cables also reel faster (Config/Winch.SPEED_MULT)
- `dailyJobs`: U5: Mayor Cho's daily jobs (JobService, Config/Jobs); needs the board UI before it goes on
- `trading`: player to player trading, no coins (TradeService, docs/TRADING_SPEC.md); OFF until the two...
- `tradingKill`: C80: true switches trading AND the auction house off (see docs/RELEASE_CHECKLIST_FOR_OWNER...
- `storyQuests`: C104: quest runner (QuestService); no dialogue UI or find objects yet
- `serverHealth`: C106: periodic data sanity sweep (HealthService); clamps only, never adds value
- `vehicleWear`: C108: per-vehicle wear (VehicleWearService); save field wear exists (schema v17) regardless
- `seasonPass`: C102: Season 1 pass XP and claims (SeasonPassService); premium needs a receipt handler (no...
- `dustbowl`: C101: dust storm attributes (DustbowlService); area still opens only via frontier + Region...
- `legacyStars`: C100: star count from lifetime earnings (LegacyService)
- `legendContract`: C100: daily Ironworks Teardown (LegendContractService); no wreck model yet
- `yardCrew`: C99: yard crew, wages and storage (YardCrewService); no remote or UI yet
- `skillRanks`: C98: four skills with ranks (SkillService); perks published as attributes
- `goalsBoard`: C187: Daily and Weekly goals board (GoalsService pays finished goals, Goals button panel)
- `weeklyBoard`: C181: weekly top earners board (no trophy cosmetic yet)
- `eventTeamBonus`: C185: event results line (the shared bonus itself is already always on)
- `weatherMud`: C184: weather chip with the mud change (mud itself already follows weather)
- `nightWrecks`: C179: glowing wreck marker (no visual change other than neon trim and light)
- `carShow`: C96: Car Show top-5 list (Config/CarShow, pure; no service or UI yet)
- `cosmeticTrack`: C94: free play-earned paints (CosmeticTrackService)
- `legendQuest`: C93: three chained goals after tier 3 (LegendQuestService)
- `timeTrials`: C92: server-validated time trials (TimeTrialService); no client hook yet
- `happenings`: C95: weekly theme attributes (HappeningsService); display only, needs a banner UI hook
- `goodSamaritan`: C91: small world-paid bonus per winch rescue and a title at 10 (Config/GoodSamaritan)
- `telemetry`: C81: log-only funnel events (TelemetryService, docs/DESIGN/TELEMETRY.md); no network
- `moveGuard`: C78: log-only speed and teleport lines (MoveGuardService); never punishes
- `walletJump`: C78: log-only line when a player earns over MoveGuard.WALLET_PER_MINUTE in 60 s (Ledger)
- `weeklyRescue`: C68: weekly winch rescue board numbers (WeeklyRescueService); needs the board UI hook
- `weeklyHaul`: C58: weekly haul board numbers (WeeklyHaulService, docs/IDEAS.md #9); needs the board UI hook
- `frontier`: map lane (Q26): false = roads into unfinished areas are barred and their plates hidden

Needs an owner decision before it goes on: `legendContract` (pays over the 25% faucet rule, see ECONOMY_SIM.md and BACKLOG C143), `trading` and `auction` (two-account Studio test), `seasonPass` premium (no receipt handler).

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
