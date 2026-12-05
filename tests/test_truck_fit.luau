-- Q46: a smaller truck is not handed a bigger truck's load, and nobody ends up with no truck at all.
local load = newServer({}, nil)
local Fit, Vehicles, Materials = load("TruckFit"), load("Vehicles"), load("Materials")

local function steel(weight)
	return { SteelSheet = math.ceil(weight / Materials.SteelSheet.weight) }
end
local owned = { owned_TowTruck = true, owned_Flatbed = true }
local tow, flat = Vehicles.TowTruck.maxCargoWeight, Vehicles.Flatbed.maxCargoWeight

check(Fit.refusal(owned, {}, "TowTruck", false) == nil, "empty goes anywhere")
check(Fit.refusal(owned, steel(tow - 10), "TowTruck", false) == nil, "a load that fits goes")
local why = Fit.refusal(owned, steel(tow + 200), "TowTruck", false)
check(
	why and string.find(why, Vehicles.Flatbed.displayName, 1, true),
	"names the truck that holds it"
)
check(Fit.refusal(owned, steel(tow + 200), "Flatbed", false) == nil, "the big truck takes it")
check(
	Fit.refusal(owned, steel(flat * 3), "Flatbed", false) == nil,
	"too much for all: biggest still goes"
)
check(Fit.refusal(owned, steel(flat * 3), "TowTruck", false) ~= nil, "but not a smaller one")
check(Fit.refusal({}, steel(5000), "StarterPickup", false) == nil, "only one truck: it goes")
local trailer = { owned_TowTruck = true, owned_UtilityTrailer = true }
check(
	Fit.capacity(trailer, "TowTruck", false) == tow + Vehicles.UtilityTrailer.maxCargoWeight,
	"trailer counts"
)
