-- QA 56 and 62 as logic: a chain still runs through with one-job-per-machine, and a parked truck can feed
-- a machine, a contract and the convoy.
local data
local crates = {}
local processGoals = 0
local player = { UserId = 1, SetAttribute = function() end }
local rootPos = { x = 0 }
local function at(x)
	return setmetatable({ x = x }, {
		__sub = function(a, b)
			return { Magnitude = math.abs(a.x - b.x) }
		end,
	})
end
player.Character = {
	FindFirstChild = function()
		return { Position = at(rootPos.x) }
	end,
}
local load = newServer({
	DataService = {
		get = function()
			return data
		end,
		markDirty = function() end,
		onBeforeRelease = function() end,
	},
	ObjectiveService = {
		report = function(_, eventId)
			if eventId == "process" then
				processGoals += 1
			end
		end,
	},
	ProgressionService = { check = function() end },
	NotifyService = { send = function() end },
	CodexService = { discover = function() end },
	Ledger = {
		source = function()
			return true
		end,
		funnel = function() end,
	},
	EconomyService = {
		addMaterial = function(_, id, qty)
			data.inventory[id] = (data.inventory[id] or 0) + qty
		end,
	},
	BundleService = {
		stowExcess = function() end,
		deliver = function(_, id, qty)
			crates[id] = (crates[id] or 0) + qty
		end,
	},
	RateLimit = { connectPrompt = function() end },
	Flags = {
		enabled = function()
			return true
		end,
	},
	Remotes = {
		get = function()
			return { FireClient = function() end, OnServerEvent = signal() }
		end,
	},
}, {
	Players = {
		GetPlayers = function()
			return { player }
		end,
		PlayerAdded = signal(),
		PlayerRemoving = signal(),
		GetPlayerByUserId = function()
			return player
		end,
	},
	RunService = {
		IsStudio = function()
			return false
		end,
	},
})
Vector2.new = function(x, y)
	return { X = x, Y = y }
end
local Machines, Stock = load("Machines"), load("TruckStock")
local truck = { cargo = {}, model = { PrimaryPart = { Position = at(5) } } }
Stock.vehicleOf = function()
	return truck
end
local M = load("MachineService")

-- One pass of the delivery loop: everything due is delivered once.
local function deliverDue()
	for _, job in data.pendingJobs do
		job.finishAt = os.time() - 1
	end
	local waits = 0
	task.wait = function()
		waits += 1
		if waits > 1 then
			error("stop")
		end
	end
	M.start()
	local loop = table.remove(spawned)
	pcall(loop[1])
	task.wait = function() end
end

data = {
	inventory = {},
	pendingJobs = {},
	unlocks = {},
	discoveries = {},
	stats = { totalEarned = 0 },
	plot = {
		placed = {
			{ uid = 1, machineId = "SortingConveyor", cx = 0, cz = 0, rot = 0 },
			{ uid = 2, machineId = "MetalPress", cx = 2, cz = 0, rot = 0 },
		},
	},
}
truck.cargo.MixedScrap = 40
check(M.startJob(player, "SortingConveyor", 1, 4, 1, nil), "conveyor runs on truck scrap")
check(processGoals == 1, "running a placed conveyor counts toward the tutorial")
check(truck.cargo.MixedScrap == nil, "scrap came off the truck")
deliverDue()
local sheets = Machines.SortingConveyor.recipes[1].outputQty * 4
check(
	#data.pendingJobs == 1 and data.pendingJobs[1].output == "SteelBundle",
	"chain started the press"
)
check((data.inventory.SteelSheet or 0) == sheets % 4, "press took every full batch")
deliverDue()
check(crates.SteelBundle == sheets // 4 and #data.pendingJobs == 0, "bundles arrive once")

-- Press already busy: the chain is skipped and nothing is lost.
data.inventory = { SteelSheet = 4, MixedScrap = 20 }
check(M.startJob(player, "MetalPress", 1, 1, 2, nil), "press busy")
check(processGoals == 1, "running a press does not count toward the conveyor tutorial")
check(M.startJob(player, "SortingConveyor", 1, 2, 1, nil), "conveyor starts")
data.pendingJobs[1].finishAt = os.time() + 999 -- the press job
local pressJob = data.pendingJobs[1]
data.pendingJobs[2].finishAt = os.time() - 1
local keep = pressJob.finishAt
local waits = 0
task.wait = function()
	waits += 1
	if waits > 1 then
		error("stop")
	end
end
M.start()
pcall(table.remove(spawned)[1])
task.wait = function() end
check(#data.pendingJobs == 1 and pressJob.finishAt == keep, "no second job on the busy press")
check(
	data.inventory.SteelSheet == Machines.SortingConveyor.recipes[1].outputQty * 2,
	"output stays with the player"
)

-- Convoy from the truck, and not from a truck that is away.
local Convoy = load("ConvoyService")
Convoy.start()
table.clear(spawned)
data.inventory = {}
truck.cargo = { SteelSheet = 5, CopperWire = 5, MixedScrap = 5 }
rootPos.x = 500
check(Convoy.contribute(player) == 0, "far truck cannot contribute")
rootPos.x = 0
check(Convoy.contribute(player) == 5, "parked truck contributes")

-- Contract from the truck.
local Contracts = load("ContractService")
Contracts.devReroll(player)
local first, contract = Contracts.devList(player)[1], Contracts.devList(player)[2]
check(first and contract, "contracts were rolled")
Contracts.devExpire(player, 1)
Contracts.open(player)
data.inventory = {}
truck.cargo = { [contract.material] = contract.qty + 2 }
check(not Contracts.deliver(player, first.id), "removed order cannot deliver a replacement")
check(truck.cargo[contract.material] == contract.qty + 2, "stale order leaves truck stock alone")
check(Contracts.deliver(player, contract.id), "contract delivers by id even when its row moves")
check(truck.cargo[contract.material] == 2, "took exactly the order")
