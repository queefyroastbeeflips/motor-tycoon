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
local NotifyService = require(script.Parent.NotifyService)
local VehicleService = require(script.Parent.VehicleService)

local TruckHelpService = {}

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

-- Test where the full truck or trailer would land, including the offset from its model pivot.
local function fits(model: Model, target: CFrame, params: OverlapParams): boolean
	local bounds, size = model:GetBoundingBox()
	local posed = target * model:GetPivot():ToObjectSpace(bounds)
	for _, part in Workspace:GetPartBoundsInBox(posed, size, params) do
		local ancestor = part:FindFirstAncestorOfClass("Model")
		if part.CanCollide or (ancestor and ancestor:FindFirstChildOfClass("Humanoid")) then
			return false
		end
	end
	return true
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

local function recall(player: Player, vehicle: VehicleService.Vehicle): string
	local root = rootOf(player)
	if not root then
		return "Try again in a moment."
	end
	if seatedIn(player, vehicle.model) then
		return "You are already in your truck."
	end
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if humanoid and humanoid.FloorMaterial == Enum.Material.Air then
		return "Stand on open ground to bring your truck."
	end
	local ignore: { Instance } = { vehicle.model }
	local trailer: Model? = if vehicle.hitched then vehicle.trailer else nil
	if trailer then
		table.insert(ignore, trailer)
	end
	local overlap = OverlapParams.new()
	overlap.FilterType = Enum.RaycastFilterType.Exclude
	overlap.FilterDescendantsInstances = ignore
	local ray = RaycastParams.new()
	ray.FilterType = Enum.RaycastFilterType.Exclude
	ray.RespectCanCollide = true
	local groundIgnore = table.clone(ignore)
	if character then
		table.insert(groundIgnore, character)
	end
	ray.FilterDescendantsInstances = groundIgnore
	local look = root.CFrame.LookVector
	local x, z = TruckHelp.flatFacing(look.X, look.Z)
	local facing = Vector3.new(x, 0, z)
	local side = Vector3.new(-z, 0, x)
	for _, direction in { -facing, side, -side, facing } do
		local point = root.Position + direction * TruckHelp.RECALL_DISTANCE
		local ground = Workspace:Raycast(point + Vector3.new(0, 12, 0), Vector3.new(0, -28, 0), ray)
		if
			not ground
			or not TruckHelp.isRecallGround(ground.Position.Y - root.Position.Y, ground.Normal.Y)
		then
			continue
		end
		local at = ground.Position + Vector3.new(0, TruckHelp.LIFT, 0)
		-- Face back toward the player so a hitched trailer lands farther away, never through them.
		local target = CFrame.lookAt(at, at - direction)
		if not fits(vehicle.model, target, overlap) then
			continue
		end
		if trailer then
			local trailerTarget = VehicleService.hitchedTrailerPivot(target)
			local support = Workspace:Raycast(
				Vector3.new(trailerTarget.X, ground.Position.Y + 12, trailerTarget.Z),
				Vector3.new(0, -28, 0),
				ray
			)
			if
				not support
				or not TruckHelp.isRecallGround(
					support.Position.Y - ground.Position.Y,
					support.Normal.Y
				)
				or not fits(trailer, trailerTarget, overlap)
			then
				continue
			end
		end
		if VehicleService.teleport(player, target) then
			return "Your truck is here."
		end
	end
	return "No room here. Try open ground."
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
	local towLoad = vehicle.model:GetAttribute("TowLoad")
	if typeof(towLoad) == "number" and towLoad > 0 then
		NotifyService.send(player, "Unhook the wreck before moving the truck.")
		return
	end
	if vehicle.model:GetAttribute("Winching") == true then
		NotifyService.send(player, "Release the winch before moving the truck.")
		return
	end
	local uses = lastUse[player]
	if not uses then
		uses = {}
		lastUse[player] = uses
	end
	local now = os.clock()
	local left = TruckHelp.cooldownLeft(action, uses[action], now)
	if left > 0 then
		NotifyService.send(player, string.format("Ready again in %d s.", left))
		return
	end
	local message = if action == "flip" then flip(player, vehicle) else recall(player, vehicle)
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
	end)
end

return TruckHelpService
