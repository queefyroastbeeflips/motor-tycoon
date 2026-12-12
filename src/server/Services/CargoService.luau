--!strict
-- CargoService: server-authoritative hauling. Raw materials move between a player's inventory and
-- their vehicle's cargo hold. The server checks range, ownership and weight capacity; the client only
-- asks. Cargo is held in memory on the vehicle and is returned to the inventory if the vehicle despawns.
-- Capacity comes from Config/Vehicles (pickup, plus the utility trailer when it is hitched).

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local HaulRefusal = require(ReplicatedStorage.Shared.Config.HaulRefusal)
local Materials = require(ReplicatedStorage.Shared.Config.Materials)
local Vehicles = require(ReplicatedStorage.Shared.Config.Vehicles)
local DataService = require(script.Parent.DataService)
local RateLimit = require(script.Parent.Parent.Util.RateLimit)
local NotifyService = require(script.Parent.NotifyService)
local VehicleService = require(script.Parent.VehicleService)
local TruckStock = require(script.Parent.TruckStock)

local CargoService = {}

local USE_RANGE = 20 -- studs from the pickup
local CARRY_LIMIT = 60 -- weight a player can carry on foot (test value)

local HAND_CART_LIMIT = 100 -- carry limit with the Hand Cart tool (Miller's Hardware)

-- Weight a player can carry on foot: 60, or 100 with the Hand Cart (saved as unlocks.owned_HandCart).
function CargoService.carryLimit(player: Player?): number
	local data = if player then DataService.get(player) else nil
	if data and data.unlocks["owned_HandCart"] then
		return HAND_CART_LIMIT
	end
	return CARRY_LIMIT
end

function CargoService.capacity(vehicle: VehicleService.Vehicle): number
	local cap = Vehicles[vehicle.vehicleId].maxCargoWeight
	local bonus = vehicle.model:GetAttribute("BedBonus") -- set by VehicleService.refreshParts
	if typeof(bonus) == "number" then
		cap += bonus
	end
	if vehicle.trailer and vehicle.hitched then
		cap += Vehicles.UtilityTrailer.maxCargoWeight
	end
	return cap
end

-- Materials in the hold plus loose parts riding in the bed (PartWorldService keeps the PartWeight attribute).
function CargoService.weight(vehicle: VehicleService.Vehicle): number
	local parts = vehicle.model:GetAttribute("PartWeight")
	local total = if typeof(parts) == "number" then parts else 0
	for materialId, qty in vehicle.cargo do
		local def = Materials[materialId]
		if def then
			total += def.weight * qty
		end
	end
	return total
end

local function inRange(player: Player, vehicle: VehicleService.Vehicle): boolean
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local chassis = vehicle.model.PrimaryPart
	if not root or not chassis or not root:IsA("BasePart") then
		return false
	end
	return (root.Position - chassis.Position).Magnitude <= USE_RANGE
end

local function publish(vehicle: VehicleService.Vehicle)
	vehicle.model:SetAttribute("CargoWeight", CargoService.weight(vehicle))
	vehicle.model:SetAttribute("CargoCapacity", CargoService.capacity(vehicle))
end

-- Republishes the weight attributes after something outside this service changed the load.
function CargoService.refresh(vehicle: VehicleService.Vehicle)
	publish(vehicle)
end

function CargoService.refreshFor(player: Player)
	local vehicle = VehicleService.get(player)
	if vehicle then
		publish(vehicle)
	end
end

-- Moves as much raw inventory as fits into the vehicle. Returns weight loaded, or nil + reason.
function CargoService.load(player: Player): (number?, string?)
	local vehicle = VehicleService.get(player)
	local data = DataService.get(player)
	if not vehicle or not data then
		return nil, "You have no pickup."
	end
	if not inRange(player, vehicle) then
		return nil, "Too far from your pickup."
	end
	local room = CargoService.capacity(vehicle) - CargoService.weight(vehicle)
	local loaded = 0
	for materialId, def in Materials do
		local have = data.inventory[materialId] or 0
		if have > 0 and def.weight > 0 then
			local fit = math.min(have, math.floor(room / def.weight))
			if fit > 0 then
				data.inventory[materialId] = have - fit
				if data.inventory[materialId] == 0 then
					data.inventory[materialId] = nil
				end
				vehicle.cargo[materialId] = (vehicle.cargo[materialId] or 0) + fit
				room -= fit * def.weight
				loaded += fit * def.weight
			end
		end
	end
	if loaded == 0 then
		return nil, "Nothing to load (or the truck is full)."
	end
	DataService.markDirty(player)
	publish(vehicle)
	return loaded, nil
end

-- Puts `qty` of one material straight into the player's truck if it is near and has room.
function CargoService.addToVehicle(
	player: Player,
	materialId: string,
	qty: number,
	fromPosition: Vector3?
): (boolean, string?)
	local vehicle = VehicleService.get(player)
	local def = Materials[materialId]
	if not vehicle or not def then
		return false, "You have no pickup."
	end
	local chassis = vehicle.model.PrimaryPart
	if
		not chassis or (fromPosition and (fromPosition - chassis.Position).Magnitude > USE_RANGE)
	then
		return false, "Too far from your pickup."
	end
	if CargoService.weight(vehicle) + def.weight * qty > CargoService.capacity(vehicle) then
		return false, "Your truck is full."
	end
	vehicle.cargo[materialId] = (vehicle.cargo[materialId] or 0) + qty
	publish(vehicle)
	DataService.markDirty(player)
	return true, nil
end

TruckStock.onChanged = publish

-- Moves what fits under the carry limit from the vehicle to the hands. Returns weight unloaded, or nil + reason.
function CargoService.unload(player: Player): (number?, string?)
	local vehicle = VehicleService.get(player)
	local data = DataService.get(player)
	if not vehicle or not data then
		return nil, "You have no pickup."
	end
	if not inRange(player, vehicle) then
		return nil, "Too far from your pickup."
	end
	local ids = {}
	for materialId in vehicle.cargo do
		table.insert(ids, materialId)
	end
	if #ids == 0 then
		return nil, "The truck is empty."
	end
	table.sort(ids)
	local room = CargoService.carryLimit(player) - CargoService.carriedWeight(data)
	local unloaded, moved = 0, 0
	for _, materialId in ids do
		local def = Materials[materialId]
		local weight = def and def.weight or 0
		local have = vehicle.cargo[materialId]
		local fit = if weight > 0 then math.clamp(math.floor(room / weight), 0, have) else have
		if fit > 0 then
			data.inventory[materialId] = (data.inventory[materialId] or 0) + fit
			vehicle.cargo[materialId] = if have > fit then have - fit else nil
			room -= fit * weight
			unloaded += fit * weight
			moved += fit
		end
	end
	if moved == 0 then
		return nil, "Your hands are full. Sell or use it with your truck parked close."
	end
	DataService.markDirty(player)
	publish(vehicle)
	return unloaded, nil
end

local function weightOf(items: { [string]: number }): number
	local total = 0
	for materialId, qty in items do
		local def = Materials[materialId]
		if def then
			total += def.weight * qty
		end
	end
	return total
end

function CargoService.carriedWeight(data: { inventory: { [string]: number } }): number
	return weightOf(data.inventory)
end

-- Routes salvage rewards: into the inventory if the player can carry them, otherwise into the
-- pickup if it is close with room, otherwise refuses (all or nothing) and tells the player why.
-- The first haul can prefer a nearby truck so small wreck rolls still teach loading and selling cargo.
function CargoService.placeRewards(
	player: Player,
	rewards: { [string]: number },
	preferTruck: boolean?
): (boolean, boolean)
	local data = DataService.get(player)
	if not data then
		return false, false
	end
	local incoming = weightOf(rewards)
	local handsFit = weightOf(data.inventory) + incoming <= CargoService.carryLimit(player)
	local vehicle = if preferTruck or not handsFit then VehicleService.get(player) else nil
	local truckFits = vehicle ~= nil
		and inRange(player, vehicle)
		and CargoService.weight(vehicle) + incoming <= CargoService.capacity(vehicle)
	if handsFit and not (preferTruck and truckFits) then
		for materialId, qty in rewards do
			data.inventory[materialId] = (data.inventory[materialId] or 0) + qty
		end
		DataService.markDirty(player)
		return true, false
	end
	if vehicle and truckFits then
		for materialId, qty in rewards do
			vehicle.cargo[materialId] = (vehicle.cargo[materialId] or 0) + qty
		end
		publish(vehicle)
		DataService.markDirty(player) -- so the next autosave records the new cargo
		NotifyService.send(player, "Loaded into your pickup.")
		return true, true
	end
	local truck: HaulRefusal.Truck? = nil
	if vehicle then
		local capacity = CargoService.capacity(vehicle)
		truck = {
			near = inRange(player, vehicle),
			free = capacity - CargoService.weight(vehicle),
			capacity = capacity,
		}
	end
	NotifyService.send(
		player,
		HaulRefusal.message(incoming, CargoService.carryLimit(player), truck)
	)
	return false, false
end

local function respond(player: Player, label: string, amount: number?, reason: string?)
	if amount then
		NotifyService.send(player, string.format("%s %d weight", label, amount))
	else
		NotifyService.send(player, reason or "Cannot do that.")
	end
end

-- Adds Load (E) and Unload (F) prompts to the pickup bed. Call after VehicleService.spawnPickup.
function CargoService.attachPrompts(player: Player)
	local vehicle = VehicleService.get(player)
	if not vehicle then
		return
	end
	local bed = vehicle.model:FindFirstChild("Bed")
	if not bed then
		return
	end
	local function makePrompt(
		action: string,
		key: Enum.KeyCode,
		handler: (Player) -> (number?, string?)
	)
		local prompt = Instance.new("ProximityPrompt")
		prompt.Name = action .. "Prompt"
		prompt.ActionText = action .. " cargo"
		prompt.ObjectText = "Pickup bed"
		prompt.KeyboardKeyCode = key
		prompt.HoldDuration = 0.3
		prompt.MaxActivationDistance = 10
		prompt.RequiresLineOfSight = false
		prompt.UIOffset = Vector2.new(0, action == "Load" and 0 or 60)
		prompt.Parent = bed
		RateLimit.connectPrompt(prompt, "CargoService.prompt", function(who: Player)
			if who ~= player then
				NotifyService.send(who, "That's not your pickup.")
				return
			end
			local amount, reason = handler(who)
			respond(who, action == "Load" and "Loaded" or "Unloaded", amount, reason)
		end)
	end
	makePrompt("Load", Enum.KeyCode.E, CargoService.load)
	makePrompt("Unload", Enum.KeyCode.F, CargoService.unload)
	publish(vehicle)
	if next(vehicle.cargo) then
		NotifyService.send(player, "Your load from last time is in the truck.")
	end
end

return CargoService
