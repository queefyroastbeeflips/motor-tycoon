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

data =
	{ tutorial = { done = {} }, unlocks = {}, inventory = {}, plot = { placed = {} }, stats = {} }
Objective.backfill(player)
check(next(data.tutorial.done) == nil, "a new save has nothing marked")

data.unlocks.owned_UtilityTrailer = true
data.plot.placed = { { machineId = "MetalPress" } }
Objective.backfill(player)
local done = data.tutorial.done
check(
	done.buy_trailer and done.buy_press and not done.buy_machine and not done.place_machine,
	"an unrelated machine does not satisfy the conveyor goals"
)
data.inventory.machine_SortingConveyor = 1
Objective.backfill(player)
check(
	done.buy_machine and not done.place_machine,
	"an unplaced conveyor satisfies only the purchase"
)
table.insert(data.plot.placed, { machineId = "SortingConveyor" })
Objective.backfill(player)
check(done.place_machine, "a placed conveyor satisfies the placement")
check(not done.buy_big_truck and not done.buy_tool and not done.salvage, "nothing else done")
check(not done.reach_tier1 and not done.first_contract, "no progress, no mark")
data.unlocks.tier_1 = true
data.stats.contractsDone = 2
Objective.backfill(player)
check(done.reach_tier1 and done.first_contract, "past progress marked")
check(paid == 0, "no reward for backfilled goals")

-- L11 steps: an older save past them is not sent back; a new one is not marked.
data =
	{ tutorial = { done = {} }, unlocks = {}, inventory = {}, plot = { placed = {} }, stats = {} }
Objective.backfill(player)
check(
	not data.tutorial.done.strip_more and not data.tutorial.done.sell_load,
	"new save: L11 steps open"
)
data.stats.salvageDismantled = 12
data.tutorial.done.haul = true
data.tutorial.done.sell = true
data.tutorial.done.buy_tool = true
data.unlocks.owned_CuttingTorch = true
Objective.backfill(player)
local d2 = data.tutorial.done
check(d2.strip_more and d2.use_torch, "old save past the salvage steps")
check(not d2.sell_load, "independent first haul and first sale do not prove a truck sale")

data = {
	tutorial = { done = {} },
	unlocks = { owned_HandCart = true, owned_MetalDetector = true },
	inventory = {},
	plot = { placed = {} },
	stats = { salvageDismantled = 10 },
}
Objective.backfill(player)
Objective.onPurchased(player, "HandCart")
Objective.onPurchased(player, "MetalDetector")
check(not data.tutorial.done.buy_tool, "non-cutting tools do not satisfy the purchase goal")
data.tutorial.done.buy_tool = true
Objective.backfill(player)
check(not data.tutorial.done.use_torch, "legacy non-cutting purchase does not satisfy the use goal")
data.tutorial.done.buy_tool = nil
Objective.onPurchased(player, "PlasmaCutter")
check(data.tutorial.done.buy_tool, "better cutting tools also satisfy the torch purchase goal")

-- A truck sale after the first haul finishes "sell your load", once, with its reward.
data = {
	tutorial = { done = { haul = true, sell = true } },
	unlocks = {},
	inventory = {},
	plot = { placed = {} },
	stats = {},
}
local before = paid
Objective.report(player, "sell")
check(
	not data.tutorial.done.sell_load and paid == before,
	"a sale from hands cannot finish the haul"
)
Objective.report(player, "sell", true)
check(
	data.tutorial.done.sell_load == true and paid == before + 1,
	"sale after the haul pays sell_load"
)
Objective.report(player, "sell", true)
check(paid == before + 1, "sell_load pays once")

-- The order: pickup by step 4, the torch as the first purchase.
local Objectives = load("Objectives")
local pos = {}
for i, o in Objectives do
	pos[o.id] = i
end
check(pos.get_pickup == 4, "pickup is step 4")
check(pos.buy_tool < pos.buy_machine, "the torch comes before the conveyor")
check(
	pos.sell_load == pos.haul + 1 and pos.use_torch == pos.buy_tool + 1,
	"new steps follow their cause"
)
