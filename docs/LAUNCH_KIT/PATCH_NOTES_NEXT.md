# Next patch notes (draft)

Player-facing text first, then the owner's flag table. Nothing below is live until its flag is switched on.

## What players will see

- **Season Pass screen** (J): weekly pass XP, free and premium tracks, claim buttons. Needs `seasonPass` on; premium needs a purchase handler that is not built, so ship free only.
- **Quest journal** (N): your story quests and current step. Needs `storyQuests`; nothing starts a quest yet, so it stays empty.
- **Legacy and Ironworks Teardown** (G): your star count and the daily team teardown. Needs `legacyStars` and `legendContract`; no wreck model yet.
- **Pass XP from play**: finishing a contract, selling a full load and finishing a quest step all earn pass XP once each.
- **The Dustbowl**: tier 4 and up only, with Sun-Baked wrecks worth 30% more. Still closed on the map (needs `dustbowl` and `frontier`). Six new desert wreck stories (26 in the logbook).
- **Clearer goals**: finishing a starter goal now says what you earned and what to do next.
- **Sound hooks** for skill rank up, pass level up and a new quest step (silent until sound ids are added).
- **Safer saves**: Season 1 progress numbers are checked when your data loads.

## Not in this patch

- Yard Crew (wages need a re-tune, see DECISIONS), crew-paid sound, quest find/talk triggers, Dustbowl radio lines (written, not wired).

## Every flag and its default (from src/server/Flags.luau)

| Flag | Default | Note |
|---|---|---|
| towing | ON | TowService: tow hitches, wreck hauling and the Dismantle Bay |
| convoys | ON | ConvoyService: the convoy order board |
| convoyV2 | off | ConvoyService v2: multi-material orders, team bonus, receipt, ConvoyState remote (docs/DESIGN/CONVOYS_V2.md) |
| daily | ON | DailyService: the daily streak reward |
| events | ON | EventService and ScrapRushService: timed world events and Scrap Rush |
| partRarity | off | V2-1: wrecks roll part rarity and condition, which scales their material pay |
| friendsBonus | ON | FriendsService: +5% sales per friend in the server, up to +15% (owner turned on 2026-12-06) |
| physicalParts | off | V2-3: stripped parts appear as objects to carry (needs partRarity) |
| plotAccess | off | V2-8: trusted and blocked lists for yards (PermissionService) |
| sprint | ON | V2-13: sprint with stamina (SprintService) |
| plotBackups | ON | P-1: keep 3 rolling copies of the plot in the saved record (Config/PlotBackups), safety net so on |
| wheelMeshes | off | C-2: imported tyre, rim and brake meshes on the wheels (needs ids in Config/WheelMeshes.IDS) |
| carMeshes | off | C-2: imported car meshes on the chassis (needs ids in Config/CarMeshes.IDS) |
| towRating | off | C-1: vehicles need a tow rating for the wreck class (Config/TowRules) |
| recipes | off | V2-11: upgrades built from parts at the Starter Garage (needs physicalParts) |
| building | off | V2-9: building pieces on your own yard (BuildService) |
| wreckClasses | off | V2-14: road wrecks come in several classes (needs physicalParts) |
| restore | off | V2-10: the Restoration Bench (needs physicalParts) |
| barnKeys | off | V2-15: garage keys and the locked garage in the hidden barn (needs physicalParts) |
| rolls | off | Gold Bolts and crates (docs/DESIGN/ROLLS_AUCTION_PREMIUM.md) |
| vehicleSkins | off | vehicle skin crate and garage preview (docs/DESIGN/VEHICLE_SKINS.md) |
| winch | off | V2-12: winch your truck out of mud, and recovery jobs (WinchService) |
| auction | off | the auction house on one server (AuctionService) |
| winchTiers | off | C69: better cables also reel faster (Config/Winch.SPEED_MULT) |
| moderation | ON | owner 2026-12-15 on; C57: report/block remotes and trade block check (ModerationService) |
| retention | ON | owner 2026-12-15 on; C54: day-14 bolts and the come-back bonus in DailyService (Config/DailyRetention) |
| dailyJobs | off | U5: Mayor Cho's daily jobs (JobService, Config/Jobs); needs the board UI before it goes on |
| trading | off | player to player trading, no coins (TradeService, docs/TRADING_SPEC.md); OFF until the two-account Studio test |
| guide | ON | the marker that points to the current goal (GuideService) |
| firstTips | ON | GAME_BIBLE 22.9: first-time tips, once each (FirstTipService, Config/FirstTips) |
| headlights | ON | LAUNCH_SPECS L3: truck headlights, auto at dusk (LightsService, Headlights.client) |
| timing | ON | LAUNCH_SPECS L10: Speedway lap clock and Stunt Park jump distance (CheckpointService) |
| arrivalBanner | ON | LAUNCH_SPECS L10: the region arrival banner (ArrivalService) |
| recallFee | ON | owner 2026-12-15: game was too easy; C71: Bring truck costs coins by distance, waits a few seconds, refuses in |
| truckHelp | ON | LAUNCH_SPECS L9: Flip truck and Bring my truck (TruckHelpService) |
| regionSpawner | ON | ECONOMY_CHECK E2: fill the map lane's salvage spots in every open region |
| regionRichness | ON | ECONOMY_CHECK E3: region richness, region materials, tool yield on every wreck type |
| tradingKill | off | C80: true switches trading AND the auction house off (see docs/RELEASE_CHECKLIST_FOR_OWNER.md) |
| storyQuests | off | C104: quest runner (QuestService); no dialogue UI or find objects yet |
| serverHealth | off | C106: periodic data sanity sweep (HealthService); clamps only, never adds value |
| vehicleWear | off | C108: per-vehicle wear (VehicleWearService); save field wear exists (schema v17) regardless |
| seasonPass | off | C102: Season 1 pass XP and claims (SeasonPassService); premium needs a receipt handler (not built) |
| dustbowl | off | C101: dust storm attributes (DustbowlService); area still opens only via frontier + Regions.OPEN |
| legacyStars | off | C100: star count from lifetime earnings (LegacyService) |
| legendContract | off | C100: daily Ironworks Teardown (LegendContractService); no wreck model yet |
| yardCrew | off | C99: yard crew, wages and storage (YardCrewService); no remote or UI yet |
| skillRanks | off | C98: four skills with ranks (SkillService); perks published as attributes |
| carShow | off | C96: Car Show top-5 list (Config/CarShow, pure; no service or UI yet) |
| cosmeticTrack | off | C94: free play-earned paints (CosmeticTrackService) |
| legendQuest | off | C93: three chained goals after tier 3 (LegendQuestService) |
| timeTrials | off | C92: server-validated time trials (TimeTrialService); no client hook yet |
| happenings | off | C95: weekly theme attributes (HappeningsService); display only, needs a banner UI hook |
| goodSamaritan | off | C91: small world-paid bonus per winch rescue and a title at 10 (Config/GoodSamaritan) |
| telemetry | off | C81: log-only funnel events (TelemetryService, docs/DESIGN/TELEMETRY.md); no network |
| moveGuard | off | C78: log-only speed and teleport lines (MoveGuardService); never punishes |
| walletJump | off | C78: log-only line when a player earns over MoveGuard.WALLET_PER_MINUTE in 60 s (Ledger) |
| townRep | ON | owner 2026-12-15 on; C76: sales in a town earn favors and reputation levels (TownRepService) |
| wreckStories | ON | owner 2026-12-15 on; C74: salvaging a wreck reveals a found-history; logbook pays milestones (WreckStoryServic |
| radioClues | ON | owner 2026-12-15 on; C73: the old radio gives a vague spoken clue instead of coordinates (Config/RadioClues) |
| ropeStrain | ON | owner 2026-12-15 on; C75: rain and storm raise winch rope strain (Config/Winch.STRAIN_MULT) |
| weeklyRescue | off | C68: weekly winch rescue board numbers (WeeklyRescueService); needs the board UI hook |
| weeklyHaul | off | C58: weekly haul board numbers (WeeklyHaulService, docs/IDEAS.md #9); needs the board UI hook |
| frontier | off | map lane (Q26): false = roads into unfinished areas are barred and their plates hidden |
