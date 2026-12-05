-- Goods that do not fit the hands go to the truck only as far as it has room; nothing is ever lost.
local data, vehicle, cap
local load = newServer({
	DataService = {
		get = function()
			return data
		end,
		markDirty = function() end,
	},
	Materials = { SteelSheet = { weight = 10 } },
	CargoService = {
		carryLimit = function()
			return 100
		end,
		carriedWeight = function(d)
			return (d.inventory.SteelSheet or 0) * 10
		end,
		capacity = function()
			return cap
		end,
		weight = function()
			return (data.truckCargo.SteelSheet or 0) * 10
		end,
		refreshFor = function() end,
	},
	VehicleService = {
		get = function()
			return vehicle
		end,
	},
	NotifyService = { send = function() end },
})
local Bundles = load("BundleService")
local player = {}

local function run(hands, onTruck, delivered)
	data = { inventory = { SteelSheet = hands }, truckCargo = { SteelSheet = onTruck } }
	Bundles.stowExcess(player, "SteelSheet", delivered)
	return data.inventory.SteelSheet, data.truckCargo.SteelSheet
end

vehicle, cap = {}, 200
local h, t = run(30, 0, 30)
check(h == 10 and t == 20, "truck takes what fits")
h, t = run(30, 20, 30)
check(h == 30 and t == 20, "full truck takes nothing")
h, t = run(15, 0, 15)
check(h == 10 and t == 5, "all the excess fits")
vehicle = nil
h, t = run(30, 0, 30)
check(h == 10 and t == 20, "no truck out: saved load as before")
