--!strict
-- ShopService: validates and executes purchases from the shared shop catalog.
-- Purchase is a single synchronous server step (check, deduct, grant) so it cannot half-apply.

local Shops = require(game.ReplicatedStorage.Shared.Config.Shops)
local Pricing = require(game.ReplicatedStorage.Shared.Config.Pricing)
local Flags = require(script.Parent.Parent.Flags)
local DataService = require(script.Parent.DataService)
local Ledger = require(script.Parent.Ledger)

local ShopService = {}

export type Result = { ok: boolean, reason: string? }

function ShopService.purchase(player: Player, shopId: unknown, itemId: unknown): Result
	if typeof(shopId) ~= "string" or typeof(itemId) ~= "string" then
		return { ok = false, reason = "bad_args" }
	end
	local shop = Shops[shopId]
	if not shop then
		return { ok = false, reason = "unknown_shop" }
	end
	local item
	for _, candidate in shop.items do
		if candidate.itemId == itemId then
			item = candidate
			break
		end
	end
	local partsOn = Flags.enabled("partRarity") and Flags.enabled("physicalParts")
	if
		not item
		or (item.needsParts and not partsOn)
		or (item.needsRestore and not Flags.enabled("restore"))
		or (item.needsWinch and not Flags.enabled("winch"))
	then
		return { ok = false, reason = "not_sold_here" }
	end

	local data = DataService.get(player)
	if not data then
		return { ok = false, reason = "no_profile" }
	end
	if data.unlocks["owned_" .. itemId] and item.kind ~= "Machine" then
		return { ok = false, reason = "already_owned" }
	end
	local tier = require(game:GetService("ReplicatedStorage").Shared.Config.Tiers).of(data.unlocks)
	if item.stock == "Restricted" and tier < (item.unlockTier or 0) then
		return { ok = false, reason = "locked" }
	end
	local owned = 0
	if item.kind == "Machine" then
		owned = data.inventory["machine_" .. itemId] or 0
		for _, placed in data.plot.placed do
			if placed.machineId == itemId then
				owned += 1
			end
		end
	end
	local price = Pricing.price(item.kind, item.price, owned)
	if data.money < price then
		return { ok = false, reason = "insufficient_funds" }
	end

	Ledger.sink(player, "shop", price)
	Ledger.funnel(player, 4)
	if item.kind == "Machine" then
		data.inventory["machine_" .. itemId] = (data.inventory["machine_" .. itemId] or 0) + 1
	else
		data.unlocks["owned_" .. itemId] = true
	end
	DataService.markDirty(player)
	return { ok = true }
end

return ShopService
