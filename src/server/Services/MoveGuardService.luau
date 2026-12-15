--!strict
-- MoveGuardService (C78, flag moveGuard, LOG ONLY): samples each player's position once a second and writes a warn line
-- when the pure rules in Config/MoveGuard see a speed or teleport pattern. It never moves, kicks or punishes anyone.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Flags = require(script.Parent.Parent.Flags)
local MoveGuard = require(ReplicatedStorage.Shared.Config.MoveGuard)

local MoveGuardService = {}

local states: { [Player]: MoveGuard.State } = {}
MoveGuardService.log = {} :: { { userId: number, reason: string, at: number } }

function MoveGuardService.stateOf(player: Player): MoveGuard.State
	local s = states[player]
	if not s then
		s = MoveGuard.new()
		states[player] = s
	end
	return s
end

-- Call after the server moves a player on purpose (spawn, recall, travel) so it is not logged.
function MoveGuardService.grace(player: Player)
	MoveGuard.grace(MoveGuardService.stateOf(player), os.clock())
end

-- One sample. Returns the reason that was logged, if any.
-- C78 follow-up: callers that move a character on the server (spawn, travel, rescue) call this just before the move.
function MoveGuardService.graceChar(character: Instance?)
	local player = if character then Players:GetPlayerFromCharacter(character :: Model) else nil
	if player then
		MoveGuardService.grace(player)
	end
end

function MoveGuardService.step(player: Player, x: number, z: number, now: number): string?
	if not Flags.enabled("moveGuard") then
		return nil
	end
	local reason = MoveGuard.sample(MoveGuardService.stateOf(player), x, z, now)
	if reason then
		warn(string.format("[MoveGuard] %s (%d): %s", player.Name, player.UserId, reason))
		table.insert(
			MoveGuardService.log,
			{ userId = player.UserId, reason = reason, at = os.time() }
		)
		if #MoveGuardService.log > 200 then
			table.remove(MoveGuardService.log, 1)
		end
	end
	return reason
end

function MoveGuardService.start()
	if not Flags.enabled("moveGuard") then
		return
	end
	Players.PlayerRemoving:Connect(function(player: Player)
		states[player] = nil
	end)
	Players.PlayerAdded:Connect(function(player: Player)
		player.CharacterAdded:Connect(function()
			MoveGuardService.grace(player) -- respawn is a server move
		end)
	end)
	task.spawn(function()
		while true do
			task.wait(MoveGuard.SAMPLE_SECONDS)
			for _, player in Players:GetPlayers() do
				local char = player.Character
				local root = char and char:FindFirstChild("HumanoidRootPart")
				if root and root:IsA("BasePart") then
					MoveGuardService.step(player, root.Position.X, root.Position.Z, os.clock())
				end
			end
		end
	end)
end

return MoveGuardService
