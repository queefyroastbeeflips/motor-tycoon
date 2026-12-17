--!strict
-- GoalsService (C187, flag goalsBoard): Daily and Weekly goals board. Three goals each; progress is the change in the
-- player's own stats counters since the period began, so nothing new needs hooking into other services. A finished goal
-- pays automatically (Ledger kind "goal"); finishing all three dailies on consecutive days grows a streak bonus.
-- State is plain numbers in data.discoveries: goals_<d|w>_period, goals_<d|w>_base_<i>, goals_<d|w>_paid_<i>,
-- goals_streak, goals_streak_day. The period number is written BEFORE paying, so a goal can never pay twice.
-- The client only reads the attributes GoalsDaily / GoalsWeekly (lines joined by newline) and GoalsStreak.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Flags = require(script.Parent.Parent.Flags)
local DataService = require(script.Parent.DataService)
local Ledger = require(script.Parent.Ledger)
local NotifyService = require(script.Parent.NotifyService)
local Goals = require(ReplicatedStorage.Shared.Config.Goals)

local GoalsService = {}

local DAY = 86400

local function num(data: any, key: string): number
	local v = (data.discoveries :: any)[key]
	return if typeof(v) == "number" then v else 0
end

local function periodOf(kind: string): number
	local day = math.floor(os.time() / DAY)
	return if kind == "weekly" then math.floor(day / 7) else day
end

local function stat(data: any, name: string): number
	local v = (data.stats :: any)[name]
	return if typeof(v) == "number" then v else 0
end

-- Start a fresh period for this kind if the saved one is old.
local function rollover(data: any, kind: string, prefix: string, period: number)
	if num(data, "goals_" .. prefix .. "_period") == period then
		return
	end
	local goals = Goals.pick(kind, period)
	for i, goal in goals do
		(data.discoveries :: any)["goals_" .. prefix .. "_base_" .. i] = stat(data, goal.stat);
		(data.discoveries :: any)["goals_" .. prefix .. "_paid_" .. i] = 0
	end
	(data.discoveries :: any)["goals_" .. prefix .. "_period"] = period
end

local function sweepKind(player: Player, data: any, kind: string, prefix: string): { string }
	local period = periodOf(kind)
	rollover(data, kind, prefix, period)
	local goals = Goals.pick(kind, period)
	local lines = {}
	local allPaid = true
	for i, goal in goals do
		local base = num(data, "goals_" .. prefix .. "_base_" .. i)
		local paidKey = "goals_" .. prefix .. "_paid_" .. i
		local claimed = num(data, paidKey) == 1
		local progress = Goals.progress(goal, stat(data, goal.stat), base)
		if not claimed and progress >= goal.target then
			(data.discoveries :: any)[paidKey] = 1 -- first: never pay twice
			claimed = true
			if Ledger.source(player, "goal", goal.reward) then
				DataService.markDirty(player)
				NotifyService.send(
					player,
					string.format("Goal done: %s. +$%d", goal.label, goal.reward)
				)
			end
		end
		allPaid = allPaid and claimed
		table.insert(lines, Goals.line(goal, progress, claimed))
	end
	if kind == "daily" and allPaid and num(data, "goals_streak_day") ~= period then
		local last = num(data, "goals_streak_day")
		local streak = if last == period - 1 then num(data, "goals_streak") + 1 else 1
		(data.discoveries :: any).goals_streak_day = period;
		(data.discoveries :: any).goals_streak = streak
		local bonus = Goals.streakBonus(streak)
		if Ledger.source(player, "goal", bonus) then
			DataService.markDirty(player)
			NotifyService.send(
				player,
				string.format("All daily goals done! Streak %d, bonus +$%d", streak, bonus)
			)
		end
	end
	return lines
end

function GoalsService.sweep(player: Player)
	if not Flags.enabled("goalsBoard") then
		player:SetAttribute("GoalsDaily", nil)
		player:SetAttribute("GoalsWeekly", nil)
		player:SetAttribute("GoalsStreak", nil)
		return
	end
	local data = DataService.get(player)
	if not data then
		return
	end
	player:SetAttribute("GoalsDaily", table.concat(sweepKind(player, data, "daily", "d"), "\n"))
	player:SetAttribute("GoalsWeekly", table.concat(sweepKind(player, data, "weekly", "w"), "\n"))
	player:SetAttribute("GoalsStreak", num(data, "goals_streak"))
end

function GoalsService.start()
	task.spawn(function()
		while true do
			task.wait(10)
			for _, player in Players:GetPlayers() do
				pcall(GoalsService.sweep, player)
			end
		end
	end)
end

return GoalsService
