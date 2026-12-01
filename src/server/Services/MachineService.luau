--!strict
-- MachineService: server-timed processing. A job takes input from the owner's inventory up front
-- and delivers output when finished. Pending jobs are NOT persisted yet; see docs/PERSISTENCE_SCHEMA.md
-- (open item: persist jobs so a crash cannot eat input).

local Machines = require(game.ReplicatedStorage.Shared.Config.Machines)
local DataService = require(script.Parent.DataService)
local EconomyService = require(script.Parent.EconomyService)

local MachineService = {}

local MAX_BATCHES = 20

function MachineService.startJob(
	player: Player,
	machineId: unknown,
	recipeIndex: unknown,
	batches: unknown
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
	if (data.inventory["machine_" .. machineId] or 0) < 1 then
		return false, "machine_not_owned"
	end
	local need = recipe.inputQty * batches
	if (data.inventory[recipe.input] or 0) < need then
		return false, "insufficient_input"
	end

	-- Take input now (atomic with respect to other server code: no yields before this point).
	data.inventory[recipe.input] -= need
	if data.inventory[recipe.input] <= 0 then
		data.inventory[recipe.input] = nil
	end
	DataService.markDirty(player)

	task.delay(recipe.seconds * batches, function()
		-- Player may have left; DataService.get returns nil then and the job is lost (known gap).
		EconomyService.addMaterial(player, recipe.output, recipe.outputQty * batches)
	end)
	return true, nil
end

return MachineService
