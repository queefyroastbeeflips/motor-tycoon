--!strict
-- LightingService: simple day/night cycle (a full day takes DAY_MINUTES real minutes).
-- Server-driven so everyone sees the same time. Purely cosmetic for now.

local Lighting = game:GetService("Lighting")

local LightingService = {}

local DAY_MINUTES = 24
local START_HOUR = 14

function LightingService.start()
	Lighting.ClockTime = START_HOUR
	task.spawn(function()
		local hoursPerSecond = 24 / (DAY_MINUTES * 60)
		while true do
			task.wait(0.5)
			Lighting.ClockTime = (Lighting.ClockTime + hoursPerSecond * 0.5) % 24
		end
	end)
end

return LightingService
