-- TrophyBolt: the rare currency (docs/DESIGN/ROLLS_AUCTION_PREMIUM.md)
-- Nothing here changes Bolts into coins or vice versa - this is distinct from Bolts.luau

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Flags = require(script.Parent.Parent.Flags)
local DataService = require(script.Parent.DataService)
local Remotes = require(script.Parent.Parent.Remotes)

local TrophyBolt = {}

TrophyBolt.MAX = 1000

function TrophyBolt.award(player: Player, amount: number): boolean
	local data = DataService.get(player)
	if not data or not Flags.enabled("trophyBolt") or not (amount > 0) or amount % 1 ~= 0 then
		return false
	end
	
	data.trophyBolts = math.min((data.trophyBolts or 0) + amount, TrophyBolt.MAX)
	DataService.markDirty(player)
	player:SetAttribute("TrophyBolts", data.trophyBolts)
	Remotes.get("TrophyBolt"):FireClient(player, { amount = amount, total = data.trophyBolts })
	return true
end

function TrophyBolt.spend(player: Player, amount: number): boolean
	local data = DataService.get(player)
	if not data or not (amount > 0) or amount % 1 ~= 0 or (data.trophyBolts or 0) < amount then
		return false
	end
	
	data.trophyBolts = math.max(0, (data.trophyBolts or 0) - amount)
	DataService.markDirty(player)
	player:SetAttribute("TrophyBolts", data.trophyBolts)
	Remotes.get("TrophyBolt"):FireClient(player, { amount = amount, total = data.trophyBolts })
	return true
end

function TrophyBolt.get(player: Player): number
	local data = DataService.get(player)
	if not data then return 0 end
	return (data.trophyBolts or 0)
end

return TrophyBolt
