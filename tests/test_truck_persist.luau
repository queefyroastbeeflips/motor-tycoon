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

-- The truck load goes through a real save, a forced leave and a rejoin: it comes back once, and never in the hands.
do
	local function deepCopy(v: any): any
		if type(v) ~= "table" then
			return v
		end
		local out = {}
		for k, x in v do
			out[k] = deepCopy(x)
		end
		return out
	end
	local records: { [string]: any } = {}
	local store = {
		UpdateAsync = function(_, k, f)
			local result = f(deepCopy(records[k]))
			if result then
				records[k] = deepCopy(result)
			end
			return result
		end,
	}
	local added, removing
	local loadReal = newServer({
		NotifyService = { send = function() end },
		ObjectiveService = { report = function() end },
		RateLimit = {},
		PartVisuals = any(),
		Remotes = any(),
	}, {
		DataStoreService = {
			GetDataStore = function()
				return store
			end,
		},
		RunService = {
			IsStudio = function()
				return false
			end,
		},
		Players = {
			PlayerAdded = {
				Connect = function(_, f)
					added = f
				end,
			},
			PlayerRemoving = {
				Connect = function(_, f)
					removing = f
				end,
			},
			GetPlayers = function()
				return {}
			end,
		},
	})
	local DataService, VehicleService = loadReal("DataService"), loadReal("VehicleService")
	DataService.start()
	local function player(): any
		return {
			UserId = 21,
			Name = "t",
			IsDescendantOf = function()
				return true
			end,
			Kick = function() end,
		}
	end

	local p = player()
	added(p)
	VehicleService.spawnPickup(p, any(), nil)
	local truck = VehicleService.get(p)
	truck.cargo.SteelSheet = 7
	truck.cargo.CopperWire = 3
	removing(p) -- forced leave with a loaded truck
	local saved = records.Player_21.data
	check(
		saved.truckCargo.SteelSheet == 7 and saved.truckCargo.CopperWire == 3,
		"the saved record holds the truck load"
	)
	check(next(saved.inventory) == nil, "the load did not move into the hands")

	local p2 = player()
	added(p2)
	VehicleService.spawnPickup(p2, any(), nil)
	local back = VehicleService.get(p2)
	check(
		back.cargo.SteelSheet == 7 and back.cargo.CopperWire == 3,
		"the rejoined truck has the same load"
	)
	check(next(DataService.get(p2).inventory) == nil, "still nothing in the hands")
	check(
		DataService.saveNow(p2) and records.Player_21.data.truckCargo.SteelSheet == 7,
		"autosave keeps it at 7, not 14"
	)
end
