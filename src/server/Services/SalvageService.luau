--!strict
-- SalvageService: server tracks per-object stage and pays out rewards.
-- Salvage objects are Models in workspace tagged "Salvage" with a string attribute SalvageType.
-- Clients only request "dismantle step on object"; server validates distance and stage.

local CollectionService = game:GetService("CollectionService")

local SalvageObjects = require(game.ReplicatedStorage.Shared.Config.SalvageObjects)
local DataService = require(script.Parent.DataService)
local CargoService = require(script.Parent.CargoService)
local ObjectiveService = require(script.Parent.ObjectiveService)
local CodexService = require(script.Parent.CodexService)
local Remotes = require(game.ReplicatedStorage.Shared.Remotes)
local EventParticipation = require(script.Parent.EventParticipation)

local MAX_INTERACT_DISTANCE = 12

local stageByObject: { [Instance]: number } = {}

local SalvageService = {}

-- Studio-only: DevCodex sets this to force one rare material into the next final-step roll.
SalvageService.devForceRare = nil :: string?

local function rollRewards(def: SalvageObjects.SalvageDef): { [string]: number }
	local out = {}
	for _, r in def.rewards do
		out[r.material] = math.random(r.min, r.max)
	end
	-- Rare finds: independent chance per entry, one unit each.
	if def.rareChances then
		for _, rare in def.rareChances do
			if math.random() < rare.chance then
				out[rare.material] = (out[rare.material] or 0) + 1
			end
		end
	end
	if SalvageService.devForceRare then
		out[SalvageService.devForceRare] = (out[SalvageService.devForceRare] or 0) + 1
		SalvageService.devForceRare = nil
	end
	return out
end

function SalvageService.dismantleStep(player: Player, object: Instance): boolean
	if not CollectionService:HasTag(object, "Salvage") or not object:IsA("Model") then
		return false
	end
	local typeId = object:GetAttribute("SalvageType")
	local def = if typeof(typeId) == "string" then SalvageObjects[typeId] else nil
	if not def then
		return false
	end

	-- A depleted object gives nothing until it respawns (otherwise extra steps would re-roll the loot).
	if object:GetAttribute("Depleted") == true then
		return false
	end

	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if
		not root
		or (root.Position - object:GetPivot().Position).Magnitude > MAX_INTERACT_DISTANCE
	then
		return false
	end

	-- Cutting Torch owners need one step fewer (minimum 2) on wrecks and appliances. Checked here
	-- on the server from saved ownership, so no client request can fake it.
	local needed = def.stages
	local profile = DataService.get(player)
	if
		profile
		and profile.unlocks["owned_CuttingTorch"]
		and (
			typeId == "CarWreck"
			or typeId == "PileupWreck"
			or typeId == "NightWreck"
			or typeId == "Appliance"
		)
	then
		needed = math.max(2, def.stages - 1)
	end
	local stage = (stageByObject[object] or 0) + 1
	local toCargo = false
	local lootTally: { [string]: number }? = nil
	if stage >= needed then
		local rewards = rollRewards(def)
		lootTally = rewards
		-- All or nothing: if the loot cannot be carried or loaded, the last step does not happen.
		local placed, loadedIntoTruck = CargoService.placeRewards(player, rewards)
		if not placed then
			return false
		end
		toCargo = loadedIntoTruck
		-- Codex: first time each material or salvage type is obtained.
		for materialId in rewards do
			CodexService.discover(player, materialId)
		end
		CodexService.discover(player, def.id)
	end
	stageByObject[object] = stage
	object:SetAttribute("Stage", stage) -- clients read this to show visual damage
	-- Feedback for the acting player only (sound, particles, toast); one remote per accepted step.
	Remotes.get("DismantleStep"):FireClient(player, {
		object = object,
		stage = math.min(stage, needed),
		total = needed,
		loot = lootTally,
	})

	if stage >= needed then
		local data = DataService.get(player)
		if data then
			data.stats.salvageDismantled += 1
		end
		ObjectiveService.report(player, "salvage")
		local eventId = object:GetAttribute("EventId")
		if typeof(eventId) == "string" then
			EventParticipation.record(eventId, player)
		end
		if toCargo and (typeId == "CarWreck" or typeId == "PileupWreck") then
			ObjectiveService.report(player, "haul")
		end
		object:SetAttribute("Depleted", true)
		task.delay(def.respawnSeconds, function()
			stageByObject[object] = nil
			object:SetAttribute("Stage", 0)
			object:SetAttribute("Depleted", false)
		end)
	end
	return true
end

return SalvageService
