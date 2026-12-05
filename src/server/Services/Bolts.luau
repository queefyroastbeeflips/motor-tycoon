--!strict
-- Gold Bolts, the rare currency (docs/DESIGN/ROLLS_AUCTION_PREMIUM.md). The only place that changes data.bolts.
-- Nothing here turns Bolts into coins or moves them between players.

local Flags = require(script.Parent.Parent.Flags)
local DataService = require(script.Parent.DataService)

local Bolts = {}

Bolts.DAILY_SEVEN = 10 -- day 7 of the daily streak (test value)
Bolts.MAX = 100000

function Bolts.add(player: Player, amount: number): boolean
	local data = DataService.get(player)
	if not data or not Flags.enabled("rolls") or not (amount > 0) or amount % 1 ~= 0 then
		return false
	end
	data.bolts = math.min(data.bolts + amount, Bolts.MAX)
	DataService.markDirty(player)
	player:SetAttribute("GoldBolts", data.bolts)
	return true
end

function Bolts.spend(player: Player, amount: number): boolean
	local data = DataService.get(player)
	if not data or not (amount > 0) or amount % 1 ~= 0 or data.bolts < amount then
		return false
	end
	data.bolts -= amount
	DataService.markDirty(player)
	player:SetAttribute("GoldBolts", data.bolts)
	return true
end

return Bolts
