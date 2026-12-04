local data
local load = newServer({
	DataService = {
		get = function()
			return data
		end,
		markDirty = function() end,
	},
	ObjectiveService = { report = function() end },
	NotifyService = { send = function() end },
	EconomyService = {},
	CodexService = {},
	BundleService = {},
}, nil)
local M = load("MachineService")
local Machines = load("Machines")
local id, def = "MetalPress", Machines.MetalPress
local recipe = def.recipes[1]

local function fresh(placed, spare)
	data = {
		inventory = { [recipe.input] = recipe.inputQty * 100 },
		pendingJobs = {},
		plot = { placed = {} },
	}
	if spare > 0 then
		data.inventory["machine_" .. id] = spare
	end
	for uid = 1, placed do
		table.insert(data.plot.placed, { machineId = id, uid = uid })
	end
end
local function run(uid)
	return M.startJob({}, id, 1, 1, uid, nil)
end

fresh(1, 0)
check(run(1), "first job starts")
local before = data.inventory[recipe.input]
local ok, why = run(1)
check(not ok and why == "machine_busy", "same machine refuses a second job")
check(data.inventory[recipe.input] == before, "a refused job takes no material")
check(not run(nil), "the public station cannot add a job on top of the only machine")

data.pendingJobs[1].finishAt = os.time() - 1
check(run(1), "finished job frees the machine")

fresh(2, 0)
check(run(1) and run(2), "two machines run two jobs")
check(not run(1) and not run(2) and not run(nil), "and no third")

fresh(1, 0)
check(run(1), "start")
data.plot.placed = { { machineId = id, uid = 7 } } -- picked up and placed again (new uid)
check(not run(7), "re-placing a machine does not reset it")

fresh(0, 1)
check(run(nil), "public station works with an unplaced machine")
check(not run(nil), "but only one job")

fresh(0, 0)
local okNone, reason = run(nil)
check(not okNone and reason == "machine_not_owned", "still needs ownership")
