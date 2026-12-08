-- The Shredder: batch sizes, one job per machine, and parts leave only when the jobs are stored.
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
local Routes, M, Materials = load("PartRoutes"), load("MachineService"), load("Materials")

for defId, yields in Routes.YIELDS do
	for materialId, quantity in yields do
		check(Materials[materialId] and quantity >= 1, defId .. " yields real materials")
		check(
			table.find(Routes.MATERIAL_ORDER, materialId),
			materialId .. " is listed in the order"
		)
	end
end

local function many(n)
	local list = {}
	for i = 1, n do
		list[i] = "compact_door" -- 1 SteelSheet
	end
	return list
end
for _, case in
	{ { 1, 60, 1 }, { 4, 60, 4 }, { 5, 180, 5 }, { 12, 180, 12 }, { 13, 360, 14 }, { 20, 360, 23 } }
do
	local yields, seconds = Routes.shredBatch(many(case[1]))
	check(seconds == case[2], case[1] .. " parts take " .. case[2])
	check(yields.SteelSheet == case[3], case[1] .. " parts give " .. case[3])
end

local outputs = { { id = "SteelSheet", qty = 3 }, { id = "MixedScrap", qty = 2 } }
local taken = 0
local function run(uid, ok)
	return M.startBatch({}, "Shredder", uid, outputs, 60, function()
		taken += 1
		return ok ~= false
	end)
end
local function fresh(count)
	data = { inventory = {}, pendingJobs = {}, plot = { placed = {} } }
	for uid = 1, count do
		table.insert(data.plot.placed, { machineId = "Shredder", uid = uid })
	end
	taken = 0
end

fresh(0)
check(not run(1) and taken == 0, "needs a shredder, takes nothing")
fresh(1)
check(not run(1, false) and #data.pendingJobs == 0, "no jobs when the parts could not be taken")
check(run(1) and #data.pendingJobs == 2, "one job per material")
local before = taken
check(not run(1) and taken == before and #data.pendingJobs == 2, "busy machine takes nothing")
fresh(2)
check(run(1) and run(2), "a two material batch counts as one running job")
