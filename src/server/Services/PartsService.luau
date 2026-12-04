--!strict
-- PartsService: buying and fitting truck parts (Config/Parts) at the Starter Garage.
-- The client only asks (PartsAction: "buy" or "fit" plus a part id); the server checks the garage distance, tier,
-- ownership and money, charges through the Ledger (kind "parts"), saves in data.unlocks and refreshes the truck.
-- Saved keys: part_<id> (owned), fit_<slot>_<id> (fitted, exactly one per slot).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Parts = require(ReplicatedStorage.Shared.Config.Parts)
local Tiers = require(ReplicatedStorage.Shared.Config.Tiers)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local DataService = require(script.Parent.DataService)
local Ledger = require(script.Parent.Ledger)
local NotifyService = require(script.Parent.NotifyService)
local RecipeService = require(script.Parent.RecipeService)
local RateLimit = require(script.Parent.Parent.Util.RateLimit)
local VehicleService = require(script.Parent.VehicleService)

local PartsService = {}

local GARAGE_RANGE = 40 -- studs from the Starter Garage pad

local function tierOf(unlocks: { [string]: boolean }): number
	return Tiers.of(unlocks)
end

local function nearGarage(player: Player): boolean
	local garage = Workspace:FindFirstChild("StarterGarage", true)
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	if not garage or not garage:IsA("BasePart") or not root or not root:IsA("BasePart") then
		return false
	end
	return (root.Position - garage.Position).Magnitude <= GARAGE_RANGE
end

-- What the client needs to draw the panel: owned ids and the fitted id per slot.
function PartsService.state(player: Player): {
	owned: { [string]: boolean },
	fitted: { [string]: string },
	recipes: { RecipeService.Row },
	open: boolean?,
}?
	local data = DataService.get(player)
	if not data then
		return nil
	end
	local owned: { [string]: boolean } = {}
	for _, part in Parts.LIST do
		if Parts.owns(data.unlocks, part) then
			owned[part.id] = true
		end
	end
	local fitted: { [string]: string } = {}
	for slot, part in Parts.fitted(data.unlocks) do
		fitted[slot] = part.id
	end
	return { owned = owned, fitted = fitted, recipes = RecipeService.rows(player) }
end

function PartsService.push(player: Player, open: boolean?)
	local state = PartsService.state(player)
	if state then
		state.open = open
		Remotes.get("PartsState"):FireClient(player, state)
	end
end

function PartsService.buy(player: Player, id: unknown): (boolean, string)
	local part = if typeof(id) == "string" then Parts.byId(id) else nil
	local data = DataService.get(player)
	if not part or not data then
		return false, "Unknown part."
	end
	if part.price == 0 or data.unlocks[Parts.ownedKey(part.id)] then
		return false, "You already have that."
	end
	if not nearGarage(player) then
		return false, "Visit the Starter Garage to buy parts."
	end
	if tierOf(data.unlocks) < part.unlockTier then
		return false, string.format("%s needs Tier %d.", part.name, part.unlockTier)
	end
	if not Ledger.sink(player, "parts", part.price) then
		return false, "Not enough money."
	end
	data.unlocks[Parts.ownedKey(part.id)] = true
	DataService.markDirty(player)
	return true, string.format("Bought %s.", part.name)
end

function PartsService.fit(player: Player, id: unknown): (boolean, string)
	local part = if typeof(id) == "string" then Parts.byId(id) else nil
	local data = DataService.get(player)
	if not part or not data then
		return false, "Unknown part."
	end
	if not Parts.owns(data.unlocks, part) then
		return false, "Buy that part first."
	end
	if not nearGarage(player) then
		return false, "Visit the Starter Garage to change parts."
	end
	for _, other in Parts.inSlot(part.slot) do
		data.unlocks[Parts.fitKey(part.slot, other.id)] = nil
	end
	if part.price > 0 then
		data.unlocks[Parts.fitKey(part.slot, part.id)] = true
	end
	DataService.markDirty(player)
	VehicleService.refreshParts(player)
	return true, string.format("Fitted %s.", part.name)
end

function PartsService.start()
	local action = Remotes.get("PartsAction")
	action.OnServerEvent:Connect(function(player: Player, kind: unknown, id: unknown)
		if not RateLimit.allow(player, "PartsAction") then
			return
		end
		local ok, message = false, ""
		if kind == "buy" then
			ok, message = PartsService.buy(player, id)
			-- Buying fits the part at once: it is what the player wants nine times in ten.
			if ok then
				local fitted, fitMessage = PartsService.fit(player, id)
				if not fitted then
					message = message .. " " .. fitMessage
				end
			end
		elseif kind == "build" then
			local truckPart
			ok, message, truckPart = RecipeService.build(player, id)
			if ok and truckPart then
				PartsService.fit(player, truckPart)
			end
		elseif kind == "fit" then
			ok, message = PartsService.fit(player, id)
		elseif kind == "open" then
			PartsService.push(player, true)
			return
		else
			return
		end
		NotifyService.send(player, message)
		PartsService.push(player, true)
	end)
	Players.PlayerAdded:Connect(function(player: Player)
		task.delay(3, function()
			if player.Parent then
				PartsService.push(player, false)
			end
		end)
	end)
end

return PartsService
