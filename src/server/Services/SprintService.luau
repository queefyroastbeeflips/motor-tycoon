--!strict
-- SprintService (BUILD_QUEUE_V2 V2-13): the client only says whether the sprint button is down. The server keeps
-- stamina and sets the speed, so pressing faster or longer gains nothing. No sprint in a seat or with hands full.
-- Off unless Flags.sprint.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Movement = require(ReplicatedStorage.Shared.Config.Movement)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local Flags = require(script.Parent.Parent.Flags)
local RateLimit = require(script.Parent.Parent.Util.RateLimit)
local Stride = require(script.Parent.Parent.Util.Stride)
local BundleService = require(script.Parent.BundleService)

local SprintService = {}

local TICK = 0.1
local MOVING = 2 -- studs per second along the ground

local wanting: { [Player]: boolean } = {}
local states: { [Player]: Movement.State } = {}

function SprintService.want(player: Player, down: unknown)
	-- Letting go is always accepted: a dropped release would leave the player running.
	if down ~= true then
		wanting[player] = nil
		return
	end
	if RateLimit.allow(player, "Sprint") then
		wanting[player] = true
	end
end

function SprintService.step(player: Player, seconds: number)
	local state = states[player]
	if not state then
		state = Movement.new()
		states[player] = state
	end
	-- Left Shift is also Roblox's shift lock key (Q40): while sprint is on, Shift only sprints.
	player.DevEnableMouseLock = not Flags.enabled("sprint")
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	local allowed = false
	local moving = false
	if humanoid and root then
		allowed = Flags.enabled("sprint")
			and humanoid.Health > 0
			and not humanoid.SeatPart
			and not BundleService.carried(player)
			and player:GetAttribute("CarryingPart") == nil
		local velocity = root.AssemblyLinearVelocity
		moving = velocity.X * velocity.X + velocity.Z * velocity.Z > MOVING * MOVING
	end
	local sprinting = Movement.step(state, seconds, wanting[player] == true, allowed, moving)
	if humanoid then
		if sprinting then
			Stride.start(humanoid, Movement.SPRINT_MULT)
		else
			Stride.stop(humanoid)
		end
	end
	local shown = math.floor(state.stamina + 0.5)
	if player:GetAttribute("Stamina") ~= shown then
		player:SetAttribute("Stamina", shown)
	end
end

function SprintService.start()
	Remotes.get("Sprint").OnServerEvent:Connect(function(player: Player, down: unknown)
		SprintService.want(player, down)
	end)
	Players.PlayerRemoving:Connect(function(player: Player)
		wanting[player] = nil
		states[player] = nil
	end)
	task.spawn(function()
		local on = false
		while true do
			local seconds = task.wait(TICK)
			local enabled = Flags.enabled("sprint")
			-- One more pass after switching off puts everyone back to walking speed.
			if enabled or on then
				for _, player in Players:GetPlayers() do
					SprintService.step(player, seconds)
				end
			end
			if enabled ~= on then
				on = enabled
				ReplicatedStorage:SetAttribute("SprintActive", if on then true else nil)
			end
		end
	end)
end

return SprintService
