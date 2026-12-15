--!strict
-- HappeningsService (C95, flag happenings): publishes this week's theme as ReplicatedStorage attributes
-- "HappeningName", "HappeningLine", "HappeningEndsAt" (unix seconds). Display only; no coins, no price changes.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Flags = require(script.Parent.Parent.Flags)
local Happenings = require(ReplicatedStorage.Shared.Config.Happenings)

local HappeningsService = {}

function HappeningsService.publish(now: number?)
	local t = now or os.time()
	if not Flags.enabled("happenings") then
		ReplicatedStorage:SetAttribute("HappeningName", nil)
		return
	end
	local theme = Happenings.current(t)
	ReplicatedStorage:SetAttribute("HappeningName", theme.name)
	ReplicatedStorage:SetAttribute("HappeningLine", theme.line)
	ReplicatedStorage:SetAttribute("HappeningEndsAt", t + Happenings.secondsLeft(t))
end

function HappeningsService.start()
	HappeningsService.publish()
	task.spawn(function()
		while true do
			task.wait(600)
			pcall(HappeningsService.publish)
		end
	end)
end

return HappeningsService
