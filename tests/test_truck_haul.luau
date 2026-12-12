-- The carry limit must hold, a parked truck must count at the dealer and machines, and nothing may be lost or copied.
local data = { inventory = {}, unlocks = {}, stats = { totalEarned = 0 }, money = 0 }
local money = 0
local truck
local load = newServer({
	DataService = {
		get = function()
			return data
		end,
		markDirty = function() end,
		onSnapshot = function() end,
	},
	Ledger = {
		source = function(_, _, n)
			money += n
			return true
		end,
		funnel = function() end,
	},
	ObjectiveService = { report = function() end },
	ProgressionService = { check = function() end },
	NotifyService = { send = function() end },
	FriendsService = {
		multiplier = function()
			return 1
		end,
	},
	VehicleService = {
		get = function()
			return truck
		end,
	},
	RateLimit = {},
}, nil)

local function at(x)
	return setmetatable({ x = x }, {
		__sub = function(a, b)
			return { Magnitude = math.abs(a.x - b.x) }
		end,
	})
end
local rootPart = { Position = at(0) }
local player = { Character = {
	FindFirstChild = function()
		return rootPart
	end,
} }
rootPart.IsA = function()
	return true
end

local Stock, Materials = load("TruckStock"), load("Materials")
truck = {
	vehicleId = "StarterPickup",
	cargo = {},
	model = {
		PrimaryPart = { Position = at(5) },
		GetAttribute = function()
			return nil
		end,
		SetAttribute = function() end,
	},
}
Stock.vehicleOf = function()
	return truck
end
local refreshed = 0
Stock.onChanged = function()
	refreshed += 1
end

data.inventory.SteelSheet, truck.cargo.SteelSheet = 3, 10
check(Stock.count(player, data, "SteelSheet") == 13, "near truck counts")
check(not Stock.take(player, data, "SteelSheet", 14), "cannot take more than there is")
check(
	data.inventory.SteelSheet == 3 and truck.cargo.SteelSheet == 10,
	"a refused take changes nothing"
)
check(
	not Stock.take(player, data, "SteelSheet", -1)
		and not Stock.take(player, data, "SteelSheet", 1.5),
	"bad amounts"
)
check(Stock.take(player, data, "SteelSheet", 5), "take 5")
check(
	data.inventory.SteelSheet == nil and truck.cargo.SteelSheet == 8 and refreshed == 1,
	"hands first, then truck"
)

truck.model.PrimaryPart.Position = at(200)
check(
	Stock.count(player, data, "SteelSheet") == 0 and not Stock.take(player, data, "SteelSheet", 1),
	"far truck does not count"
)
local Economy = load("EconomyService")
check(Economy.sellAll(player, "SteelSheet") == 0 and money == 0, "cannot sell a truck that is away")
truck.model.PrimaryPart.Position = at(10)
check(
	Economy.sellAll(player, "SteelSheet") == 8 * Materials.SteelSheet.rawValue,
	"dealer buys from the parked truck"
)
check(truck.cargo.SteelSheet == nil and money == 8 * Materials.SteelSheet.rawValue, "sold once")
check(Economy.sellAll(player, "SteelSheet") == 0, "and not twice")
truck.cargo.SpectralChrome = 1
check(
	Economy.sellAll(player, "SpectralChrome") == 0 and truck.cargo.SpectralChrome == 1,
	"worthless trophy is kept"
)
truck.cargo.SpectralChrome = nil

data.inventory.MixedScrap, truck.cargo.MixedScrap = 4, 8
local sold, truckValue = Economy.sellAll(player, "MixedScrap", 10)
check(
	sold == 2 * Materials.MixedScrap.rawValue and truckValue == 0,
	"reserved truck scrap earns no truck bonus"
)
check(truck.cargo.MixedScrap == 8, "the reserved scrap stays in the truck")
sold, truckValue = Economy.sellAll(player, "MixedScrap")
check(
	sold == 10 * Materials.MixedScrap.rawValue and truckValue == 8 * Materials.MixedScrap.rawValue,
	"only material actually sold from the truck counts toward its bonus"
)

-- Unload fills the hands to the limit and no further.
local Cargo = load("CargoService")
truck.model.PrimaryPart.Position = at(5)
local placed, toTruck = Cargo.placeRewards(player, { MixedScrap = 2 }, true)
check(
	placed and toTruck and truck.cargo.MixedScrap == 2,
	"the first haul can load small wreck loot"
)
placed, toTruck = Cargo.placeRewards(player, { MixedScrap = 2 })
check(
	placed and not toTruck and data.inventory.MixedScrap == 2,
	"normal light loot still goes to hands"
)
truck.model.PrimaryPart.Position = at(200)
placed, toTruck = Cargo.placeRewards(player, { MixedScrap = 2 }, true)
check(
	placed and not toTruck and data.inventory.MixedScrap == 4,
	"a distant truck falls back to hands"
)
data.inventory.MixedScrap, truck.cargo.MixedScrap = nil, nil
truck.model.PrimaryPart.Position = at(5)
truck.cargo.SteelSheet, truck.cargo.CopperWire = 100, 100
local limit = Cargo.carryLimit(player)
check(Cargo.unload(player), "unload")
check(Cargo.carriedWeight(data) <= limit, "carry limit holds")
check((data.inventory.SteelSheet or 0) + (truck.cargo.SteelSheet or 0) == 100, "no steel lost")
check((data.inventory.CopperWire or 0) + (truck.cargo.CopperWire or 0) == 100, "no wire lost")
local before = Cargo.carriedWeight(data)
Cargo.unload(player)
check(
	Cargo.carriedWeight(data) <= limit and Cargo.carriedWeight(data) >= before,
	"second unload stays within"
)
