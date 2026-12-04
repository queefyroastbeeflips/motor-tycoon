--!strict
-- RecipeService (BUILD_QUEUE_V2 V2-11): builds Config/Recipes at the Starter Garage. Parts must be there (in your
-- hands, lying nearby, or in your truck parked beside it); materials come from your hands and nearby truck. The
-- server checks everything first and then takes it all with no yield, so a craft cannot half-happen.
-- Flag recipes (off by default) plus the physical parts flags. PartsService owns the remote and the garage panel.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Materials = require(ReplicatedStorage.Shared.Config.Materials)
local PartCatalog = require(ReplicatedStorage.Shared.Config.PartCatalog)
local Parts = require(ReplicatedStorage.Shared.Config.Parts)
local Recipes = require(ReplicatedStorage.Shared.Config.Recipes)
local Tiers = require(ReplicatedStorage.Shared.Config.Tiers)
local Flags = require(script.Parent.Parent.Flags)
local DataService = require(script.Parent.DataService)
local Ledger = require(script.Parent.Ledger)
local PartWorldService = require(script.Parent.PartWorldService)
local TruckStock = require(script.Parent.TruckStock)
local VehicleService = require(script.Parent.VehicleService)

local RecipeService = {}

local PART_REACH = 24
local TRUCK_REACH = 30
local GARAGE_RANGE = 40
local CONFIRM_SECONDS = 8
local EPIC = 4

local confirming: { [Player]: { key: string, at: number } } = {}

export type Row = { id: string, name: string, text: string, done: boolean }

function RecipeService.active(): boolean
	return Flags.enabled("recipes") and PartWorldService.active()
end

local function garageOf(player: Player): BasePart?
	local garage = Workspace:FindFirstChild("StarterGarage", true)
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if
		not garage
		or not garage:IsA("BasePart")
		or not root
		or (root.Position - garage.Position).Magnitude > GARAGE_RANGE
	then
		return nil
	end
	return garage
end

local function costText(recipe: Recipes.Recipe): string
	local pieces = { recipe.partText }
	for materialId, quantity in recipe.materials do
		table.insert(pieces, quantity .. " " .. Materials[materialId].displayName)
	end
	if recipe.coins > 0 then
		table.insert(pieces, "$" .. recipe.coins)
	end
	return table.concat(pieces, " + ")
end

local function isDone(
	unlocks: { [string]: boolean },
	recipe: Recipes.Recipe,
	vehicleId: string?
): boolean
	if recipe.truckPart then
		return unlocks[Parts.ownedKey(recipe.truckPart)] == true
	end
	return vehicleId ~= nil and unlocks[Recipes.truckKey(recipe.id, vehicleId)] == true
end

-- Rows for the garage panel; empty while the feature is off.
function RecipeService.rows(player: Player): { Row }
	local data = DataService.get(player)
	if not data or not RecipeService.active() then
		return {}
	end
	local vehicle = VehicleService.get(player)
	local rows: { Row } = {}
	for _, recipe in Recipes.LIST do
		table.insert(rows, {
			id = recipe.id,
			name = recipe.name,
			text = costText(recipe),
			done = isDone(data.unlocks, recipe, vehicle and vehicle.vehicleId),
		})
	end
	return rows
end

-- Returns success, a message for the player, and the truck part id to fit (if the recipe made one).
function RecipeService.build(player: Player, id: unknown): (boolean, string, string?)
	local recipe = if typeof(id) == "string" then Recipes.byId(id) else nil
	local data = DataService.get(player)
	if not recipe or not data or not RecipeService.active() then
		return false, "Unknown recipe.", nil
	end
	local garage = garageOf(player)
	if not garage then
		return false, "Visit the Starter Garage to build upgrades.", nil
	end
	local vehicle = VehicleService.get(player)
	if recipe.perTruck and not vehicle then
		return false, "Take out the truck you want to upgrade.", nil
	end
	local vehicleId = vehicle and vehicle.vehicleId
	if isDone(data.unlocks, recipe, vehicleId) then
		return false, "You already have that.", nil
	end
	local truckPart = recipe.truckPart and Parts.byId(recipe.truckPart)
	if truckPart and Tiers.of(data.unlocks) < truckPart.unlockTier then
		return false, string.format("%s needs Tier %d.", truckPart.name, truckPart.unlockTier), nil
	end
	if data.money < recipe.coins then
		return false, "Not enough money.", nil
	end
	for materialId, quantity in recipe.materials do
		if TruckStock.count(player, data, materialId) < quantity then
			local name = Materials[materialId].displayName
			return false, string.format("You need %d %s with you.", quantity, name), nil
		end
	end
	local chosen = Recipes.pick(
		recipe,
		PartWorldService.near(player, garage.Position, PART_REACH, TRUCK_REACH)
	)
	if not chosen then
		local message = "Bring " .. recipe.partText .. " to the garage (by hand or in your truck)."
		return false, message, nil
	end

	local uids = {}
	local best = chosen[#chosen] -- sorted, so the last is the rarest
	for _, part in chosen do
		table.insert(uids, part.uid)
	end
	if best.rarity >= EPIC and best.rarity > recipe.minRarity then
		local key = recipe.id .. ":" .. table.concat(uids, ",")
		local asked = confirming[player]
		if not asked or asked.key ~= key or os.clock() - asked.at > CONFIRM_SECONDS then
			confirming[player] = { key = key, at = os.clock() }
			local name = PartCatalog.RARITY_NAMES[best.rarity]
				.. " "
				.. PartCatalog.byId[best.defId].name
			return false, "This uses up your " .. name .. ". Press Build again to do it.", nil
		end
	end
	confirming[player] = nil

	-- Everything was checked above and nothing below yields.
	if not PartWorldService.consume(player, uids) then
		return false, "Those parts moved. Try again.", nil
	end
	for materialId, quantity in recipe.materials do
		TruckStock.take(player, data, materialId, quantity)
	end
	if recipe.coins > 0 then
		Ledger.sink(player, "parts", recipe.coins)
	end
	if recipe.truckPart then
		data.unlocks[Parts.ownedKey(recipe.truckPart)] = true
	else
		data.unlocks[Recipes.truckKey(recipe.id, vehicleId :: string)] = true
		VehicleService.refreshParts(player)
	end
	DataService.markDirty(player)
	return true, "Built: " .. recipe.name .. ".", recipe.truckPart
end

function RecipeService.start()
	Players.PlayerRemoving:Connect(function(player: Player)
		confirming[player] = nil
	end)
	if RunService:IsStudio() then
		-- DevRecipe(player, recipeId): the same checks as the garage panel's Build button.
		-- DevRecipe(player, recipeId, "forget"): drops the part that recipe made, so QA 82 can run again.
		local hook = Instance.new("BindableEvent")
		hook.Name = "DevRecipe"
		hook.Parent = game:GetService("ServerStorage")
		hook.Event:Connect(function(player: Player, id: unknown, action: unknown)
			if action ~= "forget" then
				print("[DevRecipe]", RecipeService.build(player, id))
				return
			end
			local recipe = if typeof(id) == "string" then Recipes.byId(id) else nil
			local data = DataService.get(player)
			if recipe and recipe.truckPart and data then
				data.unlocks[Parts.ownedKey(recipe.truckPart)] = nil
				DataService.markDirty(player)
				print("[DevRecipe] forgot", recipe.truckPart)
			end
		end)
	end
end

return RecipeService
