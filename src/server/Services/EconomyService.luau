--!strict
-- EconomyService: all money/inventory mutations go through here. Server-authoritative; clients never send amounts.

local Materials = require(game.ReplicatedStorage.Shared.Config.Materials)
local DataService = require(script.Parent.DataService)
local Ledger = require(script.Parent.Ledger)
local JobService = require(script.Parent.JobService)
local ObjectiveService = require(script.Parent.ObjectiveService)
local ProgressionService = require(script.Parent.ProgressionService)
local FriendsService = require(script.Parent.FriendsService)
local TruckStock = require(script.Parent.TruckStock)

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

-- Sells one material from hands and the parked truck. Returns coins earned and the base value sold from the truck.
-- keep: units to hold back (the dealer keeps the scrap a new player's first machine run needs).
function EconomyService.sellAll(player: Player, materialId: string, keep: number?): (number, number)
	local data = DataService.get(player)
	local def = Materials[materialId]
	if not data or not def or def.rawValue <= 0 then -- the dealer does not take (or destroy) worthless trophies
		return 0, 0
	end
	local qty = TruckStock.count(player, data, materialId) - (keep or 0)
	local fromHands = data.inventory[materialId] or 0
	if qty <= 0 or not TruckStock.take(player, data, materialId, qty) then
		return 0, 0
	end
	local truckValue = math.max(0, qty - fromHands) * def.rawValue
	local earned = math.floor(qty * def.rawValue * FriendsService.multiplier(player) + 1e-6)
	Ledger.source(player, "sell", earned)
	Ledger.funnel(player, 3)
	data.stats.totalEarned += earned
	DataService.markDirty(player)
	ObjectiveService.report(player, "sell", truckValue > 0)
	JobService.note(player, "sell_kg", nil, qty)
	ProgressionService.check(player)
	return earned, truckValue
end

-- A sale bonus paid by the game (FULL LOAD): counts as sale income and toward tiers, like the sale it rides on.
function EconomyService.payBonus(player: Player, amount: number): boolean
	local data = DataService.get(player)
	if not data or amount <= 0 or amount ~= math.floor(amount) then
		return false
	end
	Ledger.source(player, "sell", amount)
	data.stats.totalEarned += amount
	DataService.markDirty(player)
	ProgressionService.check(player)
	return true
end

return EconomyService
