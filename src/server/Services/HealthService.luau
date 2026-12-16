--!strict
-- HealthService (C106, flag serverHealth): every 60 s checks each player's data with Config/ServerHealth, logs a line
-- per problem and repairs cash and inventory. It never adds value: repairs only clamp or remove. Busy flags in other
-- services are not touched (they own them); report() exposes counts for DevQA.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Flags = require(script.Parent.Parent.Flags)
local DataService = require(script.Parent.DataService)
local Ledger = require(script.Parent.Ledger)
local ServerHealth = require(ReplicatedStorage.Shared.Config.ServerHealth)

local HealthService = {}

HealthService.repairs = 0

-- Returns the number of problems found (and fixed) for one player.
function HealthService.sweep(player: Player): number
	local data: any = DataService.get(player)
	if not data then
		return 0
	end
	local found = 0
	local fixed = ServerHealth.fixMoney(data.money)
	if fixed ~= nil then
		warn("[Health] " .. player.Name .. " cash " .. tostring(data.money) .. " set to " .. fixed)
		Ledger.repairCash(player, fixed)
		found += 1
	end
	if type(data.inventory) == "table" then
		for _, id in ServerHealth.badInventory(data.inventory) do
			warn("[Health] " .. player.Name .. " bad inventory " .. id)
			data.inventory[id] = nil
			found += 1
		end
	end
	if type(data.unlocks) == "table" and ServerHealth.vehicleCountBad(data.unlocks, "vehicle_") then
		warn("[Health] " .. player.Name .. " has too many vehicle unlocks (reported only)")
		found += 1
	end
	if found > 0 then
		HealthService.repairs += found
		DataService.markDirty(player)
	end
	return found
end

function HealthService.start()
	task.spawn(function()
		while true do
			task.wait(60)
			if Flags.enabled("serverHealth") then
				for _, p in game:GetService("Players"):GetPlayers() do
					pcall(HealthService.sweep, p)
				end
			end
		end
	end)
end

return HealthService
