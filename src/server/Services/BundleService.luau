--!strict
-- BundleService: pressed bundles from placed machines drop as physical crates in the owner's yard.
-- Pick one up by hand (E, goes to your inventory if you can carry it) or load it into your truck (F).
-- Cap 6 uncollected per player, extra output queues. Unclaimed crates return to the inventory after
-- 10 minutes, when the owner leaves, or if they fall out of the world, so nothing is ever lost.
-- Crates are server-owned (network owner nil) and only the owner can use them.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Bundles = require(ReplicatedStorage.Shared.Config.Bundles)
local Materials = require(ReplicatedStorage.Shared.Config.Materials)
local DataService = require(script.Parent.DataService)
local RateLimit = require(script.Parent.Parent.Util.RateLimit)
local NotifyService = require(script.Parent.NotifyService)
local CargoService = require(script.Parent.CargoService)

local BundleService = {}

type Crate = { part: BasePart, material: string, createdAt: number }

local active: { [Player]: { Crate } } = {}
local queued: { [Player]: { [string]: number } } = {}

-- Studio dev hook can shorten the timeout to test expiry.
BundleService.timeoutOverride = nil :: number?

local function returnToInventory(player: Player, materialId: string, qty: number)
	local data = DataService.get(player)
	if data and qty > 0 then
		data.inventory[materialId] = (data.inventory[materialId] or 0) + qty
		DataService.markDirty(player)
	end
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

-- Hand carry: moves the crate into the inventory when the player can carry its weight.
function BundleService.carry(player: Player, part: Instance): boolean
	local crate = findCrate(player, part)
	local data = DataService.get(player)
	if not crate or not data then
		return false -- not this player's crate
	end
	if not nearEnough(player, crate) then
		return false
	end
	local weight = Materials[crate.material].weight
	if CargoService.carriedWeight(data) + weight > CargoService.carryLimit(player) then
		NotifyService.send(player, "Too heavy to carry. Load it into your pickup (F).")
		return false
	end
	data.inventory[crate.material] = (data.inventory[crate.material] or 0) + 1
	DataService.markDirty(player)
	removeCrate(player, crate)
	NotifyService.send(player, "Picked up " .. Materials[crate.material].displayName)
	return true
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
	task.spawn(function()
		while true do
			task.wait(1)
			local timeout = BundleService.timeoutOverride or Bundles.TIMEOUT_SECONDS
			for player, list in active do
				for _, crate in table.clone(list) do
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
