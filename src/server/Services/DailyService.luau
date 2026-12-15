--!strict
-- DailyService: the daily streak. The first time a player joins on a new UTC day they get cash (Ledger kind
-- "daily"); every day you come back the streak grows. Missing a day pauses it: the next claim carries on from where
-- you were (bible decision 11: never punish a day away). The best is kept.
-- A 7-day cycle: day 3 unlocks the Daily Teal paint, day 7 gives a gold licence plate.
-- Saved as numbers in data.discoveries: daily_day (last paid day number), daily_streak, daily_best.
-- daily_day is written BEFORE paying so a day can never pay twice. Cosmetics are discoveries daily_tint, daily_plate.
-- Player attributes for the client: DailyStreak, DailyBest, DailyNext (cash for the next claim).

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local DataService = require(script.Parent.DataService)
local Ledger = require(script.Parent.Ledger)
local NotifyService = require(script.Parent.NotifyService)
local DailyRetention = require(game:GetService("ReplicatedStorage").Shared.Config.DailyRetention)

local DailyService = {}

local REWARDS = { 50, 75, 100, 125, 150, 175, 200 }
local DAY = 86400
local devOffsetDays = 0 -- Studio only (DevDaily)

local function today(): number
	local offset = if RunService:IsStudio() then devOffsetDays else 0
	return math.floor(os.time() / DAY) + offset
end

local function getNum(data: any, key: string): number
	local v = (data.discoveries :: any)[key]
	return if typeof(v) == "number" then v else 0
end

local function setNum(data: any, key: string, value: number)
	(data.discoveries :: any)[key] = value
end

local function cycleDay(streak: number): number
	return ((math.max(streak, 1) - 1) % #REWARDS) + 1
end

local function publish(player: Player, data: any)
	local streak = getNum(data, "daily_streak")
	player:SetAttribute("DailyStreak", streak)
	player:SetAttribute("DailyBest", getNum(data, "daily_best"))
	player:SetAttribute("DailyNext", REWARDS[cycleDay(streak + 1)])
end

-- Returns true if a reward was paid.
function DailyService.claim(player: Player): boolean
	if not require(script.Parent.Parent.Flags).enabled("daily") then
		return false -- kill switch (Flags.daily)
	end
	local data = DataService.get(player)
	if not data then
		return false
	end
	local now = today()
	local last = getNum(data, "daily_day")
	if last >= now then
		publish(player, data)
		return false
	end
	local retention = require(script.Parent.Parent.Flags).enabled("retention")
	local streak = getNum(data, "daily_streak")
	streak += 1 -- a missed day pauses the streak, it never restarts it (bible decision 11)
	setNum(data, "daily_day", now) -- first: never pay twice
	setNum(data, "daily_streak", streak)
	setNum(data, "daily_best", math.max(getNum(data, "daily_best"), streak))
	local day = cycleDay(streak)
	local cash = REWARDS[day]
	Ledger.source(player, "daily", cash)
	local extra = ""
	if retention then
		local back = DailyRetention.comebackBonus(last, now, cash)
		if back > 0 and Ledger.source(player, "daily", back) then
			extra ..= string.format(" Welcome back! +$%d.", back)
			player:SetAttribute("DailyComeback", back)
		end
		local fourteen = DailyRetention.fourteenBolts(streak)
		if fourteen > 0 then
			local Bolts = require(script.Parent.Bolts)
			if Bolts.add(player, fourteen) then
				extra ..= string.format(" +%d Gold Bolts for 14 days!", fourteen)
			end
		end
	end
	if day == 3 and not data.discoveries["daily_tint"] then
		data.discoveries["daily_tint"] = true
		extra ..= " New paint: Daily Teal!"
	elseif day == 7 and not data.discoveries["daily_plate"] then
		data.discoveries["daily_plate"] = true
		extra ..= " Your plate is now gold!"
	end
	if day == 7 then
		require(script.Parent.BadgeAwardService).award(player, "week_warrior")
		local Bolts = require(script.Parent.Bolts)
		if Bolts.add(player, Bolts.DAILY_SEVEN) then
			extra ..= string.format(" +%d Gold Bolts!", Bolts.DAILY_SEVEN)
		end
	end
	DataService.markDirty(player)
	publish(player, data)
	NotifyService.send(
		player,
		string.format("Daily streak: day %d (%d days so far). +$%d.%s", day, streak, cash, extra)
	)
	if extra ~= "" then
		task.defer(function()
			local ok, VehicleService = pcall(require, script.Parent.VehicleService)
			if ok and (VehicleService :: any).refreshPlate then
				(VehicleService :: any).refreshPlate(player)
			end
		end)
	end
	return true
end

-- Studio-only test hook: DailyService.dev(player, "next"|"skip"|"reset"|"info").
function DailyService.dev(player: Player, what: string): string
	if not RunService:IsStudio() then
		return "studio only"
	end
	local data = DataService.get(player)
	if not data then
		return "no data"
	end
	if what == "next" then
		devOffsetDays += 1
		DailyService.claim(player)
	elseif what == "skip" then
		devOffsetDays += 2
		DailyService.claim(player)
	elseif what == "reset" then
		setNum(data, "daily_day", 0)
		setNum(data, "daily_streak", 0)
		data.discoveries["daily_tint"] = nil
		data.discoveries["daily_plate"] = nil
		publish(player, data)
	end
	return string.format(
		"day=%d streak=%d best=%d tint=%s plate=%s",
		getNum(data, "daily_day"),
		getNum(data, "daily_streak"),
		getNum(data, "daily_best"),
		tostring(data.discoveries["daily_tint"] == true),
		tostring(data.discoveries["daily_plate"] == true)
	)
end

function DailyService.start()
	if RunService:IsStudio() then
		-- Command-bar hook (the command bar gets its own module copies, so it fires this instead of requiring us).
		local hook = Instance.new("BindableEvent")
		hook.Name = "DevDaily"
		hook.Parent = game:GetService("ServerStorage")
		hook.Event:Connect(function(player: Player, what: string)
			print("[DevDaily]", what, DailyService.dev(player, what))
		end)
	end
	local function onJoin(player: Player)
		task.spawn(function()
			local waited = 0
			while player.Parent and not DataService.get(player) and waited < 30 do
				waited += 1
				task.wait(1)
			end
			if player.Parent and DataService.get(player) then
				task.wait(4) -- let the HUD and toasts come up first
				DailyService.claim(player)
			end
		end)
	end
	Players.PlayerAdded:Connect(onJoin)
	for _, player in Players:GetPlayers() do
		onJoin(player)
	end
	-- A long session crossing midnight UTC: check again every few minutes.
	task.spawn(function()
		while true do
			task.wait(300)
			for _, player in Players:GetPlayers() do
				DailyService.claim(player)
			end
		end
	end)
end

return DailyService
