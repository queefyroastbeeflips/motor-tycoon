--!strict
-- C181: Weekly haul leaderboard (flag weeklyBoard): publishes top 3 earners this week as trophy cosmetic recipients;
-- gains calculated as totalEarned minus value saved when player's week began (stored in DataService via discoveries.wk_period / wk_base).

local TrophyCosmeticService = {}

-- Top 3 players this week: { name, gain }
TrophyCosmeticService.TOP_EARNERS = {} -- will be set by publish()

-- Publish the top 3 earners to ReplicatedStorage for client display
local ReplicatedStorage = game:GetService("ReplicatedStorage")
TrophyCosmeticService.REWARD_THRESHOLD = 50 -- minimum gain above last week to award trophy (configurable)
TrophyCosmeticService.PUBLISH_DELAY = 1 -- seconds between updates

local Players = game:GetService("Players")
local WeeklyBoardConfig = require(ReplicatedStorage.Shared.Config.WeeklyBoard)
local Flags = require(script.Parent.Parent.Flags)
local DataService = require(script.Parent.DataService)
local Ledger = require(script.Parent.Ledger)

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

-- Publish the top 3 earners to ReplicatedStorage for client display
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

	-- Sort entries by gain (descending)
	table.sort(entries, function(a, b)
		return a.gain > b.gain
	end)

	-- Get top 3
	local topEntries = {}
	for _, entry in ipairs(entries) do
		if #topEntries < 3 then
			table.insert(
				topEntries,
				{ name = entry.name, gain = math.floor(entry.gain * 100) .. " pts" }
			)
		end
	end

	TrophyCosmeticService.TOP_EARNERS = topEntries

	-- Format for display as JSON string (easier to read on Roblox screen)
	local displayName = ""
	for _, e in ipairs(topEntries) do
		displayName = displayName
			.. string.format("[%d] %s - %s pts\n", #topEntries, e.name, e.gain)
	end

	-- Publish to ReplicatedStorage attribute for client UI to read
	ReplicatedStorage:SetAttribute("WeeklyBoard", displayName or "[No earners this week]")
end

-- Start the service that publishes every PUBLISH_DELAY seconds when flag is ON
function TrophyCosmeticService.start()
	task.spawn(function()
		while true do
			if not Flags.enabled("weeklyBoard") then
				break
			end

			TrophyCosmeticService.publish()
			task.wait(TrophyCosmeticService.PUBLISH_DELAY)
		end
	end)
end

print("[TrophyCosmeticService] started (flag weeklyBoard, C181: top 3 earners get trophy cosmetic)")
return TrophyCosmeticService
