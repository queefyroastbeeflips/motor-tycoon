--!strict
-- WeeklyBoardService (C181, flag weeklyBoard): publishes the top three earners this week as the display-only
-- ReplicatedStorage attribute WeeklyBoard. Gain = totalEarned now minus the value saved when the player's week began
-- (discoveries.wk_period / wk_base, written on first sight each week). Only players in this server are ranked.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Flags = require(script.Parent.Parent.Flags)
local DataService = require(script.Parent.DataService)
local WeeklyBoard = require(ReplicatedStorage.Shared.Config.WeeklyBoard)

local WeeklyBoardService = {}

local function gainFor(player: Player): number?
	local data = DataService.get(player)
	if not data then
		return nil
	end
	local week = math.floor(os.time() / 86400 / 7)
	local d = data.discoveries :: any
	local earned = (data.stats :: any).totalEarned
	earned = if typeof(earned) == "number" then earned else 0
	if d.wk_period ~= week then
		d.wk_period = week
		d.wk_base = earned
	end
	return earned - (if typeof(d.wk_base) == "number" then d.wk_base else earned)
end

function WeeklyBoardService.publish()
	if not Flags.enabled("weeklyBoard") then
		ReplicatedStorage:SetAttribute("WeeklyBoard", nil)
		return
	end
	local entries = {}
	for _, p in Players:GetPlayers() do
		local gain = gainFor(p)
		if gain then
			table.insert(entries, { name = p.DisplayName, gain = gain })
		end
	end
	ReplicatedStorage:SetAttribute(
		"WeeklyBoard",
		table.concat(WeeklyBoard.lines(WeeklyBoard.top(entries)), "\n")
	)
end

function WeeklyBoardService.start()
	task.spawn(function()
		while true do
			pcall(WeeklyBoardService.publish)
			task.wait(60)
		end
	end)
end

return WeeklyBoardService
