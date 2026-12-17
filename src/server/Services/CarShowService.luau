--!strict
-- CarShowService (C96/C154, flag carShow): publishes the top garages by cosmetic score as ReplicatedStorage
-- attribute "CarShowBoard" (lines joined by newline). Read-only display; pays nothing, takes no client input.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Flags = require(script.Parent.Parent.Flags)
local DataService = require(script.Parent.DataService)
local CarShow = require(ReplicatedStorage.Shared.Config.CarShow)
local Codex = require(ReplicatedStorage.Shared.Config.Codex)
local Paint = require(ReplicatedStorage.Shared.Config.Paint)

local CarShowService = {}

function CarShowService.publish()
	if not Flags.enabled("carShow") then
		ReplicatedStorage:SetAttribute("CarShowBoard", nil)
		return
	end
	local entries: { CarShow.Entry } = {}
	for _, player in Players:GetPlayers() do
		local data = DataService.get(player)
		if data and CarShow.eligible(tonumber(player:GetAttribute("Tier")) or 0) then
			local codex = Codex.countEntries(data.discoveries)
			local paints = CarShow.paintCount(Paint.COLORS, data.discoveries, codex)
			table.insert(entries, {
				name = player.DisplayName,
				userId = player.UserId,
				score = CarShow.score(paints, 0),
			})
		end
	end
	ReplicatedStorage:SetAttribute(
		"CarShowBoard",
		table.concat(CarShow.boardLines(CarShow.top(entries)), "\n")
	)
end

function CarShowService.start()
	CarShowService.publish()
	task.spawn(function()
		while true do
			task.wait(120)
			pcall(CarShowService.publish)
		end
	end)
end

return CarShowService
