--!strict
-- GuideService (flag guide): tells each client where the current goal is, so a new player is never left looking.
-- Sets the player attributes GuideTarget (Vector3) and GuideName. The server finds the place because far things are
-- not streamed to the client. It only reads: nothing here pays, moves or saves anything.

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Guide = require(ReplicatedStorage.Shared.Config.Guide)
local Pin = require(ReplicatedStorage.Shared.Config.Pin)
local Tiers = require(ReplicatedStorage.Shared.Config.Tiers)
local ToolLadder = require(ReplicatedStorage.Shared.Config.ToolLadder)
local Objectives = require(ReplicatedStorage.Shared.Config.Objectives)
local Shops = require(ReplicatedStorage.Shared.Config.Shops)
local Materials = require(ReplicatedStorage.Shared.Config.Materials)
local DataService = require(script.Parent.DataService)
local Flags = require(script.Parent.Parent.Flags)
local VehicleService = require(script.Parent.VehicleService)
local TruckStock = require(script.Parent.TruckStock)

local GuideService = {}

local CRATES: { [string]: boolean } =
	{ MetalCrate = true, Appliance = true, ElectricalCabinet = true }

local function machinePrice(): number
	for _, item in Shops.IronworksEquipment.items do
		if item.itemId == "SortingConveyor" then
			return item.price
		end
	end
	return 0
end

local function goalOf(done: { [string]: boolean }): string?
	for _, objective in Objectives do
		if not done[objective.id] then
			return objective.id
		end
	end
	return nil
end

-- The closest salvage object of the wanted kind that can still be dismantled.
local function nearestSalvage(from: Vector3, wanted: { [string]: boolean }): Vector3?
	local best: Vector3? = nil
	local bestDistance = math.huge
	for _, object in CollectionService:GetTagged("Salvage") do
		if not object:IsA("Model") or object:GetAttribute("Depleted") == true then
			continue
		end
		local typeId = object:GetAttribute("SalvageType")
		if typeof(typeId) ~= "string" or not wanted[typeId] then
			continue
		end
		local position = object:GetPivot().Position
		local distance = (position - from).Magnitude
		if distance < bestDistance then
			best, bestDistance = position, distance
		end
	end
	return best
end

local function find(player: Player, place: string, from: Vector3): Vector3?
	if place == "Crate" then
		return nearestSalvage(from, CRATES)
	elseif place == "MetalCrate" then
		return nearestSalvage(from, { MetalCrate = true })
			or nearestSalvage(from, { ElectricalCabinet = true })
	elseif place == "Truck" then
		local vehicle = VehicleService.get(player)
		return if vehicle then vehicle.seat.Position else nil
	elseif place == "Appliance" then
		return nearestSalvage(from, { Appliance = true })
	elseif place == "Wreck" then
		return nearestSalvage(from, { CarWreck = true })
	end
	local target: Instance? = nil
	if place == "Machine" then
		-- The conveyor takes Mixed Scrap; without one standing, point at the yard instead.
		local yard = Workspace:FindFirstChild("Yard_" .. player.UserId)
		target = yard and (yard:FindFirstChild("Placed_SortingConveyor", true) or yard)
	elseif place == "Yard" then
		target = Workspace:FindFirstChild("Yard_" .. player.UserId)
	else
		local field = Workspace:FindFirstChild("WestfieldStarterField")
		target = field and field:FindFirstChild(place)
	end
	if target and target:IsA("Model") then
		return target:GetPivot().Position
	elseif target and target:IsA("BasePart") then
		return target.Position
	end
	return nil
end

local function update(player: Player)
	local data = DataService.get(player)
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	local place: string? = nil
	if Flags.enabled("guide") and data and root and root:IsA("BasePart") then
		local carry = player:GetAttribute("CarryWeight")
		local limit = player:GetAttribute("CarryLimit")
		local scrap = data.inventory.MixedScrap or 0
		local goal = goalOf(data.tutorial.done)
		local needsTruck = goal == "haul" or goal == "sell_load"
		local vehicle = if needsTruck or goal == "process" then VehicleService.get(player) else nil
		if needsTruck and not vehicle then
			goal = "get_pickup"
		elseif goal == "sell_load" and vehicle and not Flags.enabled("physicalParts") then
			local hasSaleCargo = false
			for materialId, qty in vehicle.cargo do
				local material = Materials[materialId]
				if qty > 0 and material and material.rawValue > 0 then
					hasSaleCargo = true
					break
				end
			end
			if not hasSaleCargo then
				goal = "haul"
			end
		end
		-- Older saves could complete the purchase step with a Hand Cart or Metal Detector.
		if goal == "use_torch" and ToolLadder.best(data.unlocks).id == "" then
			goal = "buy_tool"
		end
		-- Recover if an older save advanced with a different machine, or the conveyor was picked up.
		if goal == "place_machine" or goal == "process" then
			local hasPlacedConveyor = false
			for _, placed in data.plot.placed do
				if placed.machineId == "SortingConveyor" then
					hasPlacedConveyor = true
					break
				end
			end
			if not hasPlacedConveyor then
				goal = if (data.inventory.machine_SortingConveyor or 0) > 0
					then "place_machine"
					else "buy_machine"
			end
		end
		local rung = if goal == nil then (Pin.current(data.pinnedGoal, data.unlocks)) else nil
		local processVehicle = if goal == "process" then vehicle else nil
		local occupant = if processVehicle then processVehicle.seat.Occupant else nil
		local machine = if processVehicle then find(player, "Machine", root.Position) else nil
		local chassis = if processVehicle then processVehicle.model.PrimaryPart else nil
		place = Guide.pick(
			if rung then "upgrade" else goal,
			data.money,
			machinePrice(),
			if typeof(carry) == "number" then carry else 0,
			if typeof(limit) == "number" then limit else 0,
			scrap,
			if rung then rung.shop else nil,
			if rung then rung.price else nil,
			if rung then rung.tier > Tiers.of(data.unlocks) else nil,
			if processVehicle
				then {
					scrap = processVehicle.cargo.MixedScrap or 0,
					readyForMachine = (occupant ~= nil and occupant.Parent == player.Character)
						or (
							machine ~= nil
							and chassis ~= nil
							and (machine - chassis.Position).Magnitude <= TruckStock.REACH
						),
				}
				else nil
		)
	end
	local position: Vector3? = nil
	if place and root and root:IsA("BasePart") then
		position = find(player, place, root.Position)
	end
	player:SetAttribute("GuideName", if position and place then Guide.NAMES[place] else nil)
	player:SetAttribute("GuideTarget", position)
	player:SetAttribute("NewDriver", if data then data.tutorial.done.get_pickup ~= true else nil)
end

function GuideService.start()
	task.spawn(function()
		while true do
			for _, player in Players:GetPlayers() do
				update(player)
			end
			task.wait(1)
		end
	end)
end

return GuideService
