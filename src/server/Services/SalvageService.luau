--!strict
-- SalvageService: server tracks per-object stage and pays out rewards.
-- Salvage objects are Models in workspace tagged "Salvage" with a string attribute SalvageType.
-- Clients only request "dismantle step on object"; server validates distance and stage.

local CollectionService = game:GetService("CollectionService")

local SalvageObjects = require(game.ReplicatedStorage.Shared.Config.SalvageObjects)
local DataService = require(script.Parent.DataService)
local CargoService = require(script.Parent.CargoService)
local ObjectiveService = require(script.Parent.ObjectiveService)
local EventParticipation = require(script.Parent.EventParticipation)

local MAX_INTERACT_DISTANCE = 12

local stageByObject: { [Instance]: number } = {}

local SalvageService = {}

local function rollRewards(def: SalvageObjects.SalvageDef): { [string]: number }
	local out = {}
	for _, r in def.rewards do
		out[r.material] = math.random(r.min, r.max)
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

	local stage = (stageByObject[object] or 0) + 1
	local toCargo = false
	if stage >= def.stages then
		local rewards = rollRewards(def)
		-- All or nothing: if the loot cannot be carried or loaded, the last step does not happen.
		local placed, loadedIntoTruck = CargoService.placeRewards(player, rewards)
		if not placed then
			return false
		end
		toCargo = loadedIntoTruck
	end
	stageByObject[object] = stage
	object:SetAttribute("Stage", stage) -- clients read this to show visual damage

	if stage >= def.stages then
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
