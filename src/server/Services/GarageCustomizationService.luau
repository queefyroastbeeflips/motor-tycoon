--!strict
-- Optional contract reward hook. Truck paint uses the existing SetPaint path.
local NotifyService = require(script.Parent.NotifyService)
local TrophyBolt = require(script.Parent.TrophyBolt)

local CustomizeService = {}

function CustomizeService.onContractComplete(player: Player, reward: number)
	local amount = math.floor(reward / 1000 * 5)
	if amount > 0 and TrophyBolt.award(player, amount) then
		NotifyService.send(player, "Trophy Bolt: +" .. amount)
	end
end

return CustomizeService
