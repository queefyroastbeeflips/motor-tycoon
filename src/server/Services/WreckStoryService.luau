--!strict
-- WreckStoryService (C74, flag wreckStories): salvaging a wreck reveals the next story in the player's logbook. Logbook
-- milestones pay small one-time coins through Ledger. Saved in data.discoveries; no schema change.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Flags = require(script.Parent.Parent.Flags)
local DataService = require(script.Parent.DataService)
local Ledger = require(script.Parent.Ledger)
local NotifyService = require(script.Parent.NotifyService)
local WreckStories = require(ReplicatedStorage.Shared.Config.WreckStories)

local WreckStoryService = {}

-- Returns true when a new story was revealed.
function WreckStoryService.reveal(player: Player, typeId: string): boolean
	if not Flags.enabled("wreckStories") or not WreckStories.isWreck(typeId) then
		return false
	end
	local data = DataService.get(player)
	if not data then
		return false
	end
	local story = WreckStories.next(data.discoveries, player.UserId)
	if not story then
		return false
	end
	data.discoveries[WreckStories.key(story.id)] = true
	DataService.markDirty(player)
	NotifyService.send(player, "Found: " .. WreckStories.text(story))
	player:SetAttribute("WreckStoryLast", WreckStories.text(story)) -- C152, display only (map legend)
	local found = WreckStories.countFound(data.discoveries)
	for _, m in WreckStories.MILESTONES do
		local key = WreckStories.milestoneKey(m.count)
		if found >= m.count and not data.discoveries[key] then
			data.discoveries[key] = true
			Ledger.source(player, "codex", m.money)
			NotifyService.send(player, string.format("Logbook: %d stories, +$%d", m.count, m.money))
		end
	end
	return true
end

return WreckStoryService
