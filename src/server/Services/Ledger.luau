--!strict
-- Ledger (planner E1): the ONLY place that changes data.money.
--   Ledger.source(player, kind, amount)  adds money (sell, contract, event, codex, objective, barn, sinister, ...)
--   Ledger.sink(player, kind, amount)    removes money, returns false if the player cannot afford it
-- Every call: AnalyticsService:LogEconomyEvent (pcall, skipped in Studio), session totals by kind, a rolling
-- one-hour cash window, and flags. Flags (ring buffer of 200, warn, AnalyticsService custom event
-- "anti_cheat_flag"): cash per hour over FLAG_MULTIPLIER x the tier ceiling; one transaction over
-- OUTLIER_MULTIPLIER x the median of its kind; money that changed without the Ledger (shadow check).
-- Funnel: Ledger.funnel(player, step) logs onboarding steps once per profile (discoveries funnel_<n>).

local AnalyticsService = game:GetService("AnalyticsService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ServerStorage = game:GetService("ServerStorage")

local EconomyLimits = require(game.ReplicatedStorage.Shared.Config.EconomyLimits)
local DataService = require(script.Parent.DataService)
local Pace = require(game.ReplicatedStorage.Shared.Config.Pace)
local IncomeRate = require(game.ReplicatedStorage.Shared.Config.IncomeRate)
local MoveGuard = require(game.ReplicatedStorage.Shared.Config.MoveGuard)
local Flags = require(script.Parent.Parent.Flags)

local Ledger = {}

-- Coins per minute per loop for each player here (V2-16). Studio: DevLedger(player, "pace").
local pace: { [Player]: Pace.State } = {}

-- Earning over the last half hour, for the goal line's time estimate (LAUNCH_SPECS L7).
local income: { [Player]: IncomeRate.State } = {}

local function incomeOf(player: Player): IncomeRate.State
	local state = income[player]
	if not state then
		state = IncomeRate.new(os.clock())
		income[player] = state
	end
	return state
end

-- Coins per minute this player earns by playing (nil while there is too little play to say).
function Ledger.incomePerMinute(player: Player): number?
	local state = income[player]
	return if state then IncomeRate.perMinute(state, os.clock()) else nil
end

local function paceOf(player: Player): Pace.State
	local state = pace[player]
	if not state then
		state = Pace.new(os.clock())
		pace[player] = state
	end
	return state
end

-- Sent once, when a player leaves: one custom event per loop that has enough data, valued in coins per minute.
local function logPace(player: Player)
	local state = pace[player]
	if not state or RunService:IsStudio() then
		return
	end
	for _, row in Pace.rows(state) do
		if row.enough then
			pcall(function()
				AnalyticsService:LogCustomEvent(
					player,
					"coins_per_min_" .. row.loop,
					math.floor(row.perMinute)
				)
			end)
		end
	end
end

Ledger.KINDS = {
	sell = "Gameplay",
	partsale = "Gameplay",
	restore = "Gameplay",
	recovery = "Gameplay",
	auction = "Gameplay", -- player to player: buyer sink, seller source, the fee is burned
	contract = "Gameplay",
	quest = "Gameplay", -- C104
	crew_hire = "Gameplay", -- C99
	crew_wage = "Gameplay", -- C99
	season_pass = "Gameplay", -- C102
	legend_contract = "Gameplay", -- C100
	vehicle_repair = "Gameplay", -- C108
	event = "TimedReward",
	codex = "Gameplay",
	objective = "Onboarding",
	barn = "Gameplay",
	sinister = "Gameplay",
	rush = "TimedReward",
	shop = "Shop",
	upgrade = "Shop",
	plot = "Shop",
	fee = "Gameplay",
	goal = "Gameplay", -- C187: daily and weekly goal rewards
	recall = "Gameplay", -- C177: truck recall fee sink
	parts = "Shop",
	decor = "Shop",
	daily = "TimedReward",
	trophy_unlock = "TimedReward", -- C181: weekly top 3 earners get trophy cosmetic reward
	rumor = "TimedReward",
	code = "TimedReward", -- Config/Codes coin rewards (small, once per player)
	trial = "TimedReward", -- C157: time trial reward
	legend = "TimedReward", -- C157: Legend quest step reward
} :: { [string]: string }

Ledger.FUNNEL = { "spawn", "first_dismantle", "first_sell", "first_purchase", "first_contract" }

type Session = {
	totals: { [string]: number }, -- +sources and -sinks by kind
	window: { { t: number, amount: number } }, -- sources in the last hour
	shadow: number?, -- money the Ledger expects
	lastJumpLog: number?,
}

local sessions: { [Player]: Session } = {}
local recentByKind: { [string]: { number } } = {}
Ledger.flags = {} :: { { userId: number, reason: string, at: number } }

local IS_STUDIO = RunService:IsStudio()

local function session(player: Player): Session
	local s = sessions[player]
	if not s then
		s = { totals = {}, window = {}, shadow = nil }
		sessions[player] = s
	end
	return s
end

local function flag(player: Player, reason: string)
	warn(string.format("[Ledger] FLAG %s (%d): %s", player.Name, player.UserId, reason))
	table.insert(Ledger.flags, { userId = player.UserId, reason = reason, at = os.time() })
	if #Ledger.flags > 200 then
		table.remove(Ledger.flags, 1)
	end
	if not IS_STUDIO then
		pcall(function()
			AnalyticsService:LogCustomEvent(player, "anti_cheat_flag", 1)
		end)
	end
end

local function median(list: { number }): number
	local sorted = table.clone(list)
	table.sort(sorted)
	return sorted[math.ceil(#sorted / 2)]
end

local function logEconomy(
	player: Player,
	flow: Enum.AnalyticsEconomyFlowType,
	kind: string,
	amount: number,
	ending: number
)
	if IS_STUDIO then
		return
	end
	pcall(function()
		AnalyticsService:LogEconomyEvent(
			player,
			flow,
			"Cash",
			amount,
			ending,
			Ledger.KINDS[kind] or "Gameplay",
			kind
		)
	end)
end

local function check(player: Player, s: Session, kind: string, amount: number)
	-- Outlier against the median of this kind (server-wide recent samples).
	local list = recentByKind[kind]
	if not list then
		list = {}
		recentByKind[kind] = list
	end
	if
		#list >= EconomyLimits.MIN_SAMPLES
		and amount > EconomyLimits.OUTLIER_MULTIPLIER * median(list)
	then
		flag(player, string.format("outlier %s %d (median %d)", kind, amount, median(list)))
	end
	table.insert(list, amount)
	if #list > 50 then
		table.remove(list, 1)
	end
	-- Rolling hour.
	local now = os.time()
	table.insert(s.window, { t = now, amount = amount })
	while s.window[1] and now - s.window[1].t > 3600 do
		table.remove(s.window, 1)
	end
	local hour = 0
	for _, e in s.window do
		hour += e.amount
	end
	if Flags.enabled("walletJump") then -- C78, log only
		local over, sum = MoveGuard.walletJump(s.window, now)
		if over and now - (s.lastJumpLog or 0) >= MoveGuard.WALLET_LOG_GAP then
			s.lastJumpLog = now
			flag(player, string.format("wallet jump %d coins in 60 s", sum))
			pcall(function() -- C81
				require(script.Parent.TelemetryService).report(
					player,
					"walletJump",
					{ coins = sum }
				)
			end)
		end
	end
	local tier = player:GetAttribute("Tier")
	local ceiling = EconomyLimits.CASH_PER_HOUR[if typeof(tier) == "number" then tier else 0]
		or EconomyLimits.CASH_PER_HOUR[0]
	if hour > EconomyLimits.FLAG_MULTIPLIER * ceiling and not s.totals["_hourFlagged"] then
		s.totals["_hourFlagged"] = 1
		flag(
			player,
			string.format(
				"cash per hour %d over %d x %d",
				hour,
				EconomyLimits.FLAG_MULTIPLIER,
				ceiling
			)
		)
	end
end

-- Health repair only (HealthService): sets cash to a clamped value. Kept here so every cash write stays in the Ledger.
function Ledger.repairCash(player: Player, value: number)
	local data: any = DataService.get(player)
	if data then
		data.money = value
		DataService.markDirty(player)
	end
end

function Ledger.source(player: Player, kind: string, amount: number): boolean
	local data = DataService.get(player)
	if not data or amount ~= amount or amount <= 0 or amount == math.huge then
		return false
	end
	if not Ledger.KINDS[kind] then
		warn("[Ledger] unknown kind " .. kind)
	end
	local s = session(player)
	if s.shadow == nil then
		s.shadow = data.money
	end
	data.money += amount
	s.shadow = (s.shadow :: number) + amount
	s.totals[kind] = (s.totals[kind] or 0) + amount
	Pace.earn(paceOf(player), kind, amount, os.clock())
	IncomeRate.add(incomeOf(player), kind, amount, os.clock())
	logEconomy(player, Enum.AnalyticsEconomyFlowType.Source, kind, amount, data.money)
	check(player, s, kind, amount)
	return true
end

function Ledger.sink(player: Player, kind: string, amount: number): boolean
	local data = DataService.get(player)
	if not data or amount ~= amount or amount < 0 or amount == math.huge or data.money < amount then
		return false
	end
	local s = session(player)
	if s.shadow == nil then
		s.shadow = data.money
	end
	data.money -= amount
	s.shadow = (s.shadow :: number) - amount
	s.totals[kind] = (s.totals[kind] or 0) - amount
	Pace.spend(paceOf(player), os.clock())
	logEconomy(player, Enum.AnalyticsEconomyFlowType.Sink, kind, amount, data.money)
	return true
end

-- Onboarding funnel step (1..#FUNNEL), logged once per profile.
-- Fires (player, step, name) the first time each onboarding step happens for a profile.
Ledger.funnelReached = Instance.new("BindableEvent")

function Ledger.funnel(player: Player, step: number)
	local data = DataService.get(player)
	local name = Ledger.FUNNEL[step]
	if not data or not name then
		return
	end
	local key = "funnel_" .. step
	if data.discoveries[key] then
		return
	end
	data.discoveries[key] = true
	DataService.markDirty(player)
	Ledger.funnelReached:Fire(player, step, name) -- first time only; CelebrateService listens
	if IS_STUDIO then
		print(string.format("[Ledger] funnel step %d %s (%s)", step, name, player.Name))
		return
	end
	pcall(function()
		AnalyticsService:LogOnboardingFunnelStepEvent(player, step, name)
	end)
end

function Ledger.totals(player: Player): { [string]: number }
	return session(player).totals
end

function Ledger.start()
	-- Shadow check: money that changed without going through the Ledger.
	task.spawn(function()
		while true do
			task.wait(EconomyLimits.SHADOW_CHECK_SECONDS)
			for player, s in sessions do
				local data = DataService.get(player)
				if data and s.shadow ~= nil and data.money ~= s.shadow then
					flag(
						player,
						string.format(
							"unexplained money change %d (ledger expected %d)",
							data.money,
							s.shadow :: number
						)
					)
					s.shadow = data.money
				end
			end
		end
	end)
	-- Every player gets a session (and the funnel spawn step) once the profile is loaded.
	local function onAdded(player: Player)
		task.spawn(function()
			for _ = 1, 120 do
				local data = DataService.get(player)
				if data then
					paceOf(player) -- the clock starts when the profile is ready
					incomeOf(player)
					session(player).shadow = data.money
					Ledger.funnel(player, 1)
					return
				end
				task.wait(0.5)
			end
		end)
	end
	Players.PlayerAdded:Connect(onAdded)
	for _, p in Players:GetPlayers() do
		onAdded(p)
	end
	Players.PlayerRemoving:Connect(function(player: Player)
		logPace(player)
		sessions[player] = nil
		pace[player] = nil
		income[player] = nil
	end)
	-- The client works out "about 25 min" from this (IncomeRate.describe); nil attribute = no estimate yet.
	task.spawn(function()
		while true do
			task.wait(IncomeRate.PUBLISH_SECONDS)
			for player in income do
				local rate = Ledger.incomePerMinute(player)
				player:SetAttribute("IncomePerMin", if rate then math.floor(rate + 0.5) else nil)
			end
		end
	end)

	if IS_STUDIO then
		-- DevLedger(player, action): "info" prints totals by kind and flags; "exploit" adds 1,000,000 money
		-- directly (NOT through the Ledger) to prove the shadow check flags it.
		local dev = Instance.new("BindableEvent")
		dev.Name = "DevLedger"
		dev.Parent = ServerStorage
		dev.Event:Connect(function(player: Player, action: string)
			local data = DataService.get(player)
			if action == "exploit" and data then
				data.money += 1000000 -- deliberate: simulates an exploit outside the Ledger
			end
			if action == "pace" then
				local state = paceOf(player)
				local rows = Pace.rows(state)
				print(
					string.format(
						"[Pace] played %.1f min, first pay %s s, first buy %s s, bonuses %d, spread %s (target %d)",
						(os.clock() - state.joined) / 60,
						tostring(state.firstPay and math.floor(state.firstPay)),
						tostring(state.firstBuy and math.floor(state.firstBuy)),
						state.bonus,
						tostring(Pace.spread(rows)),
						Pace.TARGET_SPREAD
					)
				)
				for _, row in rows do
					print(
						string.format(
							"[Pace] %s: %d coins, %d payments, %.1f min, %.0f per min%s",
							row.loop,
							row.coins,
							row.payments,
							row.minutes,
							row.perMinute,
							if row.enough then "" else " (too little data)"
						)
					)
				end
				return
			end
			local parts = {}
			for kind, v in Ledger.totals(player) do
				table.insert(parts, kind .. "=" .. v)
			end
			table.sort(parts)
			local last = Ledger.flags[#Ledger.flags]
			print(
				"[DevLedger]",
				action,
				"money",
				data and data.money,
				"totals",
				table.concat(parts, " "),
				"flags",
				#Ledger.flags,
				"last",
				last and last.reason
			)
		end)
	end
end

return Ledger
