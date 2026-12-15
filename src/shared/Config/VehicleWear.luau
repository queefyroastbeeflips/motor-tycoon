--!strict
-- Vehicle wear rules (C65, part 1: pure rules, nothing wired). Wear is 0..1 per vehicle; the repair bill is a cash sink at the garage.
-- Persisting wear needs a schema bump (SCHEMA_VERSION 16 -> 17): owner call, see HANDOFF. Flag vehicleWear would gate the wiring.
local VehicleWear = {}

VehicleWear.MAX = 1
VehicleWear.WEAR_PER_HAUL_KG = 0.00002 -- 50,000 kg hauled = 1.0 before multipliers
VehicleWear.MUD_MULT = 1.5
VehicleWear.STORM_MULT = 1.25
VehicleWear.TOW_MULT = 1.2 -- pulling another vehicle
VehicleWear.WORN_AT = 0.6 -- from here the truck loses speed
VehicleWear.MAX_SPEED_LOSS = 0.15 -- at wear 1.0 the top speed is 15% lower, never undriveable
VehicleWear.REPAIR_PER_WEAR_PRICE = 0.02 -- bill = vehicle price x wear x this x tier-neutral factor
VehicleWear.MIN_BILL = 25
VehicleWear.MAX_BILL_SHARE = 0.03 -- one repair never costs more than 3% of the vehicle price

function VehicleWear.addWear(
	current: number,
	kg: number,
	mud: boolean,
	storm: boolean,
	towing: boolean
): number
	if kg ~= kg or kg <= 0 then
		return current
	end
	local mult = 1
	if mud then
		mult *= VehicleWear.MUD_MULT
	end
	if storm then
		mult *= VehicleWear.STORM_MULT
	end
	if towing then
		mult *= VehicleWear.TOW_MULT
	end
	return math.min(
		VehicleWear.MAX,
		math.max(0, current) + kg * VehicleWear.WEAR_PER_HAUL_KG * mult
	)
end

function VehicleWear.speedFactor(wear: number): number
	if wear <= VehicleWear.WORN_AT then
		return 1
	end
	local t = (math.min(wear, 1) - VehicleWear.WORN_AT) / (1 - VehicleWear.WORN_AT)
	return 1 - VehicleWear.MAX_SPEED_LOSS * t
end

-- Whole-cash repair bill, capped so it stays a sink and never a wall.
function VehicleWear.repairBill(vehiclePrice: number, wear: number): number
	if wear <= 0 or vehiclePrice <= 0 then
		return 0
	end
	local raw = vehiclePrice * VehicleWear.MAX_BILL_SHARE * math.min(wear, 1)
	return math.max(VehicleWear.MIN_BILL, math.floor(raw))
end

return VehicleWear
