-- Crates handed back must respect the carry limit, with the rest saved on the truck and nothing lost.
local data = { inventory = {}, unlocks = {}, truckCargo = {} }
local release
local load = newServer({
	DataService = {
		get = function()
			return data
		end,
		markDirty = function() end,
		onBeforeRelease = function(f)
			release = f
		end,
		onSnapshot = function() end,
	},
	NotifyService = { send = function() end },
	RateLimit = {},
	VehicleService = {
		get = function()
			return nil
		end,
	},
}, nil)
local Bundles, Materials, Cargo = load("Bundles"), load("Materials"), load("CargoService")
local Service = load("BundleService")
Service.start()
table.clear(spawned)
Bundles.CAP = 0 -- everything queues, so no crate parts are needed
local player = {}
Service.deliver(player, "SteelBundle", 20)
release(player)
local held, trucked = data.inventory.SteelBundle or 0, data.truckCargo.SteelBundle or 0
check(held + trucked == 20, "all twenty accounted for")
check(held * Materials.SteelBundle.weight <= Cargo.carryLimit(player), "hands within the limit")
check(trucked > 0, "the rest is on the truck")
release(player)
check(
	(data.inventory.SteelBundle or 0) + (data.truckCargo.SteelBundle or 0) == 20,
	"not handed back twice"
)
