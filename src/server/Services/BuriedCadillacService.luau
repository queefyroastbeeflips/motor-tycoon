--!strict
-- BuriedCadillacService (planner S1, secret 1). A pink tailfin sticks out of one mud flat. Which flat and
-- where inside it comes from a weekly seed, so it moves each week and is the same on every server.
-- Rain or storm hides the tailfin and its prompt. Anyone can dig (5 hold-E steps, per player). The first
-- dig for each player gives Codex entry "BuriedCadillac" (+$150) and unlocks the Cadillac Pink paint;
-- digging again later only gives a little scrap. Owners of the Metal Detector get a HUD ping (player
-- attribute DetectorPing: faint / strong / very strong) within 60 studs, even while rain hides the fin.

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ServerStorage = game:GetService("ServerStorage")
local Workspace = game:GetService("Workspace")

local Terrain = require(game.ReplicatedStorage.Shared.Config.Terrain)
local DataService = require(script.Parent.DataService)
local RateLimit = require(script.Parent.Parent.Util.RateLimit)
local NotifyService = require(script.Parent.NotifyService)
local CodexService = require(script.Parent.CodexService)
local BadgeAwardService = require(script.Parent.BadgeAwardService)
local WeatherService = require(script.Parent.WeatherService)

local BuriedCadillacService = {}

local DIG_STEPS = 5
local DIG_RANGE = 12
local DETECT_RANGE = 60
local REPEAT_SCRAP = 6 -- MixedScrap for digging it again after the first find

local fin: Part? = nil
local prompt: ProximityPrompt? = nil
local progress: { [Player]: number } = {}

-- Weekly position inside one of the mud patches (pure, seeded by the week number).
function BuriedCadillacService.positionForWeek(week: number): Vector3
	local rng = Random.new(week * 7919 + 17)
	local patch = Terrain.mudPatches[rng:NextInteger(1, #Terrain.mudPatches)]
	local x = patch.x + (rng:NextNumber() - 0.5) * patch.width * 0.6
	local z = patch.z + (rng:NextNumber() - 0.5) * patch.depth * 0.6
	return Vector3.new(x, 0, z)
end

local function currentWeek(): number
	return math.floor(os.time() / (7 * 86400))
end

function BuriedCadillacService.position(): Vector3?
	return if fin then fin.Position else nil
end

local function setHidden(hidden: boolean)
	if not fin or not prompt then
		return
	end
	fin.Transparency = if hidden then 1 else 0
	prompt.Enabled = not hidden
end

local function finishDig(player: Player)
	local data = DataService.get(player)
	if not data then
		return
	end
	BadgeAwardService.award(player, "grave_digger")
	if CodexService.discover(player, "BuriedCadillac") then
		NotifyService.send(
			player,
			"You dug up a buried tailfin classic! Tailfin Pink paint unlocked."
		)
	else
		data.inventory.MixedScrap = (data.inventory.MixedScrap or 0) + REPEAT_SCRAP
		DataService.markDirty(player)
		NotifyService.send(
			player,
			string.format("Just rusty bits this time (+%d Mixed Scrap)", REPEAT_SCRAP)
		)
	end
end

-- One dig step. Returns the player's new step count (0 after finishing) or nil when refused.
function BuriedCadillacService.dig(player: Player): number?
	if not fin or not prompt or not prompt.Enabled then
		return nil
	end
	local root = player.Character
		and player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not root or (root.Position - fin.Position).Magnitude > DIG_RANGE then
		return nil
	end
	local n = (progress[player] or 0) + 1
	if n >= DIG_STEPS then
		progress[player] = nil
		finishDig(player)
		return 0
	end
	progress[player] = n
	NotifyService.send(player, string.format("Digging... %d / %d", n, DIG_STEPS))
	return n
end

local function build(pos: Vector3)
	if fin then
		fin:Destroy()
	end
	local part = Instance.new("WedgePart")
	part.Name = "BuriedTailfin"
	part.Anchored = true
	part.CanCollide = false
	part.Color = Color3.fromRGB(240, 150, 180)
	part.Material = Enum.Material.SmoothPlastic
	part.Size = Vector3.new(0.4, 2.2, 3)
	part.CFrame = CFrame.new(pos + Vector3.new(0, 0.9, 0)) * CFrame.Angles(0, math.rad(30), 0)
	part.Parent = Workspace
	local p = Instance.new("ProximityPrompt")
	p.ActionText = "Dig"
	p.ObjectText = "Something shiny"
	p.HoldDuration = 1
	p.MaxActivationDistance = 10
	p.RequiresLineOfSight = false
	p.Parent = part
	RateLimit.connectPrompt(p, "BuriedCadillacService.p", function(player: Player)
		BuriedCadillacService.dig(player)
	end)
	fin = part :: any
	prompt = p
end

local function detectorLabel(dist: number): string
	if dist <= 15 then
		return "very strong"
	elseif dist <= 35 then
		return "strong"
	elseif dist <= DETECT_RANGE then
		return "faint"
	end
	return ""
end

function BuriedCadillacService.start()
	local week = currentWeek()
	build(BuriedCadillacService.positionForWeek(week))
	Players.PlayerRemoving:Connect(function(player: Player)
		progress[player] = nil
	end)

	if RunService:IsStudio() then
		-- DevCadillac(player, action): "teleport" (next to the fin) | "dig" (one real dig step) |
		-- "detector" (grant the Metal Detector) | "info" | "reset" (clear the find).
		local dev = Instance.new("BindableEvent")
		dev.Name = "DevCadillac"
		dev.Parent = ServerStorage
		dev.Event:Connect(function(player: Player, action: string)
			local data = DataService.get(player)
			if action == "teleport" and fin and player.Character then
				pcall(function() -- C78: tell the move guard this is a server move
					require(script.Parent.MoveGuardService).graceChar(player.Character)
				end)
				player.Character:PivotTo(CFrame.new(fin.Position + Vector3.new(0, 3, 6)))
			elseif action == "dig" then
				print("[DevCadillac] dig ->", BuriedCadillacService.dig(player))
			elseif action == "detector" and data then
				data.unlocks["owned_MetalDetector"] = true
			elseif action == "reset" and data then
				data.discoveries["codex_BuriedCadillac"] = nil
				progress[player] = nil
			end
			print(
				"[DevCadillac]",
				action,
				"pos",
				fin and fin.Position,
				"hidden",
				prompt and not prompt.Enabled,
				"found",
				data and data.discoveries["codex_BuriedCadillac"],
				"steps",
				progress[player],
				"ping",
				player:GetAttribute("DetectorPing")
			)
		end)
	end

	task.spawn(function()
		while true do
			task.wait(1)
			-- New week: the fin moves.
			local now = currentWeek()
			if now ~= week then
				week = now
				build(BuriedCadillacService.positionForWeek(week))
				table.clear(progress)
			end
			local w = WeatherService.get()
			setHidden(w == "Rain" or w == "Storm")
			-- Detector pings.
			for _, player in Players:GetPlayers() do
				local data = DataService.get(player)
				local label = ""
				if data and data.unlocks["owned_MetalDetector"] and fin then
					local root = player.Character
						and player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
					if root then
						label = detectorLabel((root.Position - fin.Position).Magnitude)
					end
				end
				if player:GetAttribute("DetectorPing") ~= label then
					player:SetAttribute("DetectorPing", label)
				end
			end
		end
	end)
end

return BuriedCadillacService
