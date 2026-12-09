--!strict
-- SettingsService (docs/LAUNCH_SPECS.md L4): saves the settings panel. Remote Settings (key, value) is checked with
-- Config/Settings.clean and stored in data.settings (schema v14), so settings follow the player to every device.
-- "reset" as the key clears them all. Saved values are mirrored to player attributes "Setting_<key>" on join and
-- after each change; the client reads those. Nothing here touches money or gameplay rules.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Settings = require(ReplicatedStorage.Shared.Config.Settings)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local DataService = require(script.Parent.DataService)
local RateLimit = require(script.Parent.Parent.Util.RateLimit)

local SettingsService = {}

local function mirror(player: Player, saved: { [string]: any })
	for _, def in Settings.DEFS do
		local _, value = Settings.clean(def.key, saved[def.key])
		player:SetAttribute(Settings.ATTR .. def.key, value)
	end
end

function SettingsService.set(player: Player, key: unknown, value: unknown): boolean
	local data = DataService.get(player)
	if not data then
		return false
	end
	if key == "reset" then
		data.settings = {}
		mirror(player, data.settings)
		DataService.markDirty(player)
		return true
	end
	local cleanKey, cleanValue = Settings.clean(key, value)
	if not cleanKey or cleanValue == nil then
		return false
	end
	data.settings[cleanKey] = cleanValue
	player:SetAttribute(Settings.ATTR .. cleanKey, cleanValue)
	DataService.markDirty(player)
	return true
end

function SettingsService.start()
	Remotes.get("Settings").OnServerEvent
		:Connect(function(player: Player, key: unknown, value: unknown)
			if not RateLimit.allow(player, "Settings") then
				return
			end
			SettingsService.set(player, key, value)
		end)
	local function onAdded(player: Player)
		task.spawn(function()
			while player.Parent and not DataService.get(player) do
				task.wait(0.25)
			end
			local data = DataService.get(player)
			if player.Parent and data then
				mirror(player, data.settings or {})
			end
		end)
	end
	Players.PlayerAdded:Connect(onAdded)
	for _, player in Players:GetPlayers() do
		onAdded(player)
	end
end

return SettingsService
