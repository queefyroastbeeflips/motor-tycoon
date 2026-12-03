--!strict
-- EconomyService: all money/inventory mutations go through here. Server-authoritative; clients never send amounts.

local Materials = require(game.ReplicatedStorage.Shared.Config.Materials)
local DataService = require(script.Parent.DataService)
local MasteryService = require(script.Parent.MasteryService)
local Ledger = require(script.Parent.Ledger)
local ObjectiveService = require(script.Parent.ObjectiveService)
local ProgressionService = require(script.Parent.ProgressionService)

local EconomyService = {}

function EconomyService.addMaterial(player: Player, materialId: string, amount: number): boolean
	local data = DataService.get(player)
	if not data or Materials[materialId] == nil or amount <= 0 or amount ~= math.floor(amount) then
		return false
	end
	data.inventory[materialId] = (data.inventory[materialId] or 0) + amount
	DataService.markDirty(player)
	return true
end

-- Sells everything of one material at its raw value. Returns coins earned.
function EconomyService.sellAll(player: Player, materialId: string): number
	local data = DataService.get(player)
	local def = Materials[materialId]
	if not data or not def then
		return 0
	end
	local qty = data.inventory[materialId] or 0
	if qty <= 0 then
		return 0
	end
	local earned = qty * def.rawValue
	data.inventory[materialId] = nil
	Ledger.source(player, "sell", earned)
	Ledger.funnel(player, 3)
	data.stats.totalEarned += earned
	MasteryService.add(player, "kgHauled", qty * def.weight)
	DataService.markDirty(player)
	ObjectiveService.report(player, "sell")
	ProgressionService.check(player)
	return earned
end

return EconomyService
