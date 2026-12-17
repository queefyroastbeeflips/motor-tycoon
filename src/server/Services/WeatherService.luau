--!strict
-- WeatherService: Clear (70%), Rain (25%), Storm (5%), changing every 6-10 minutes. Publishes the
-- Workspace attributes Weather (state id) and MudScale. Spec: docs/PLANNER.md item 9.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Weather = require(ReplicatedStorage.Shared.Config.Weather)
local NotifyService = require(script.Parent.NotifyService)
local Players = game:GetService("Players")

local WeatherService = {}

local deadline = 0 -- os.clock() when the current state ends
local forcedNext: string? = nil -- when set, the next state after the deadline (dev tests)

local function roll(): string
	local total = 0
	for _, id in Weather.ORDER do
		total += Weather.STATES[id].chance
	end
	local pick = math.random() * total
	for _, id in Weather.ORDER do
		pick -= Weather.STATES[id].chance
		if pick <= 0 then
			return id
		end
	end
	return "Clear"
end

-- Switches state now and schedules the next change. Announces changes to everyone.
function WeatherService.set(stateId: string, seconds: number?, thenState: string?)
	local state = Weather.STATES[stateId]
	if not state then
		return
	end
	local previous = Workspace:GetAttribute("Weather")
	Workspace:SetAttribute("Weather", stateId)
	Workspace:SetAttribute("MudScale", state.mudScale)
	Workspace:SetAttribute(
		"WeatherChip",
		if require(script.Parent.Parent.Flags).enabled("weatherMud")
			then Weather.chipText(stateId)
			else nil
	) -- C184, display only
	deadline = os.clock() + (seconds or math.random(Weather.MIN_SECONDS, Weather.MAX_SECONDS))
	forcedNext = thenState
	if previous ~= stateId and previous ~= nil then
		for _, player in Players:GetPlayers() do
			NotifyService.send(player, "Weather: " .. state.label)
		end
	end
end

function WeatherService.get(): string
	local w = Workspace:GetAttribute("Weather")
	return if typeof(w) == "string" then w else "Clear"
end

function WeatherService.start()
	WeatherService.set("Clear")
	task.spawn(function()
		while true do
			task.wait(1)
			if os.clock() >= deadline then
				local nextState = forcedNext or roll()
				WeatherService.set(nextState)
			end
		end
	end)
end

return WeatherService
