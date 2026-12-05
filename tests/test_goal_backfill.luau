-- Goals for things a save already owns are marked done on joining, without paying their reward.
local data
local paid = 0
local load = newServer({
	DataService = {
		get = function()
			return data
		end,
		markDirty = function() end,
	},
	Ledger = {
		source = function()
			paid += 1
		end,
	},
	NotifyService = { send = function() end },
	Remotes = {
		get = function()
			return { FireClient = function() end }
		end,
	},
}, nil)
local Objective = load("ObjectiveService")
local player = {}

data = { tutorial = { done = {} }, unlocks = {}, inventory = {}, plot = { placed = {} } }
Objective.backfill(player)
check(next(data.tutorial.done) == nil, "a new save has nothing marked")

data.unlocks.owned_UtilityTrailer = true
data.plot.placed = { { machineId = "MetalPress" } }
Objective.backfill(player)
local done = data.tutorial.done
check(done.buy_trailer and done.buy_press and done.buy_machine and done.place_machine, "owned goals done")
check(not done.buy_big_truck and not done.buy_tool and not done.salvage, "nothing else done")
check(paid == 0, "no reward for backfilled goals")
