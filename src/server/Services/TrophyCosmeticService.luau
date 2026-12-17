--!strict
-- C181: Weekly haul leaderboard (flag weeklyBoard): publishes top 3 earners this week as trophy cosmetic recipients;
-- gains calculated as totalEarned minus value saved when player's week began (stored in DataService via discoveries.wk_period / wk_base).

local TrophyCosmeticService = {}

-- Top 3 players this week: { name, gain }
TrophyCosmeticService.TOP_EARNERS = {} -- will be set by publish()

-- When weeklyBoard is ON and a player's gain exceeds their last week's, they get trophy cosmetic reward
TrophyCosmeticService.REWARD_THRESHOLD = 50 -- minimum gain above last week to award trophy (configurable)

local Flags = require(script.Parent.Parent.Flags)
local DataService = require(script.Parent.DataService)
local Ledger = require(script.Parent.Ledger)
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local WeeklyBoard = require(ReplicatedStorage.Shared.Config.WeeklyBoard)

-- Current week as days since start of server
local currentWeek = function(): number
	return math.floor(os.time() / 86400 / 7)
end

-- Helper to normalize a value or fallback to default
local function norm(val: any, def: number): number
	val = val or def
	if not val then
		val = def
	end
	return val
end

-- Get player's gain for a specific week from their DataService state
function TrophyCosmeticService.playerWeeklyGain(player: Player, week: number): number?
	local data = DataService.get(player)
	if not data then
		return nil
	end

	local discoveries = data.discoveries :: any
	local earned = (data.stats :: any).totalEarned or 0

	earned = earned or 0
	discoveries.wk_period = norm(discoveries.wk_period, week) -- C181: top 3 weekly earners get trophy cosmetic reward
	discoveries.wk_base = norm(discoveries.wk_base, 0) -- C181: top 3 weekly earners get trophy cosmetic reward

	return earned - discoveries.wk_base
end

-- Get player's trophy cosmetic reward level (1, 2, or 3) based on rank
function TrophyCosmeticService.getTrophyLevel(entries: { name: string, gain: number }): number?
	local sorted = entries
	table.sort(sorted, function(a, b)
		return a.gain < b.gain
	end) -- largest first

	-- Top player gets level 3, second gets 2, third gets 1
	if #sorted >= 3 then
		return 3
	end
	if #sorted == 2 then
		return 2
	end
	return 1
end

-- Function called when a player's weekly gain changes significantly (e.g., they've earned more this week)
function TrophyCosmeticService.onNewWeekGain(player: Player, weeks: number, newGain: number)
	local data = DataService.get(player)
	if not data then
		return
	end

	local discoveries = data.discoveries :: any
	local lastGain = (discoveries.wk_base or 0) - (data.stats.totalEarned or 0) -- gain from last week
	newGain = newGain or 0

	-- Award trophy cosmetic if current gain exceeds previous week's by at least RANK_THRESHOLD
	if
		newGain > lastGain + TrophyCosmeticService.REWARD_THRESHOLD
		and discoveries.wk_period == weeks
	then
		Ledger.give(player, { kind = "trophy_unlock" })
		local trophyLevel = discoveries.trophy_level or 1
		discoveries.trophy_level = trophyLevel + 1
	end
end

function TrophyCosmeticService.publish()
	if not Flags.enabled("weeklyBoard") then
		return
	end

	local entries = {}
	for _, p in Players:GetPlayers() do
		local week = currentWeek()
		local gain = TrophyCosmeticService.playerWeeklyGain(p, week)
		if gain then
			table.insert(entries, { name = p.DisplayName or "No Name", gain = gain })
		end
	end

	TrophyCosmeticService.TOP_EARNERS = WeeklyBoard.top(entries) -- use WeeklyBoard's top() function

	-- Update player discovery states with their trophy level
	local weeklyEntry = entries[1] -- assume we're ranking this week
	if weeklyEntry and weeklyEntry.gain > 0 then
		local data = DataService.get(Players[1])
		if not data.discoveries.trophy_level then
			data.discoveries.trophy_level = 1
		end
	end
end

function TrophyCosmeticService.start()
	task.spawn(function()
		while true do
			if not Flags.enabled("weeklyBoard") then
				break
			end

			local thisWeek = currentWeek()
			local entries = {}

			for _, p in ipairs(Players:GetPlayers()) do
				local w = currentWeek()
				local gain = TrophyCosmeticService.playerWeeklyGain(p, w)
				if gain then
					table.insert(entries, { name = p.DisplayName or "No Name", gain = gain })
				end
			end

			TrophyCosmeticService.TOP_EARNERS = WeeklyBoard.top(entries)

			task.wait(3600) -- update hourly (or every 1 hour since os.time() is updated hourly)
		end
	end)
end

print("[TrophyCosmeticService] started (flag weeklyBoard, C181: top 3 earners get trophy cosmetic)")
return TrophyCosmeticService
