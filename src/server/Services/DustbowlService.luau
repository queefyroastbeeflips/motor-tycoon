--!strict
-- DustbowlService (C101, flag dustbowl): publishes the dust storm as ReplicatedStorage attributes DustStorm (bool) and
-- DustStormEndsAt (os.time). The map, wreck spawn and loot owners read them; this never opens the area.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Flags = require(script.Parent.Parent.Flags)
local Dustbowl = require(ReplicatedStorage.Shared.Config.Dustbowl)

local DustbowlService = {}

function DustbowlService.refresh(now: number)
	if not Flags.enabled("dustbowl") then
		return
	end
	local on, ends = Dustbowl.storm(now)
	ReplicatedStorage:SetAttribute("DustStorm", on)
	ReplicatedStorage:SetAttribute("DustStormEndsAt", ends)
end

function DustbowlService.start()
	task.spawn(function()
		while true do
			pcall(DustbowlService.refresh, os.time())
			task.wait(10)
		end
	end)
end

return DustbowlService
