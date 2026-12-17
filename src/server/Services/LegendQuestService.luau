--!strict
-- LegendQuestService (C93, flag legendQuest): after tier 3, completes the next Legend step when its stat is met.
-- Done flags live in data.discoveries (booleans, no schema bump). Rewards go through Ledger.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Flags = require(script.Parent.Parent.Flags)
local DataService = require(script.Parent.DataService)
local Ledger = require(script.Parent.Ledger)
local NotifyService = require(script.Parent.NotifyService)
local LegendQuest = require(ReplicatedStorage.Shared.Config.LegendQuest)
local Tiers = require(ReplicatedStorage.Shared.Config.Tiers)

local LegendQuestService = {}

-- Call after anything that can move a stat. Completes at most all ready steps in order. Returns how many finished.
function LegendQuestService.check(player: Player): number
	if not Flags.enabled("legendQuest") then
		return 0
	end
	local data = DataService.get(player)
	if not data or Tiers.of(data.unlocks) < LegendQuest.MIN_TIER then
		return 0
	end
	-- Display only: the client shows this attribute.
	local function publish()
		player:SetAttribute("LegendGoal", LegendQuest.line(data.discoveries, data.stats))
	end
	local finished = 0
	while true do
		local step = LegendQuest.current(data.discoveries)
		if not step or not LegendQuest.met(step, data.stats) then
			break
		end
		data.discoveries[LegendQuest.key(step)] = true
		Ledger.source(player, "legend", step.reward)
		finished += 1
		local nxt = LegendQuest.current(data.discoveries)
		NotifyService.send(
			player,
			if nxt
				then ("Legend goal done: %s (+$%d)"):format(step.text, step.reward)
				else ("Title earned: %s (+$%d)"):format(LegendQuest.TITLE, step.reward)
		)
	end
	publish()
	if finished > 0 then
		DataService.markDirty(player)
	end
	return finished
end

return LegendQuestService
