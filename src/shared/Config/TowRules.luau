--!strict
-- Tow ratings (CARS_AND_GARAGE section 3, C-1). A load has a tow class 1..5, a vehicle has a towRating 0..5.
-- Above the rating the hook is refused; exactly at the rating the vehicle is slow (speed x0.65). Test values.
local TowRules = {}

TowRules.CLASS_OF_LOAD = {
	Compact = 1,
	Sedan = 2,
	Classic = 2,
	SUV = 3,
	Van = 3,
	Pickup = 3,
	Industrial = 4,
	Bus = 5,
} :: { [string]: number }

TowRules.DEFAULT_CLASS = 2 -- a plain road wreck with no class counts as a Sedan

TowRules.RATING = {
	StarterPickup = 2,
	HeavyPickup = 3,
	Offroad = 3,
	TowTruck = 5,
	Flatbed = 2,
	MudCrawler = 4,
	UtilityTrailer = 0,
} :: { [string]: number }

TowRules.AT_RATING_SPEED = 0.65

function TowRules.loadClass(wreckClass: string?): number
	return if wreckClass
		then TowRules.CLASS_OF_LOAD[wreckClass] or TowRules.DEFAULT_CLASS
		else TowRules.DEFAULT_CLASS
end

function TowRules.rating(vehicleId: string): number
	return TowRules.RATING[vehicleId] or 0
end

-- true when the vehicle may pull the load; second value is the speed factor (1 below the rating).
function TowRules.check(vehicleId: string, wreckClass: string?): (boolean, number)
	local need, have = TowRules.loadClass(wreckClass), TowRules.rating(vehicleId)
	if need > have then
		return false, 0
	end
	return true, if need == have then TowRules.AT_RATING_SPEED else 1
end

return TowRules
