--!strict
-- CosmeticTrackService (C94, flag cosmeticTrack): unlocks free paints from play stats. Never takes or gives coins.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Flags = require(script.Parent.Parent.Flags)
local DataService = require(script.Parent.DataService)
local NotifyService = require(script.Parent.NotifyService)
local CosmeticTrack = require(ReplicatedStorage.Shared.Config.CosmeticTrack)

local CosmeticTrackService = {}

function CosmeticTrackService.check(player: Player): number
	if not Flags.enabled("cosmeticTrack") then
		return 0
	end
	local data = DataService.get(player)
	if not data then
		return 0
	end
	local got = CosmeticTrack.newlyEarned(data.stats, data.discoveries)
	for _, r in got do
		data.discoveries[r.discovery] = true
		NotifyService.send(player, "New paint unlocked: " .. r.text)
	end
	if #got > 0 then
		DataService.markDirty(player)
	end
	-- Display only: the client shows this attribute.
	player:SetAttribute("CosmeticNext", CosmeticTrack.nextLine(data.stats, data.discoveries))
	return #got
end

return CosmeticTrackService
