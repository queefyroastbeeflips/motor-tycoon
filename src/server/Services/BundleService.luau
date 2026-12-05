--!strict
-- BundleService: pressed bundles from placed machines drop as physical crates in the owner's yard.
-- Pick one up by hand (E, goes to your inventory if you can carry it) or load it into your truck (F).
-- Cap 6 uncollected per player, extra output queues. Unclaimed crates go back to the owner after 10 minutes, when they
-- leave, or if they fall out of the world: into the hands up to the carry limit, the rest onto the truck's saved load.
-- Crates are server-owned (network owner nil) and only the owner can use them.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Bundles = require(ReplicatedStorage.Shared.Config.Bundles)
local Materials = require(ReplicatedStorage.Shared.Config.Materials)
local DataService = require(script.Parent.DataService)
local RateLimit = require(script.Parent.Parent.Util.RateLimit)
local Stride = require(script.Parent.Parent.Util.Stride)
local NotifyService = require(script.Parent.NotifyService)
local CargoService = require(script.Parent.CargoService)
local VehicleService = require(script.Parent.VehicleService)

local BundleService = {}

type Crate = { part: BasePart, material: string, createdAt: number, carriedBy: Player? }

local active: { [Player]: { Crate } } = {}
local queued: { [Player]: { [string]: number } } = {}

-- Studio dev hook can shorten the timeout to test expiry.
BundleService.timeoutOverride = nil :: number?

-- How many of an item the player's truck can still take. With no truck out the load is only saved, so no limit.
local function truckRoom(player: Player, weight: number): number
	local vehicle = VehicleService.get(player)
	if not vehicle then
		return math.huge
	end
	local room = CargoService.capacity(vehicle) - CargoService.weight(vehicle)
	return math.max(0, math.floor(room / weight))
end

local function returnToInventory(player: Player, materialId: string, qty: number)
	local data = DataService.get(player)
	if not data or qty <= 0 then
		return
	end
	local def = Materials[materialId]
	local fit = qty -- an unknown or weightless item just goes back to the hands
	if def and def.weight > 0 then
		local room = CargoService.carryLimit(player) - CargoService.carriedWeight(data)
		fit = math.clamp(math.floor(room / def.weight), 0, qty)
	end
	if fit > 0 then
		data.inventory[materialId] = (data.inventory[materialId] or 0) + fit
	end
	if qty > fit then
		-- only a weighted item can be left over; what the truck cannot hold stays in the hands, never lost
		local loaded = math.min(qty - fit, truckRoom(player, (def :: any).weight))
		if loaded > 0 then
			data.truckCargo[materialId] = (data.truckCargo[materialId] or 0) + loaded
			CargoService.refreshFor(player)
			NotifyService.send(player, "Bundles you could not carry are on your truck.")
		end
		local rest = qty - fit - loaded
		if rest > 0 then
			data.inventory[materialId] = (data.inventory[materialId] or 0) + rest
			NotifyService.send(player, "Your truck is full. The rest stayed in your hands.")
		end
	end
	DataService.markDirty(player)
end

-- Finished goods go to the hands only up to the carry limit; the rest of this delivery goes to the truck. Call it
-- after anything that wants the goods straight away (the machine chain) has taken its share.
function BundleService.stowExcess(player: Player, materialId: string, delivered: number)
	local data = DataService.get(player)
	local def = Materials[materialId]
	if not data or not def or def.weight <= 0 then
		return
	end
	local over = CargoService.carriedWeight(data) - CargoService.carryLimit(player)
	local have = data.inventory[materialId] or 0
	local qty = math.min(math.ceil(over / def.weight), delivered, have)
	if qty <= 0 then
		return
	end
	local room = truckRoom(player, def.weight)
	if room < qty then
		NotifyService.send(player, "Your truck is full. The rest stayed in your hands.")
		qty = room
		if qty <= 0 then
			return
		end
	end
	data.inventory[materialId] = if have > qty then have - qty else nil
	data.truckCargo[materialId] = (data.truckCargo[materialId] or 0) + qty
	CargoService.refreshFor(player)
	NotifyService.send(player, "What you could not carry is on your truck.")
	DataService.markDirty(player)
end

local function removeCrate(player: Player, crate: Crate)
	local list = active[player]
	if list then
		local i = table.find(list, crate)
		if i then
			table.remove(list, i)
		end
	end
	crate.part:Destroy()
end

local function findCrate(player: Player, part: Instance): Crate?
	for _, crate in active[player] or {} do
		if crate.part == part then
			return crate
		end
	end
	return nil
end

local function nearEnough(player: Player, crate: Crate): boolean
	local root = player.Character
		and player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
	return root ~= nil and (root.Position - crate.part.Position).Magnitude <= Bundles.PICKUP_RANGE
end

-- B v2 hand carry: the crate is welded in front of the character (one at a time), walk speed drops by
-- its weight and jumping is off. E again drops it on the ground; F near the pickup loads it.
local carrying: { [Player]: Crate } = {}
local CARRY_OFFSET = CFrame.new(0, -0.3, -2.4)

local function setCarryMovement(player: Player, weight: number?)
	local humanoid = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
	if not humanoid then
		return
	end
	if weight then
		Stride.stop(humanoid) -- a sprinting speed must not be saved as the normal one
		if humanoid:GetAttribute("BaseWalkSpeed") == nil then
			humanoid:SetAttribute("BaseWalkSpeed", humanoid.WalkSpeed)
			humanoid:SetAttribute("BaseJumpHeight", humanoid.JumpHeight)
			humanoid:SetAttribute("BaseJumpPower", humanoid.JumpPower)
		end
		local base = humanoid:GetAttribute("BaseWalkSpeed") :: number
		humanoid.WalkSpeed = base
			* (1 - math.min(Bundles.CARRY_MAX_SLOW, weight * Bundles.CARRY_SLOW_PER_WEIGHT))
		humanoid.JumpHeight = 0
		humanoid.JumpPower = 0
	else
		local ws = humanoid:GetAttribute("BaseWalkSpeed")
		if typeof(ws) == "number" then
			humanoid.WalkSpeed = ws
			humanoid.JumpHeight = humanoid:GetAttribute("BaseJumpHeight") :: number
			humanoid.JumpPower = humanoid:GetAttribute("BaseJumpPower") :: number
		end
		humanoid:SetAttribute("BaseWalkSpeed", nil)
	end
end

local function setPromptTexts(crate: Crate, carried: boolean)
	local carry = crate.part:FindFirstChild("Carry") :: ProximityPrompt?
	if carry then
		carry.ActionText = if carried then "Drop" else "Carry"
	end
end

-- Puts a carried crate down in front of the player (or where it is, if the character is gone).
function BundleService.drop(player: Player): boolean
	local crate = carrying[player]
	if not crate then
		return false
	end
	carrying[player] = nil
	crate.carriedBy = nil
	local weld = crate.part:FindFirstChild("CarryWeld")
	if weld then
		weld:Destroy()
	end
	local root = player.Character
		and player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if root then
		crate.part.CFrame = root.CFrame * CFrame.new(0, -1.5, -3.5)
	end
	crate.part.CanCollide = true
	crate.part.Massless = false
	if crate.part.Parent then
		pcall(function()
			crate.part:SetNetworkOwner(nil)
		end)
	end
	setPromptTexts(crate, false)
	setCarryMovement(player, nil)
	return true
end

-- E on your crate: pick it up (welded in front) or, if you already hold this one, put it down.
function BundleService.carry(player: Player, part: Instance): boolean
	local crate = findCrate(player, part)
	if not crate then
		return false -- not this player's crate
	end
	if carrying[player] == crate then
		return BundleService.drop(player)
	end
	if carrying[player] then
		NotifyService.send(player, "You are already carrying a bundle. Drop it first (E).")
		return false
	end
	-- V2-3: a hand-held wreck part uses the same hands (set by PartWorldService).
	if player:GetAttribute("CarryingPart") ~= nil then
		NotifyService.send(player, "Your hands are full.")
		return false
	end
	if not nearEnough(player, crate) then
		return false
	end
	local root = player.Character
		and player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not root then
		return false
	end
	crate.part.CanCollide = false
	crate.part.Massless = true
	crate.part.CFrame = root.CFrame * CARRY_OFFSET
	local weld = Instance.new("WeldConstraint")
	weld.Name = "CarryWeld"
	weld.Part0 = root
	weld.Part1 = crate.part
	weld.Parent = crate.part
	crate.carriedBy = player
	carrying[player] = crate
	setPromptTexts(crate, true)
	setCarryMovement(player, Materials[crate.material].weight)
	-- Dying or respawning drops it where the body was.
	local humanoid = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
	if humanoid then
		humanoid.Died:Once(function()
			if carrying[player] == crate then
				BundleService.drop(player)
			end
		end)
	end
	return true
end

function BundleService.carried(player: Player): BasePart?
	local crate = carrying[player]
	return crate and crate.part
end

-- Truck load: puts the crate straight into the pickup bed if it is near and has room.
function BundleService.loadTruck(player: Player, part: Instance): boolean
	local crate = findCrate(player, part)
	if not crate or not nearEnough(player, crate) then
		return false
	end
	local ok, reason = CargoService.addToVehicle(player, crate.material, 1, crate.part.Position)
	if not ok then
		NotifyService.send(player, reason or "Cannot load that.")
		return false
	end
	if carrying[player] == crate then
		carrying[player] = nil
		setCarryMovement(player, nil)
	end
	removeCrate(player, crate)
	NotifyService.send(
		player,
		"Loaded " .. Materials[crate.material].displayName .. " into your pickup."
	)
	return true
end

local function spawnCrate(player: Player, materialId: string)
	local yard = Workspace:FindFirstChild("Yard_" .. player.UserId)
	local def = Materials[materialId]
	if not yard or not def then
		returnToInventory(player, materialId, 1)
		return
	end
	local origin = yard:GetAttribute("Origin")
	local cells = yard:GetAttribute("Cells")
	local size = (if typeof(cells) == "number" then cells else 12) * 4
	local base = if typeof(origin) == "Vector3" then origin else yard:GetPivot().Position

	local part = Instance.new("Part")
	part.Name = "Bundle_" .. materialId
	part.Size = Vector3.new(2.4, 2.4, 2.4)
	part.Color = if materialId == "CopperBundle"
		then Color3.fromRGB(184, 115, 51)
		else Color3.fromRGB(150, 155, 165)
	part.Material = Enum.Material.Metal
	-- Heavy and grippy, no bounce: a bumper nudges it instead of launching it (planner B v2 point 3).
	part.CustomPhysicalProperties = PhysicalProperties.new(4, 1.2, 0, 100, 1)
	part.Position = base + Vector3.new(math.random() * (size - 6) + 3, 6, -5 - math.random() * 3)
	part:SetAttribute("BundleMaterial", materialId)
	part:SetAttribute("BundleOwner", player.UserId)
	part.Parent = Workspace
	part:SetNetworkOwner(nil)

	local carry = Instance.new("ProximityPrompt")
	carry.Name = "Carry"
	carry.ActionText = "Carry"
	carry.ObjectText = def.displayName
	carry.KeyboardKeyCode = Enum.KeyCode.E
	carry.HoldDuration = 0.5
	carry.MaxActivationDistance = 10
	carry.RequiresLineOfSight = false
	carry.Parent = part
	RateLimit.connectPrompt(carry, "BundleService.carry", function(who: Player)
		if who ~= player then
			NotifyService.send(who, "That's not your bundle.")
			return
		end
		BundleService.carry(who, part)
	end)
	local load = Instance.new("ProximityPrompt")
	load.Name = "LoadTruck"
	load.ActionText = "Load into pickup"
	load.ObjectText = def.displayName
	load.KeyboardKeyCode = Enum.KeyCode.F
	load.HoldDuration = 0.5
	load.MaxActivationDistance = 10
	load.RequiresLineOfSight = false
	load.UIOffset = Vector2.new(0, 70)
	load.Parent = part
	RateLimit.connectPrompt(load, "BundleService.load", function(who: Player)
		if who ~= player then
			NotifyService.send(who, "That's not your bundle.")
			return
		end
		BundleService.loadTruck(who, part)
	end)

	active[player] = active[player] or {}
	table.insert(active[player], { part = part, material = materialId, createdAt = os.clock() })
end

-- Called by MachineService when a placed machine finishes a bundle job.
function BundleService.deliver(player: Player, materialId: string, qty: number)
	active[player] = active[player] or {}
	queued[player] = queued[player] or {}
	local spawned, waiting = 0, 0
	for _ = 1, qty do
		if #active[player] < Bundles.CAP then
			spawnCrate(player, materialId)
			spawned += 1
		else
			queued[player][materialId] = (queued[player][materialId] or 0) + 1
			waiting += 1
		end
	end
	local text = string.format("%d bundle(s) ready in your yard", spawned)
	if waiting > 0 then
		text ..= string.format(" (%d waiting, collect some first)", waiting)
	end
	NotifyService.send(player, text)
end

-- Returns every crate and queued bundle of this player to the inventory.
local function returnAll(player: Player)
	if carrying[player] then
		BundleService.drop(player)
	end
	for _, crate in table.clone(active[player] or {}) do
		returnToInventory(player, crate.material, 1)
		removeCrate(player, crate)
	end
	for materialId, qty in queued[player] or {} do
		returnToInventory(player, materialId, qty)
	end
	active[player] = nil
	queued[player] = nil
end

-- Studio dev helper: counts for tests.
function BundleService.devInfo(player: Player): (number, number)
	local waiting = 0
	for _, qty in queued[player] or {} do
		waiting += qty
	end
	return #(active[player] or {}), waiting
end

function BundleService.devCrates(player: Player): { BasePart }
	local out = {}
	for _, crate in active[player] or {} do
		table.insert(out, crate.part)
	end
	return out
end

function BundleService.start()
	-- Runs before the profile is saved, so crates returned here are never lost on leave.
	DataService.onBeforeRelease(returnAll)
	DataService.onSnapshot(function(player: Player)
		local held: { [string]: number } = table.clone(queued[player] or {})
		for _, crate in active[player] or {} do
			held[crate.material] = (held[crate.material] or 0) + 1
		end
		return held
	end)
	task.spawn(function()
		while true do
			task.wait(1)
			local timeout = BundleService.timeoutOverride or Bundles.TIMEOUT_SECONDS
			for player, list in active do
				for _, crate in table.clone(list) do
					if crate.carriedBy and crate.part.Parent then
						continue -- held crates never expire or get clamped
					end
					-- A truck bumping a crate must not launch it across the map.
					if crate.part.Parent then
						local v = crate.part.AssemblyLinearVelocity
						if v.Magnitude > Bundles.MAX_PUSH_SPEED then
							crate.part.AssemblyLinearVelocity = v.Unit * Bundles.MAX_PUSH_SPEED
						end
					end
					if not crate.part.Parent then
						-- destroyed some other way: give the item back
						returnToInventory(player, crate.material, 1)
						local i = table.find(list, crate)
						if i then
							table.remove(list, i)
						end
					elseif crate.part.Position.Y < Bundles.KILL_Y then
						returnToInventory(player, crate.material, 1)
						removeCrate(player, crate)
						NotifyService.send(
							player,
							"A bundle fell out of the world and was returned."
						)
					elseif os.clock() - crate.createdAt > timeout then
						returnToInventory(player, crate.material, 1)
						removeCrate(player, crate)
						NotifyService.send(
							player,
							"An unclaimed bundle was returned to your inventory."
						)
					end
				end
				-- Free slots let queued output out.
				local waiting = queued[player]
				if waiting then
					for materialId, qty in waiting do
						while qty > 0 and #list < Bundles.CAP do
							spawnCrate(player, materialId)
							qty -= 1
						end
						waiting[materialId] = if qty > 0 then qty else nil
					end
				end
			end
		end
	end)
end

return BundleService
