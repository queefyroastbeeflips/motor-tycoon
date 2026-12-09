--!strict
-- Pinned goal (docs/LAUNCH_SPECS.md L7): a player can pin any shop item as the thing they are saving for. Once the
-- starter goals are done the goal line and the Guide marker show the pinned item instead of the next ladder rung.
-- Buying it clears the pin. Pure: the server keeps the pin in data.pinnedGoal (schema v14).
local Machines = require(script.Parent.Machines)
local NextUpgrade = require(script.Parent.NextUpgrade)
local Shops = require(script.Parent.Shops)
local Tools = require(script.Parent.Tools)
local Vehicles = require(script.Parent.Vehicles)

local Pin = {}

function Pin.nameOf(itemId: string): string
	local machine = (Machines :: any)[itemId]
	if machine then
		return machine.displayName
	end
	local vehicle = (Vehicles :: any)[itemId]
	if vehicle then
		return vehicle.displayName
	end
	local tool = (Tools :: any)[itemId]
	if tool then
		return tool.name
	end
	return itemId
end

-- The shop item as a ladder rung (base price; a machine's next copy may cost more), or nil if no shop sells it.
function Pin.rungFor(itemId: string): NextUpgrade.Rung?
	for shopId, shop in Shops do
		for _, item in shop.items do
			if item.itemId == itemId then
				return {
					item = itemId,
					name = Pin.nameOf(itemId),
					shopName = shop.displayName,
					shop = shopId,
					price = item.price,
					tier = if item.stock == "Restricted" then (item.unlockTier or 0) else 0,
				}
			end
		end
	end
	return nil
end

-- Can this item be pinned? Sold somewhere, and not a one-off the player already owns.
function Pin.canPin(itemId: string, unlocks: { [string]: boolean }): boolean
	local rung = Pin.rungFor(itemId)
	if not rung then
		return false
	end
	local isMachine = (Machines :: any)[itemId] ~= nil
	return isMachine or unlocks["owned_" .. itemId] ~= true
end

-- What the goal line points at after the starter goals: a valid pin, else the next ladder rung.
function Pin.current(pinned: string?, unlocks: { [string]: boolean }): (NextUpgrade.Rung?, boolean)
	if pinned and Pin.canPin(pinned, unlocks) then
		return Pin.rungFor(pinned), true
	end
	return NextUpgrade.pick(unlocks), false
end

return Pin
