-- A truck's load must survive despawn, respawn and a vehicle swap, and never move into the hands by itself.
local data =
	{ truckCargo = { SteelSheet = 7 }, inventory = {}, unlocks = {}, stats = {}, discoveries = {} }
local load = newServer({
	DataService = {
		get = function()
			return data
		end,
		markDirty = function() end,
		onBeforeRelease = function() end,
	},
	NotifyService = { send = function() end },
	ObjectiveService = { report = function() end },
	RateLimit = {},
	PartVisuals = any(),
	Remotes = any(),
}, nil)
local V = load("VehicleService")
local player = { Name = "t", UserId = 1 }
V.spawnPickup(player, any(), nil)
local first = V.get(player)
check(first and first.cargo == data.truckCargo, "the truck holds the saved table itself")
first.cargo.CopperWire = 3
V.despawn(player)
check(V.get(player) == nil, "despawned")
check(data.truckCargo.SteelSheet == 7 and data.truckCargo.CopperWire == 3, "load stays saved")
check(next(data.inventory) == nil, "nothing lands in the hands")
V.spawnPickup(player, any(), "HeavyPickup")
check(V.get(player).cargo.SteelSheet == 7, "next truck has it")
V.spawnPickup(player, any(), nil) -- swap without despawning first
check(V.get(player).cargo.CopperWire == 3 and data.truckCargo.SteelSheet == 7, "swap keeps it once")
