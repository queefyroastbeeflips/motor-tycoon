--!strict
-- Rescue (map lane, Q25): a way out of Slag Gorge. The gorge is 80 studs deep with no ramp, so anything that ends up on
-- its floor (a walker or a truck, with cargo) is put back on the road beside the bridge after 3 seconds.
-- The Crusher Quarry pit is not a trap: the haul road runs from the rim to the floor and is walkable and drivable,
-- so it is deliberately not rescued (planned quarry activities want people down there).
-- Truck moves go through VehicleService.teleport, so the speed guard does not undo them and cargo is untouched.
-- Studio: ServerStorage.DevRescueTest:Fire(player, "walk" | "drive") drops you or a fresh pickup into the gorge.

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ServerStorage = game:GetService("ServerStorage")

local NotifyService = require(script.Parent.Parent.Services.NotifyService)
local VehicleService = require(script.Parent.Parent.Services.VehicleService)

local Rescue = {}

local MIN_X, MAX_X, MIN_Z, MAX_Z = 1470, 1530, -300, 1100
local DEEP_Y = -6 -- below this inside the cut counts as "in the gorge"
local SECONDS = 3

-- Safe spots on the road at each end of the bridge, facing away from the gorge.
local WEST = CFrame.lookAt(Vector3.new(1395, 4, 397), Vector3.new(1295, 4, 390))
local EAST = CFrame.lookAt(Vector3.new(1610, 4, 394), Vector3.new(1710, 4, 405))

local function inGorge(position: Vector3): boolean
	return position.X >= MIN_X
		and position.X <= MAX_X
		and position.Z >= MIN_Z
		and position.Z <= MAX_Z
		and position.Y < DEEP_Y
end

local function spotFor(position: Vector3): CFrame
	return if position.X < (MIN_X + MAX_X) / 2 then WEST else EAST
end

local timers: { [Player]: number } = {}

local function check(player: Player)
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local vehicle = VehicleService.get(player)
	local trouble = false
	if root and root:IsA("BasePart") and inGorge(root.Position) then
		trouble = true
	end
	if vehicle and inGorge(vehicle.seat.Position) then
		trouble = true
	end
	if not trouble then
		timers[player] = nil
		return
	end
	local seconds = (timers[player] or 0) + 1
	timers[player] = seconds
	if seconds < SECONDS then
		return
	end
	timers[player] = nil

	if vehicle and inGorge(vehicle.seat.Position) then
		VehicleService.teleport(player, spotFor(vehicle.seat.Position))
	end
	if character and root and root:IsA("BasePart") and inGorge(root.Position) then
		local humanoid = character:FindFirstChildOfClass("Humanoid")
		if not (humanoid and humanoid.SeatPart) then
			pcall(function() -- C118
				require(script.Parent.Parent.Services.MoveGuardService).grace(player)
			end)
			character:PivotTo(spotFor(root.Position) * CFrame.new(8, 3, 0))
		end
	end
	NotifyService.send(player, "Back on the road. Mind the edge.")
end

function Rescue.build(_map: Instance)
	task.spawn(function()
		while true do
			task.wait(1)
			for _, player in Players:GetPlayers() do
				local ok, err = pcall(check, player)
				if not ok then
					warn("[Rescue] " .. tostring(err))
				end
			end
		end
	end)
	Players.PlayerRemoving:Connect(function(player)
		timers[player] = nil
	end)

	if RunService:IsStudio() then
		local hook = Instance.new("BindableEvent")
		hook.Name = "DevRescueTest"
		hook.Parent = ServerStorage
		hook.Event:Connect(function(player: Player, kind: unknown)
			if kind == "walk" and player.Character then
				player.Character:PivotTo(CFrame.new(1500, -60, 200))
			elseif kind == "drive" then
				VehicleService.spawnPickup(player, CFrame.new(1500, -70, 300))
			end
			print("[Rescue] test " .. tostring(kind) .. " started")
		end)
	end
end

return Rescue
