--!strict
-- Kill switches (item LC, Gate 1). One table of server flags: set a feature to false, publish, and it is off for every new
-- server within minutes. A feature that is off must do nothing at all (no prompts, no timers, no rewards).
-- Checked when each service starts, and again at the entry points that run later (daily claim).
-- Studio: ServerStorage.DevFlag:Fire(name, enabled) flips one at runtime for testing.
-- No remote editing yet (planned: a DataStore or MemoryStore override read on server start).

local RunService = game:GetService("RunService")

local Flags = {}

local state: { [string]: boolean } = {
	towing = true, -- TowService: tow hitches, wreck hauling and the Dismantle Bay
	convoys = true, -- ConvoyService: the convoy order board
	convoyV2 = false, -- ConvoyService v2: multi-material orders, team bonus, receipt, ConvoyState remote (docs/DESIGN/CONVOYS_V2.md)
	daily = true, -- DailyService: the daily streak reward
	events = true, -- EventService and ScrapRushService: timed world events and Scrap Rush
	partRarity = false, -- V2-1: wrecks roll part rarity and condition, which scales their material pay
	friendsBonus = true, -- FriendsService: +5% sales per friend in the server, up to +15% (owner turned on 2026-12-06)
	physicalParts = false, -- V2-3: stripped parts appear as objects to carry (needs partRarity)
	plotAccess = false, -- V2-8: trusted and blocked lists for yards (PermissionService)
	sprint = true, -- V2-13: sprint with stamina (SprintService)
	plotBackups = true, -- P-1: keep 3 rolling copies of the plot in the saved record (Config/PlotBackups), safety net so on
	wheelMeshes = false, -- C-2: imported tyre, rim and brake meshes on the wheels (needs ids in Config/WheelMeshes.IDS)
	carMeshes = false, -- C-2: imported car meshes on the chassis (needs ids in Config/CarMeshes.IDS)
	towRating = false, -- C-1: vehicles need a tow rating for the wreck class (Config/TowRules)
	recipes = false, -- V2-11: upgrades built from parts at the Starter Garage (needs physicalParts)
	building = false, -- V2-9: building pieces on your own yard (BuildService)
	wreckClasses = false, -- V2-14: road wrecks come in several classes (needs physicalParts)
	restore = false, -- V2-10: the Restoration Bench (needs physicalParts)
	restoration = true, -- C178: 3-stage barn-find chassis restore with parts salvage and rewards
	barnKeys = false, -- V2-15: garage keys and the locked garage in the hidden barn (needs physicalParts)
	rolls = false, -- Gold Bolts and crates (docs/DESIGN/ROLLS_AUCTION_PREMIUM.md)
	vehicleSkins = false, -- vehicle skin crate and garage preview (docs/DESIGN/VEHICLE_SKINS.md)
	winch = false, -- V2-12: winch your truck out of mud, and recovery jobs (WinchService)
	auction = false, -- the auction house on one server (AuctionService)
	winchTiers = false, -- C69: better cables also reel faster (Config/Winch.SPEED_MULT)
	moderation = true, -- owner 2026-12-15 on; C57: report/block remotes and trade block check (ModerationService)
	retention = true, -- owner 2026-12-15 on; C54: day-14 bolts and the come-back bonus in DailyService (Config/DailyRetention)
	dailyJobs = false, -- U5: Mayor Cho's daily jobs (JobService, Config/Jobs); needs the board UI before it goes on
	trading = false, -- player to player trading, no coins (TradeService, docs/TRADING_SPEC.md); OFF until the two-account Studio test passes
	guide = true, -- the marker that points to the current goal (GuideService)
	firstTips = true, -- GAME_BIBLE 22.9: first-time tips, once each (FirstTipService, Config/FirstTips)
	headlights = true, -- LAUNCH_SPECS L3: truck headlights, auto at dusk (LightsService, Headlights.client)
	timing = true, -- LAUNCH_SPECS L10: Speedway lap clock and Stunt Park jump distance (CheckpointService)
	arrivalBanner = true, -- LAUNCH_SPECS L10: the region arrival banner (ArrivalService)
	recallFee = true, -- owner 2026-12-15: game was too easy; C71: Bring truck costs coins by distance, waits a few seconds, refuses in open country and mud
	truckHelp = true, -- LAUNCH_SPECS L9: Flip truck and Bring my truck (TruckHelpService)
	regionSpawner = true, -- ECONOMY_CHECK E2: fill the map lane's salvage spots in every open region
	regionRichness = true, -- ECONOMY_CHECK E3: region richness, region materials, tool yield on every wreck type
	tradingKill = false, -- C80: true switches trading AND the auction house off (see docs/RELEASE_CHECKLIST_FOR_OWNER.md)
	storyQuests = false, -- C104: quest runner (QuestService); no dialogue UI or find objects yet
	serverHealth = false, -- C106: periodic data sanity sweep (HealthService); clamps only, never adds value
	vehicleWear = false, -- C108: per-vehicle wear (VehicleWearService); save field wear exists (schema v17) regardless
	seasonPass = false, -- C102: Season 1 pass XP and claims (SeasonPassService); premium needs a receipt handler (not built)
	dustbowl = false, -- C101: dust storm attributes (DustbowlService); area still opens only via frontier + Regions.OPEN
	legacyStars = false, -- C100: star count from lifetime earnings (LegacyService)
	legendContract = false, -- C100: daily Ironworks Teardown (LegendContractService); no wreck model yet
	yardCrew = false, -- C99: yard crew, wages and storage (YardCrewService); no remote or UI yet
	skillRanks = false, -- C98: four skills with ranks (SkillService); perks published as attributes
	goalsBoard = false, -- C187: Daily and Weekly goals board (GoalsService, Config/Goals, GoalsBoard.client)
	weeklyBoard = true, -- C181: top 3 weekly earners get trophy cosmetic (TrophyCosmeticService)
	trophyBolt = false, -- Keep the new contract reward disabled pending QA.
	eventTeamBonus = false, -- C185: event results panel (team bonus itself is always on)
	weatherMud = false, -- C184: weather HUD chip showing the mud change
	rivals = false, -- C180: rival scavengers (AI trucks race players to events)
	nightWrecks = false, -- C179: glowing wrecks at night (no slowdown/shrink on dry, just a visual)
	carShow = false, -- C96: Car Show top-5 board (CarShowService publishes CarShowBoard; CarShowBoard.client shows it)
	cosmeticTrack = false, -- C94: free play-earned paints (CosmeticTrackService)
	legendQuest = false, -- C93: three chained goals after tier 3 (LegendQuestService)
	timeTrials = false, -- C92: server-validated time trials (TimeTrialService); no client hook yet
	happenings = false, -- C95: weekly theme attributes (HappeningsService); display only, needs a banner UI hook
	goodSamaritan = false, -- C91: small world-paid bonus per winch rescue and a title at 10 (Config/GoodSamaritan)
	telemetry = false, -- C81: log-only funnel events (TelemetryService, docs/DESIGN/TELEMETRY.md); no network
	moveGuard = false, -- C78: log-only speed and teleport lines (MoveGuardService); never punishes
	walletJump = false, -- C78: log-only line when a player earns over MoveGuard.WALLET_PER_MINUTE in 60 s (Ledger)
	townRep = true, -- owner 2026-12-15 on; C76: sales in a town earn favors and reputation levels (TownRepService)
	wreckStories = true, -- owner 2026-12-15 on; C74: salvaging a wreck reveals a found-history; logbook pays milestones (WreckStoryService)
	radioClues = true, -- owner 2026-12-15 on; C73: the old radio gives a vague spoken clue instead of coordinates (Config/RadioClues)
	ropeStrain = true, -- owner 2026-12-15 on; C75: rain and storm raise winch rope strain (Config/Winch.STRAIN_MULT)
	weeklyRescue = false, -- C68: weekly winch rescue board numbers (WeeklyRescueService); needs the board UI hook
	weeklyHaul = false, -- C58: weekly haul board numbers (WeeklyHaulService, docs/IDEAS.md #9); needs the board UI hook
	frontier = false, -- map lane (Q26): false = roads into unfinished areas are barred and their plates hidden
}

-- C80: one master switch for everything that moves items between players. Set tradingKill to true (publish, or
-- DevFlag in Studio) and trading and the auction house stop at once, whatever their own flags say.
local KILLED_BY = { trading = "tradingKill", auction = "tradingKill" } :: { [string]: string }

function Flags.killed(name: string): boolean
	local switch = KILLED_BY[name]
	return switch ~= nil and state[switch] == true
end

function Flags.enabled(name: string): boolean
	if Flags.killed(name) then
		return false
	end
	local value = state[name]
	return value ~= false -- an unknown flag name counts as on, so a typo never silently turns a feature off
end

function Flags.set(name: string, value: boolean)
	state[name] = value
end

function Flags.names(): { string }
	local list = {}
	for name in state do
		table.insert(list, name)
	end
	table.sort(list)
	return list
end

if RunService:IsStudio() then
	-- C118: the log-only anti-exploit guards run in Studio sessions only, so false alerts show up in testing and never
	-- reach a live server (a live server has IsStudio() false and keeps them at the default off).
	state.moveGuard = true
	state.walletJump = true
	local hook = Instance.new("BindableEvent")
	hook.Name = "DevFlag"
	hook.Parent = game:GetService("ServerStorage")
	hook.Event:Connect(function(name: unknown, value: unknown)
		if typeof(name) == "string" and typeof(value) == "boolean" then
			Flags.set(name, value)
			print("[Flags]", name, "=", value)
		end
	end)
end

return Flags
