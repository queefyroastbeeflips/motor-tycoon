--!strict
-- Items: the cosmetics a player owns, each with its own id (docs/DESIGN/ROLLS_AUCTION_PREMIUM.md). Plain functions
-- on PlayerData, no yields. Car parts are not here: they are PartEntry tables and keep their own id in `i`.

local Types = require(game.ReplicatedStorage.Shared.Types)

local Items = {}

Items.CAP = 200

-- The caller makes the id on the server and checks the cap before charging for it.
function Items.add(
	data: Types.PlayerData,
	id: string,
	defId: string,
	from: string,
	now: number
): Types.Item
	local item = { i = id, d = defId, at = now, from = from }
	table.insert(data.items, item)
	return item
end

function Items.has(data: Types.PlayerData, defId: string): boolean
	for _, item in data.items do
		if item.d == defId then
			return true
		end
	end
	return false
end

return Items
