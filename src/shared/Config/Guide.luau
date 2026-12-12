--!strict
-- Where the goal marker should point (flag guide). Pure choice of a place for the current objective; GuideService
-- finds it in the world and the client only draws it.

local Shops = require(game.ReplicatedStorage.Shared.Config.Shops)
local Machines = require(game.ReplicatedStorage.Shared.Config.Machines)

local Guide = {}

local torchPrice = math.huge
for _, item in Shops.MillersHardware.items do
	if item.itemId == "CuttingTorch" then
		torchPrice = item.price
		break
	end
end

-- Carrying at least this share of the limit while saving up: go and sell before gathering more.
Guide.FULL_SHARE = 0.5

local FIXED: { [string]: string } = {
	sell = "LocalScrapDealer",
	sell_load = "LocalScrapDealer",
	place_machine = "Yard",
	get_pickup = "StarterGarage",
	haul = "Wreck",
	buy_trailer = "CountyTrailerSales",
	buy_press = "IronworksEquipment",
	buy_big_truck = "WestfieldMotors",
	first_contract = "ContractBoard",
}

Guide.NAMES = {
	Crate = "Crate",
	MetalCrate = "Mixed Scrap source",
	Appliance = "Old appliance",
	Wreck = "Car wreck",
	Yard = "Your yard",
	Machine = "Your machine",
	Truck = "Your truck has Mixed Scrap",
	LocalScrapDealer = "Scrap dealer",
	StarterGarage = "Starter Garage",
	IronworksEquipment = "Ironworks",
	CountyTrailerSales = "Trailer sales",
	WestfieldMotors = "Westfield Motors",
	MillersHardware = "Miller's Hardware",
	ContractBoard = "Contract Board",
} :: { [string]: string }

-- Scrap needed before the "process" goal can be done at the yard.
Guide.SCRAP_NEEDED = Machines.SortingConveyor.recipes[1].inputQty

-- nil means no marker: the goal has no single place.
-- machinePrice is the price of the first machine; carry and limit are the carried weight and its cap.
function Guide.pick(
	goal: string?,
	money: number,
	machinePrice: number,
	carry: number,
	limit: number,
	scrap: number,
	upgradeShop: string?, -- goal "upgrade": the shop selling the next rung
	upgradePrice: number?,
	upgradeLocked: boolean?, -- the tier is not reached yet
	processTruck: { scrap: number, readyForMachine: boolean }?
): string?
	if goal == nil then
		return nil
	end
	if goal == "salvage" or goal == "strip_more" then
		return "Crate"
	end
	if goal == "use_torch" then
		return "Appliance"
	end
	if goal == "buy_tool" then
		if money >= torchPrice then
			return "MillersHardware"
		end
		return if limit > 0 and carry >= limit * Guide.FULL_SHARE
			then "LocalScrapDealer"
			else "Crate"
	end
	if goal == "buy_machine" then
		if money >= machinePrice then
			return "IronworksEquipment"
		end
		return if limit > 0 and carry >= limit * Guide.FULL_SHARE
			then "LocalScrapDealer"
			else "Crate"
	end
	-- Tier 1 is reached by selling: gather until there is a load worth taking to the dealer.
	if goal == "reach_tier1" then
		return if limit > 0 and carry >= limit * Guide.FULL_SHARE
			then "LocalScrapDealer"
			else "Crate"
	end
	-- The upgrade ladder: go and shop when ready, otherwise earn the money the same way as for the tier goal.
	if goal == "upgrade" then
		if upgradeShop and not upgradeLocked and money >= (upgradePrice or math.huge) then
			return upgradeShop
		end
		return if limit > 0 and carry >= limit * Guide.FULL_SHARE
			then "LocalScrapDealer"
			else "Crate"
	end
	if goal == "process" then
		if scrap >= Guide.SCRAP_NEEDED then
			return "Machine"
		end
		if processTruck and scrap + processTruck.scrap >= Guide.SCRAP_NEEDED then
			return if processTruck.readyForMachine then "Machine" else "Truck"
		end
		return "MetalCrate"
	end
	return FIXED[goal]
end

return Guide
