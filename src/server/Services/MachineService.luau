--!strict
-- MachineService: server-timed processing. A job takes input from the owner's inventory up front
-- and delivers output when finished. Pending jobs are stored in PlayerData.pendingJobs and saved.

local Machines = require(game.ReplicatedStorage.Shared.Config.Machines)
local Materials = require(game.ReplicatedStorage.Shared.Config.Materials)
local Chain = require(game.ReplicatedStorage.Shared.Config.Chain)
local Players = game:GetService("Players")

local DataService = require(script.Parent.DataService)
local TruckStock = require(script.Parent.TruckStock)
local NotifyService = require(script.Parent.NotifyService)
local EconomyService = require(script.Parent.EconomyService)
local JobService = require(script.Parent.JobService)
local ObjectiveService = require(script.Parent.ObjectiveService)
local CodexService = require(script.Parent.CodexService)
local BundleService = require(script.Parent.BundleService)
local Bundles = require(game.ReplicatedStorage.Shared.Config.Bundles)

local MachineService = {}

local JOB_TEXT: { [string]: string } = {
	bad_args = "Invalid request",
	unknown_recipe = "Unknown recipe",
	bad_batches = "Nothing to process",
	no_profile = "Your data is still loading",
	machine_not_owned = "You need to buy this machine first (Ironworks Equipment)",
	insufficient_input = "Not enough material",
	machine_busy = "Still working. Wait for this batch to finish.",
}

-- A machine counts as owned if it is in the inventory (unplaced) or placed in the yard.
function MachineService.owns(data: any, machineId: string): boolean
	if (data.inventory["machine_" .. machineId] or 0) >= 1 then
		return true
	end
	for _, placed in data.plot.placed do
		if placed.machineId == machineId then
			return true
		end
	end
	return false
end

local MAX_BATCHES = 20

-- One running job per machine. A placed machine cannot take a second job, and across the yard and the public stations
-- a player can never run more jobs of a type than they own machines of it (so pick up and re-place gains nothing).
function MachineService.isBusy(
	data: any,
	machineId: string,
	machineUid: number?,
	now: number
): boolean
	local owned = data.inventory["machine_" .. machineId] or 0
	for _, placed in data.plot.placed do
		if placed.machineId == machineId then
			owned += 1
		end
	end
	local running = 0
	for _, job in data.pendingJobs do
		if job.finishAt > now then
			if machineUid and job.machineUid == machineUid then
				return true
			end
			if job.machineId == machineId then
				running += 1
			end
		end
	end
	return running >= owned
end

function MachineService.startJob(
	player: Player,
	machineId: unknown,
	recipeIndex: unknown,
	batches: unknown,
	machineUid: number?, -- placed machine running the job (nil for public stations)
	speed: number? -- time multiplier, e.g. Chain.SPEEDUP for chained batches
): (boolean, string?)
	if
		typeof(machineId) ~= "string"
		or typeof(recipeIndex) ~= "number"
		or typeof(batches) ~= "number"
	then
		return false, "bad_args"
	end
	local def = Machines[machineId]
	local recipe = def and def.recipes[recipeIndex]
	if not def or not recipe then
		return false, "unknown_recipe"
	end
	if batches < 1 or batches > MAX_BATCHES or batches ~= math.floor(batches) then
		return false, "bad_batches"
	end
	local data = DataService.get(player)
	if not data then
		return false, "no_profile"
	end
	if not MachineService.owns(data, machineId) then
		return false, "machine_not_owned"
	end
	if MachineService.isBusy(data, machineId, machineUid, os.time()) then
		return false, "machine_busy"
	end
	local need = recipe.inputQty * batches
	if TruckStock.count(player, data, recipe.input) < need then
		return false, "insufficient_input"
	end

	-- Take input now (atomic with respect to other server code: no yields before this point).
	TruckStock.take(player, data, recipe.input, need)
	DataService.markDirty(player)

	-- The job lives in the player's saved data, so leaving or crashing cannot lose it. It completes
	-- when the player is next in a server (see the loop in start()).
	table.insert(data.pendingJobs, {
		output = recipe.output,
		qty = recipe.outputQty * batches,
		machineId = machineId,
		machineUid = machineUid,
		finishAt = os.time() + math.ceil(recipe.seconds * batches * (speed or 1)),
	})
	if machineId == "SortingConveyor" and machineUid then
		ObjectiveService.report(player, "process")
	end
	JobService.note(player, "process", nil, batches)
	return true, nil
end

-- A batch that does not come from a recipe (the Shredder). `take` removes the input and runs only after every check,
-- with no yield before the jobs are stored. One job per output material; only the first is tied to the machine,
-- so the batch counts as one running job.
function MachineService.startBatch(
	player: Player,
	machineId: string,
	machineUid: number,
	outputs: { { id: string, qty: number } },
	seconds: number,
	take: () -> boolean
): (boolean, string?)
	local data = DataService.get(player)
	if not data then
		return false, "no_profile"
	end
	if not MachineService.owns(data, machineId) then
		return false, "machine_not_owned"
	end
	local now = os.time()
	if MachineService.isBusy(data, machineId, machineUid, now) then
		return false, "machine_busy"
	end
	if #outputs == 0 or not take() then
		return false, "insufficient_input"
	end
	for index, output in outputs do
		table.insert(data.pendingJobs, {
			output = output.id,
			qty = output.qty,
			machineId = if index == 1 then machineId else nil,
			machineUid = if index == 1 then machineUid else nil,
			finishAt = now + seconds,
		})
	end
	DataService.markDirty(player)
	return true, nil
end

function MachineService.reasonText(reason: string?): string
	return JOB_TEXT[reason or ""] or "Could not start"
end

-- Station interaction: runs as many full batches as the player's inventory allows (max 20).
-- Used by the public starter stations and by machines placed in a yard.
function MachineService.runStation(
	player: Player,
	machineId: string,
	recipeIndex: number,
	machineUid: number?
)
	local def = Machines[machineId]
	local recipe = def and def.recipes[recipeIndex]
	local data = DataService.get(player)
	if not def or not recipe or not data then
		return
	end
	local inputName = Materials[recipe.input].displayName
	local batches = math.min(
		MAX_BATCHES,
		math.floor(TruckStock.count(player, data, recipe.input) / recipe.inputQty)
	)
	if batches < 1 then
		NotifyService.send(player, string.format("Need %d %s", recipe.inputQty, inputName))
		return
	end
	local ok, reason =
		MachineService.startJob(player, machineId, recipeIndex, batches, machineUid, nil)
	if ok then
		NotifyService.send(
			player,
			string.format(
				"Processing %d batch(es), ready in %ds",
				batches,
				recipe.seconds * batches
			)
		)
	else
		NotifyService.send(player, JOB_TEXT[reason or ""] or "Could not start")
	end
end

-- Chain rule: a finished job in placed machine A starts every full batch its output allows in a
-- neighbouring placed machine B whose recipe takes that output, 20% faster. Adjacency is checked
-- against the current yard, so moving B away stops the chain.
local function chainFrom(player: Player, data: any, job: any)
	if not job.machineUid or job.machineId == "Shredder" then
		return
	end
	local source = nil
	for _, placed in data.plot.placed do
		if placed.uid == job.machineUid then
			source = placed
		end
	end
	if not source then
		return
	end
	for _, target in data.plot.placed do
		local index = Chain.recipeFor(target.machineId, job.output)
		if target ~= source and index and Chain.sharedEdge(source, target) then
			local recipe = Machines[target.machineId].recipes[index]
			local batches = math.min(MAX_BATCHES, math.floor(job.qty / recipe.inputQty))
			if batches >= 1 then
				local ok = MachineService.startJob(
					player,
					target.machineId,
					index,
					batches,
					target.uid,
					Chain.SPEEDUP
				)
				if ok then
					NotifyService.send(
						player,
						string.format(
							"Chain: %s started %d batch(es) automatically",
							Machines[target.machineId].displayName,
							batches
						)
					)
					return
				end
			end
		end
	end
end

-- While you were away (planner item OF): jobs already queued when a player left finish on the wall clock (finishAt is
-- saved), so on the first pass after loading they are delivered with ONE summary toast instead of one per job. Nothing
-- is paid in cash and no job is started while away (a chain follow-up starts at join time); a job can never be worth
-- more than its own queued time.
local checkedAway: { [Player]: boolean } = {}
Players.PlayerRemoving:Connect(function(player: Player)
	checkedAway[player] = nil
end)

-- Studio only (WorldService hook DevAway): pretend every queued job finished while the player was gone.
function MachineService.devAway(player: Player): number
	local data = DataService.get(player)
	if not data then
		return 0
	end
	for _, job in data.pendingJobs do
		job.finishAt = os.time() - 1
	end
	checkedAway[player] = nil
	return #data.pendingJobs
end

-- Delivers finished jobs for every player in this server.
function MachineService.start()
	task.spawn(function()
		while true do
			task.wait(1)
			local now = os.time()
			for _, player in Players:GetPlayers() do
				local data = DataService.get(player)
				if data then
					local firstPass = not checkedAway[player]
					checkedAway[player] = true
					local away: { [string]: number } = {}
					for i = #data.pendingJobs, 1, -1 do
						local job = data.pendingJobs[i]
						if job.finishAt <= now then
							table.remove(data.pendingJobs, i)
							if job.machineUid and Bundles.isPhysical(job.output) then
								-- Placed machines drop bundles as crates in the yard (BundleService).
								BundleService.deliver(player, job.output, job.qty)
							else
								EconomyService.addMaterial(player, job.output, job.qty)
							end
							CodexService.discover(player, job.output)
							if firstPass then
								away[job.output] = (away[job.output] or 0) + job.qty
							else
								NotifyService.send(player, "Processing finished!")
							end
							chainFrom(player, data, job)
							BundleService.stowExcess(player, job.output, job.qty)
						end
					end
					if firstPass and next(away) ~= nil then
						local parts = {}
						for output, qty in away do
							local def = Materials[output]
							table.insert(
								parts,
								string.format("%d %s", qty, if def then def.displayName else output)
							)
						end
						table.sort(parts)
						NotifyService.send(
							player,
							"While you were away: " .. table.concat(parts, ", ") .. " finished"
						)
					end
					-- Publish per-machine status so yard machines can show "Working 12s".
					-- Jobs from placed machines publish per uid ("JobU_<uid>"); public-station jobs
					-- publish per machine type ("Job_<id>").
					local latest: { [string]: number } = {}
					local latestUid: { [number]: number } = {}
					for _, job in data.pendingJobs do
						if job.machineUid then
							latestUid[job.machineUid] =
								math.max(latestUid[job.machineUid] or 0, job.finishAt)
						elseif job.machineId then
							latest[job.machineId] =
								math.max(latest[job.machineId] or 0, job.finishAt)
						end
					end
					for machineId in Machines do
						player:SetAttribute("Job_" .. machineId, latest[machineId])
					end
					for _, placed in data.plot.placed do
						player:SetAttribute("JobU_" .. placed.uid, latestUid[placed.uid])
					end
				end
			end
		end
	end)
end

return MachineService
