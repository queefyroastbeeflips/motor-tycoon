--!strict
-- TruckHelpService (docs/LAUNCH_SPECS.md L9, bible decision 13): "Flip truck" and "Bring my truck".
-- The client only asks (remote TruckHelp: "flip" | "recall"); the server checks ownership, distance, tilt, speed and
-- the cooldowns (Config/TruckHelp), then moves the truck with VehicleService.teleport so its trailer comes along and
-- the speed guard does not undo it. The load stays in the truck. Off unless Flags.truckHelp.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Flags = require(script.Parent.Parent.Flags)
local RateLimit = require(script.Parent.Parent.Util.RateLimit)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local TruckHelp = require(ReplicatedStorage.Shared.Config.TruckHelp)
local Regions = require(ReplicatedStorage.Shared.Config.Regions)
local Terrain = require(ReplicatedStorage.Shared.Config.Terrain)
local DataService = require(script.Parent.DataService)
local Ledger = require(script.Parent.Ledger)
local NotifyService = require(script.Parent.NotifyService)
local VehicleService = require(script.Parent.VehicleService)

local TruckHelpService = {}

local busy: { [Player]: boolean } = {}
local lastUse: { [Player]: { [string]: number } } = {}

local function rootOf(player: Player): BasePart?
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	return if root and root:IsA("BasePart") then root else nil
end

local function seatedIn(player: Player, model: Model): boolean
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local seat = humanoid and humanoid.SeatPart
	return seat ~= nil and seat:IsDescendantOf(model)
end

-- Ground height under a point, ignoring the player and their truck. nil when there is nothing below.
local function groundAt(point: Vector3, ignore: { Instance }): Vector3?
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = ignore
	local hit = Workspace:Raycast(point + Vector3.new(0, 60, 0), Vector3.new(0, -160, 0), params)
	return if hit then hit.Position else nil
end

local function flip(player: Player, vehicle: any): string
	local chassis: BasePart? = vehicle.model.PrimaryPart
	local root = rootOf(player)
	if not chassis or not root then
		return "No truck to flip."
	end
	if (root.Position - chassis.Position).Magnitude > TruckHelp.FLIP_RANGE then
		return "Walk up to your truck to flip it."
	end
	if not TruckHelp.isTipped(chassis.CFrame.UpVector.Y) then
		return "Your truck is the right way up."
	end
	if chassis.AssemblyLinearVelocity.Magnitude > TruckHelp.MAX_FLIP_SPEED then
		return "Wait for it to stop moving."
	end
	local look = chassis.CFrame.LookVector
	local x, z = TruckHelp.flatFacing(look.X, look.Z)
	local at = chassis.Position + Vector3.new(0, TruckHelp.LIFT, 0)
	VehicleService.teleport(player, CFrame.lookAt(at, at + Vector3.new(x, 0, z)))
	return "Flipped!"
end

local function recall(player: Player, vehicle: any): string
	local root = rootOf(player)
	if not root then
		return "Try again in a moment."
	end
	if seatedIn(player, vehicle.model) then
		return "You are already in your truck."
	end
	local fee = 0
	if Flags.enabled("recallFee") then
		local p = root.Position
		local scale = Workspace:GetAttribute("MudScale")
		local inMud = Terrain.inMud(p.X, p.Z, if typeof(scale) == "number" then scale else nil)
		if not TruckHelp.recallAllowed(Regions.at(p.X, p.Z) ~= nil, inMud) then
			return "Too wild out here. Walk to your truck, winch it, or fire a flare."
		end
		local chassis: BasePart? = vehicle.model.PrimaryPart
		fee = if chassis then TruckHelp.recallFee((chassis.Position - p).Magnitude) else 0
		if fee > 0 then
			local data = DataService.get(player)
			if not data or data.money < fee then
				return string.format("Calling your truck costs %d. Not enough cash.", fee)
			end
		end
		if fee > 0 or TruckHelp.WAIT_SECONDS > 0 then
			local start = root.Position
			NotifyService.send(
				player,
				string.format("Your truck is on its way (%d s). Stay put.", TruckHelp.WAIT_SECONDS)
			)
			task.wait(TruckHelp.WAIT_SECONDS)
			local after = rootOf(player)
			if
				not after
				or (after.Position - start).Magnitude > 6
				or VehicleService.get(player) ~= vehicle
			then
				return "You moved. The call was cancelled, no charge."
			end
		end
		if fee > 0 and not Ledger.sink(player, "recall", fee) then
			return string.format("Calling your truck costs %d. Not enough cash.", fee)
		end
	end
	local ignore: { Instance } = { vehicle.model }
	if player.Character then
		table.insert(ignore, player.Character)
	end
	if vehicle.trailer then
		table.insert(ignore, vehicle.trailer)
	end
	local look = root.CFrame.LookVector
	local x, z = TruckHelp.flatFacing(look.X, look.Z)
	local behind = root.Position - Vector3.new(x, 0, z) * TruckHelp.RECALL_BEHIND
	local ground = groundAt(behind, ignore)
	if not ground then
		return "No room here. Try open ground."
	end
	local at = ground + Vector3.new(0, TruckHelp.LIFT, 0)
	VehicleService.teleport(player, CFrame.lookAt(at, at + Vector3.new(x, 0, z)))
	return "Your truck is here."
end

function TruckHelpService.handle(player: Player, action: unknown)
	if not RateLimit.allow(player, "TruckHelp") then
		return
	end
	if action ~= "flip" and action ~= "recall" then
		return
	end
	local vehicle = VehicleService.get(player)
	if not vehicle then
		NotifyService.send(player, "Get a truck at the Starter Garage first.")
		return
	end
	local uses = lastUse[player]
	if not uses then
		uses = {}
		lastUse[player] = uses
	end
	local now = os.clock()
	if busy[player] then
		return
	end
	local left = TruckHelp.cooldownLeft(action, uses[action], now)
	if action == "recall" and Flags.enabled("recallFee") and uses.recall then
		left = math.max(0, math.ceil(uses.recall + TruckHelp.RECALL_COOLDOWN_FEE - now))
	end
	if left > 0 then
		NotifyService.send(player, string.format("Ready again in %d s.", left))
		return
	end
	busy[player] = true
	local ok, result = pcall(function(): string
		return if action == "flip" then flip(player, vehicle) else recall(player, vehicle)
	end)
	busy[player] = nil
	local message: string = if ok then result else "Something went wrong. Try again."
	if message == "Flipped!" or message == "Your truck is here." then
		uses[action] = now
	end
	NotifyService.send(player, message)
end

function TruckHelpService.start()
	if not Flags.enabled("truckHelp") then
		return
	end
	ReplicatedStorage:SetAttribute("TruckHelpActive", true)
	Remotes.get("TruckHelp").OnServerEvent:Connect(function(player: Player, action: unknown)
		TruckHelpService.handle(player, action)
	end)
	Players.PlayerRemoving:Connect(function(player: Player)
		lastUse[player] = nil
		busy[player] = nil
	end)
end

return TruckHelpService
