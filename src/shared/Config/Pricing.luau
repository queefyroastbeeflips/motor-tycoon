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

return Pricing
