--!strict
-- Pricing: shared by the server (charges) and the client (displays) so they cannot disagree.
-- Machines get 25% of their base price more expensive for every one you already own (inventory
-- plus placed). One-off items (vehicles, tools) are always base price.

local Pricing = {}

Pricing.MACHINE_STEP = 0.25

function Pricing.price(kind: string, basePrice: number, ownedCount: number): number
	if kind ~= "Machine" then
		return basePrice
	end
	local n = math.max(0, math.floor(ownedCount))
	return math.floor(basePrice * (1 + Pricing.MACHINE_STEP * n) + 0.5)
end

-- FULL LOAD (docs/LAUNCH_SPECS.md L2): selling from a truck that is at least 90% full pays 5% more on what came off
-- the truck. The haul is the hero, so a full bed is worth driving home.
Pricing.FULL_LOAD_THRESHOLD = 0.9
Pricing.FULL_LOAD_BONUS = 0.05

-- The bonus for selling `truckValue` worth of the truck's load, given its weight and capacity at the moment of sale.
function Pricing.fullLoadBonus(weight: number, capacity: number, truckValue: number): number
	if capacity <= 0 or truckValue <= 0 or weight < capacity * Pricing.FULL_LOAD_THRESHOLD then
		return 0
	end
	return math.floor(truckValue * Pricing.FULL_LOAD_BONUS + 1e-6)
end

return Pricing
