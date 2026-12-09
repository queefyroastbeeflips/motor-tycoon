--!strict
-- LightsService (docs/LAUNCH_SPECS.md L3): truck headlights. Remote Lights (on: boolean) from the driver sets the
-- attribute `Lights` on their own vehicle and `LightsAuto` = false (manual until the next dusk). Every 2 s the
-- server applies auto mode (Config/Headlights.autoState) to every player vehicle; at dusk manual trucks go back to
-- auto. The clients draw the beams from the attribute (Headlights.client). Flag headlights.
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Flags = require(script.Parent.Parent.Flags)
local Headlights = require(ReplicatedStorage.Shared.Config.Headlights)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local Settings = require(ReplicatedStorage.Shared.Config.Settings)
local RateLimit = require(script.Parent.Parent.Util.RateLimit)
local VehicleService = require(script.Parent.VehicleService)

local LightsService = {}

local function playerVehicles(): { Model }
	local out = {}
	for _, child in Workspace:GetChildren() do
		if
			child:IsA("Model")
			and typeof(child:GetAttribute("OwnerUserId")) == "number"
			and child:GetAttribute("VehicleType") ~= nil
			and child:GetAttribute("VehicleType") ~= "UtilityTrailer"
		then
			table.insert(out, child)
		end
	end
	return out
end

function LightsService.start()
	if not Flags.enabled("headlights") then
		return
	end
	ReplicatedStorage:SetAttribute("HeadlightsActive", true)
	Remotes.get("Lights").OnServerEvent:Connect(function(player: Player, on: unknown)
		if typeof(on) ~= "boolean" or not RateLimit.allow(player, "Lights") then
			return
		end
		local vehicle = VehicleService.get(player)
		if not vehicle then
			return
		end
		vehicle.model:SetAttribute("Lights", on)
		vehicle.model:SetAttribute("LightsAuto", false)
	end)
	task.spawn(function()
		local wasNight = Headlights.isNight(Lighting.ClockTime)
		while true do
			local clock = Lighting.ClockTime
			local night = Headlights.isNight(clock)
			local dusk = night and not wasNight
			wasNight = night
			for _, model in playerVehicles() do
				if dusk then
					model:SetAttribute("LightsAuto", nil) -- a manual choice lasts until the next dusk
				end
				local owner = Players:GetPlayerByUserId(model:GetAttribute("OwnerUserId") :: number)
				local ownerAuto = owner == nil or Settings.get(owner, "autoLights") == true
				local want =
					Headlights.autoState(clock, model:GetAttribute("LightsAuto"), ownerAuto)
				if want ~= nil and model:GetAttribute("Lights") ~= want then
					model:SetAttribute("Lights", want)
				end
			end
			task.wait(2)
		end
	end)
end

return LightsService
