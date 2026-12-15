--!strict
-- LegacyService (C100, flag legacyStars): publishes LegacyStars on the player from lifetime earnings (nameplate,
-- yard sign and leaderboards read the attribute). Toasts at 1 star and each milestone.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Flags = require(script.Parent.Parent.Flags)
local DataService = require(script.Parent.DataService)
local NotifyService = require(script.Parent.NotifyService)
local Legacy = require(ReplicatedStorage.Shared.Config.Legacy)

local LegacyService = {}

function LegacyService.refresh(player: Player): number
	if not Flags.enabled("legacyStars") then
		return 0
	end
	local data: any = DataService.get(player)
	if not data then
		return 0
	end
	local stars = Legacy.stars(data.stats.totalEarned or 0)
	local seen = player:GetAttribute("LegacyStars")
	player:SetAttribute("LegacyStars", stars)
	if type(seen) == "number" and stars > seen then
		if stars == 1 then
			NotifyService.send(player, "Your first Legacy star")
		elseif Legacy.milestone(stars) > Legacy.milestone(seen) then
			NotifyService.send(player, "Legacy milestone: " .. stars .. " stars")
		end
	end
	return stars
end

function LegacyService.start()
	task.spawn(function()
		while true do
			task.wait(30)
			for _, p in game:GetService("Players"):GetPlayers() do
				pcall(LegacyService.refresh, p)
			end
		end
	end)
end

return LegacyService
