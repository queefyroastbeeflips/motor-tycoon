--!strict
-- Whether a truck can be handed out with the cargo already saved in the profile (QUESTIONS Q46). Cargo belongs to the
-- profile, not to one truck, so a smaller truck must not take over a bigger truck's load.

local Materials = require(script.Parent.Materials)
local Recipes = require(script.Parent.Recipes)
local Vehicles = require(script.Parent.Vehicles)

local TruckFit = {}

local FREE = "StarterPickup"

function TruckFit.weight(cargo: { [string]: number }): number
	local total = 0
	for materialId, quantity in cargo do
		local def = Materials[materialId]
		if def then
			total += def.weight * quantity
		end
	end
	return total
end

function TruckFit.capacity(
	unlocks: { [string]: boolean },
	vehicleId: string,
	bedBonus: boolean
): number
	local def = Vehicles[vehicleId]
	local cap = def.maxCargoWeight
	if bedBonus then
		cap += Recipes.bedBonus(unlocks, vehicleId, def.maxCargoWeight)
	end
	if unlocks["owned_UtilityTrailer"] then
		cap += Vehicles.UtilityTrailer.maxCargoWeight
	end
	return cap
end

-- The message to show instead of handing out this truck, or nil when it may go. A load no owned truck can hold
-- still goes onto the biggest one, so nobody is ever left without a way to unload.
function TruckFit.refusal(
	unlocks: { [string]: boolean },
	cargo: { [string]: number },
	vehicleId: string,
	bedBonus: boolean
): string?
	local weight = TruckFit.weight(cargo)
	local cap = TruckFit.capacity(unlocks, vehicleId, bedBonus)
	if weight <= cap then
		return nil
	end
	local best, bestCap = vehicleId, cap
	for id, def in Vehicles do
		if def.driveable and (id == FREE or unlocks["owned_" .. id]) then
			local other = TruckFit.capacity(unlocks, id, bedBonus)
			if other > bestCap then
				best, bestCap = id, other
			end
		end
	end
	if best == vehicleId then
		return nil
	end
	return string.format(
		"Your cargo (%d) won't fit the %s (%d). Swap to the %s and unload some first.",
		weight,
		Vehicles[vehicleId].displayName,
		cap,
		Vehicles[best].displayName
	)
end

return TruckFit
