--!strict
-- What to tell a player whose salvage haul fits neither their hands nor their truck (CargoService.placeRewards).
-- Each cause gets its own line: a truck that is too full must not be reported as being too far away.

local HaulRefusal = {}

export type Truck = {
	near: boolean, -- the player is close enough to load it
	free: number, -- weight room left in it
	capacity: number, -- weight it holds when empty
}

function HaulRefusal.message(incoming: number, carryLimit: number, truck: Truck?): string
	-- A haul heavier than empty hands can ever hold: "sell first" would not help (Q53).
	local tooBigForHands = incoming > carryLimit
	if not truck then
		return if tooBigForHands
			then "This haul is too heavy for your hands. Get a free pickup at the Starter Garage."
			else "Too heavy to carry. Sell first, or get a free pickup at the Starter Garage."
	end
	if incoming > truck.capacity then
		return string.format(
			"This haul weighs %d. Your truck only holds %d, so you need a bigger one.",
			incoming,
			truck.capacity
		)
	end
	if incoming > truck.free then
		return string.format(
			"This haul weighs %d and your truck has room for %d. Sell or unload first.",
			incoming,
			math.max(0, truck.free)
		)
	end
	return if tooBigForHands
		then "This haul is too heavy for your hands. Bring your truck within range."
		else "Too heavy to carry. Bring your truck closer, or sell first."
end

return HaulRefusal
