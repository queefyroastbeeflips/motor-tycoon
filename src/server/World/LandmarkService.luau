--!strict
-- LandmarkService (map lane M5, PLANNER item Z): discovery of the nine landmarks by walking or driving close.
-- Server side only. Within Landmarks.DISCOVER_RADIUS of a landmark (flat distance) the player discovers it once per
-- profile through the Codex (Places group): the Codex pays the first-visit bonus, shows the toast and saves
-- discoveries["codex_<id>"], and pays the group milestone when all nine are found. This service only watches
-- distance and keeps the player attribute LandmarksFound (read by the client HUD line "Explored n/9").
-- Studio only: DevLandmarks:Fire(player, index) teleports next to landmark `index`, DevLandmarkReset:Fire(player)
-- clears a player's landmark discoveries so the payout can be tested again.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local ServerStorage = game:GetService("ServerStorage")

local Codex = require(ReplicatedStorage.Shared.Config.Codex)
local LandmarkConfig = require(ReplicatedStorage.Shared.Config.Landmarks)
local CodexService = require(script.Parent.Parent.Services.CodexService)
local DataService = require(script.Parent.Parent.Services.DataService)

local LandmarkService = {}

local started = false

local function rootOf(player: Player): BasePart?
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if root and root:IsA("BasePart") then
		return root
	end
	return nil
end

local function update(player: Player)
	local data = DataService.get(player)
	if not data then
		return
	end
	local root = rootOf(player)
	local found = 0
	for _, landmark in LandmarkConfig.list do
		if data.discoveries[Codex.discoveryKey(landmark.id)] then
			found += 1
		elseif root then
			local dx = root.Position.X - landmark.position.X
			local dz = root.Position.Z - landmark.position.Z
			if math.sqrt(dx * dx + dz * dz) <= LandmarkConfig.DISCOVER_RADIUS then
				if CodexService.discover(player, landmark.id) then
					found += 1
				end
			end
		end
	end
	if player:GetAttribute("LandmarksFound") ~= found then
		player:SetAttribute("LandmarksFound", found)
	end
end

local function makeStudioHooks()
	if not RunService:IsStudio() then
		return
	end
	local teleport = Instance.new("BindableEvent")
	teleport.Name = "DevLandmarks"
	teleport.Parent = ServerStorage
	teleport.Event:Connect(function(player: Player, index: number?)
		local landmark = LandmarkConfig.list[index or 1]
		local root = rootOf(player)
		if landmark and root then
			root.CFrame = CFrame.new(landmark.position.X, 10, landmark.position.Z - 14)
			print(
				string.format(
					"[Landmarks] teleported to %s (%s) at (%.0f, %.0f)",
					landmark.displayName,
					landmark.id,
					landmark.position.X,
					landmark.position.Z
				)
			)
		else
			warn("[Landmarks] DevLandmarks needs a player with a character and an index 1 to 9")
		end
	end)

	local reset = Instance.new("BindableEvent")
	reset.Name = "DevLandmarkReset"
	reset.Parent = ServerStorage
	reset.Event:Connect(function(player: Player)
		local data = DataService.get(player)
		if not data then
			return
		end
		for _, landmark in LandmarkConfig.list do
			data.discoveries[Codex.discoveryKey(landmark.id)] = nil
		end
		-- The places milestone is paid once; clearing it lets a second test pay it again.
		for _, group in Codex.GROUPS do
			if group.key == "places" then
				data.discoveries[group.milestoneKey] = nil
			end
		end
		DataService.markDirty(player)
		CodexService.pushState(player)
		player:SetAttribute("LandmarksFound", 0)
		print("[Landmarks] discoveries cleared for " .. player.Name)
	end)
end

function LandmarkService.start()
	if started then
		return
	end
	started = true
	makeStudioHooks()
	task.spawn(function()
		while true do
			task.wait(1)
			for _, player in Players:GetPlayers() do
				local ok, err = pcall(update, player)
				if not ok then
					warn("[Landmarks] update failed: " .. tostring(err))
				end
			end
		end
	end)
end

return LandmarkService
