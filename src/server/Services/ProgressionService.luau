--!strict
-- ProgressionService: unlocks shop tiers from lifetime earnings. Call check(player) after earning money.
-- Unlocks are stored as unlocks["tier_N"] so ShopService can read them; they are saved with the profile.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Progression = require(ReplicatedStorage.Shared.Config.Progression)
local DataService = require(script.Parent.DataService)
local NotifyService = require(script.Parent.NotifyService)
local ObjectiveService = require(script.Parent.ObjectiveService)
local BadgeAwardService = require(script.Parent.BadgeAwardService)

local ProgressionService = {}

function ProgressionService.check(player: Player)
	local data = DataService.get(player)
	if not data then
		return
	end
	for _, tier in Progression do
		local key = "tier_" .. tier.tier
		if not data.unlocks[key] and data.stats.totalEarned >= tier.earned then
			data.unlocks[key] = true
			DataService.markDirty(player)
			NotifyService.send(player, tier.message)
			pcall(function() -- C149: log-only telemetry
				local T = require(script.Parent.TelemetryService)
				T.report(
					player,
					"tierUp",
					{ tier = tier.tier, hoursPlayed = T.secondsIn(player, os.clock()) / 3600 }
				)
			end)
			BadgeAwardService.award(player, "tier_" .. tier.tier)
			if tier.tier == 1 then
				ObjectiveService.report(player, "reach_tier1")
			end
			ObjectiveService.sendState(player)
		end
	end
end

return ProgressionService
