--!strict
-- GhostCarService (planner S1, secret 3). On a stormy night a flickering, see-through sedan drives a
-- loop along the west highway at a bit under walking speed. Anyone who stays within FOLLOW_RANGE for at
-- least FOLLOW_SHARE of the drive is a follower. If anyone followed, the car vanishes at the end and a
-- Ghost Wreck (always 1 Spectral Chrome, Codex-only) appears there: one per server per stormy night,
-- removed at dawn. If nobody followed, the car comes back after a pause while the storm lasts.

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ServerStorage = game:GetService("ServerStorage")
local Workspace = game:GetService("Workspace")

local WeatherService = require(script.Parent.WeatherService)
local WorldService = require(script.Parent.WorldService)
local NightWreckService = require(script.Parent.NightWreckService)
local NotifyService = require(script.Parent.NotifyService)

local GhostCarService = {}

local SPEED = 13 -- studs per second (walk speed is 16)
local FOLLOW_RANGE = 45
local FOLLOW_SHARE = 0.6
local RETRY_SECONDS = 60
-- West highway loop (y = 0 ground). Ends in open ground west of town, well away from the player yards
-- (first yard origin is about (-130, -160); the old end point at (-110, -120) put the wreck in a yard).
local ROUTE = {
	Vector3.new(-60, 0, 140),
	Vector3.new(-140, 0, 90),
	Vector3.new(-175, 0, 20),
	Vector3.new(-195, 0, -40),
}

local car: Model? = nil
local ghostWreck: Model? = nil
local revealedTonight = false
local driving = false

local function buildCar(): Model
	local model = Instance.new("Model")
	model.Name = "GhostCar"
	local body = Instance.new("Part")
	body.Name = "Body"
	body.Anchored = true
	body.CanCollide = false
	body.CanQuery = false
	body.Material = Enum.Material.ForceField
	body.Color = Color3.fromRGB(170, 220, 255)
	body.Size = Vector3.new(5, 2.5, 10)
	body.Parent = model
	local cabin = Instance.new("Part")
	cabin.Name = "Cabin"
	cabin.Anchored = true
	cabin.CanCollide = false
	cabin.CanQuery = false
	cabin.Material = Enum.Material.ForceField
	cabin.Color = Color3.fromRGB(170, 220, 255)
	cabin.Size = Vector3.new(4.5, 2, 5)
	cabin.Parent = model
	local light = Instance.new("PointLight")
	light.Color = Color3.fromRGB(170, 220, 255)
	light.Range = 25
	light.Brightness = 2
	light.Parent = body
	model.PrimaryPart = body
	model.Parent = Workspace
	return model
end

local function place(model: Model, pos: Vector3, facing: Vector3)
	local body = model:FindFirstChild("Body") :: BasePart
	local cabin = model:FindFirstChild("Cabin") :: BasePart
	local cf = CFrame.lookAt(pos + Vector3.new(0, 1.6, 0), pos + Vector3.new(0, 1.6, 0) + facing)
	body.CFrame = cf
	cabin.CFrame = cf * CFrame.new(0, 2.2, 0.5)
end

local function revealAt(pos: Vector3, followers: { Player })
	revealedTonight = true
	local folder = Workspace:FindFirstChild("WestfieldStarterField") or Workspace
	local model = WorldService.spawnSalvage("GhostWreck", pos, folder)
	local body = model.PrimaryPart
	if body then
		body.Material = Enum.Material.Glass
		body.Transparency = 0.35
		local light = Instance.new("PointLight")
		light.Color = Color3.fromRGB(170, 220, 255)
		light.Range = 30
		light.Brightness = 2
		light.Parent = body
	end
	model:SetAttribute("Ghost", true)
	ghostWreck = model
	for _, p in followers do
		NotifyService.send(p, "The ghost car vanished... and left something behind.")
	end
end

-- One drive along ROUTE. Returns the players who followed.
function GhostCarService.drive(): { Player }
	if driving then
		return {}
	end
	driving = true
	local model = buildCar()
	car = model
	local ticks: { [Player]: number } = {}
	local total = 0
	local step = 0.2
	for i = 1, #ROUTE - 1 do
		local a, b = ROUTE[i], ROUTE[i + 1]
		local dir = (b - a).Unit
		local seconds = (b - a).Magnitude / SPEED
		local t = 0
		while t < seconds do
			t += task.wait(step)
			local pos = a:Lerp(b, math.min(1, t / seconds))
			if not model.Parent then
				break
			end
			place(model, pos, dir)
			-- Flicker.
			local flick = if math.random() < 0.15 then 0.85 else 0.3
			for _, part in model:GetChildren() do
				if part:IsA("BasePart") then
					part.Transparency = flick
				end
			end
			total += 1
			for _, p in Players:GetPlayers() do
				local root = p.Character
					and p.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
				if root and (root.Position - pos).Magnitude <= FOLLOW_RANGE then
					ticks[p] = (ticks[p] or 0) + 1
				end
			end
		end
	end
	model:Destroy()
	car = nil
	driving = false
	local followers = {}
	for p, n in ticks do
		if p.Parent == Players and n >= total * FOLLOW_SHARE then
			table.insert(followers, p)
		end
	end
	return followers
end

local function conditionsMet(): boolean
	return WeatherService.get() == "Storm" and NightWreckService.isNight()
end

local function runOnce(force: boolean)
	if revealedTonight and not force then
		return
	end
	local followers = GhostCarService.drive()
	if #followers > 0 then
		revealAt(ROUTE[#ROUTE] + Vector3.new(-12, 0, 0), followers)
	end
	print("[GhostCar] drive done, followers:", #followers)
end

function GhostCarService.start()
	if RunService:IsStudio() then
		-- DevGhost(action): "run" (drive now, ignoring weather/time) | "info" | "reset" (clear tonight).
		local dev = Instance.new("BindableEvent")
		dev.Name = "DevGhost"
		dev.Parent = ServerStorage
		dev.Event:Connect(function(action: string)
			if action == "run" then
				task.spawn(runOnce, true)
			elseif action == "reset" then
				revealedTonight = false
				if ghostWreck then
					ghostWreck:Destroy()
					ghostWreck = nil
				end
			end
			print(
				"[DevGhost]",
				action,
				"driving",
				driving,
				"car",
				car and car:GetPivot().Position,
				"revealed",
				revealedTonight,
				"wreck",
				ghostWreck and ghostWreck:GetPivot().Position
			)
		end)
	end
	task.spawn(function()
		local lastTry = -math.huge
		local wasNight = NightWreckService.isNight()
		while true do
			task.wait(2)
			local night = NightWreckService.isNight()
			if wasNight and not night then
				-- Dawn: the ghost wreck fades and the next stormy night can reveal a new one.
				revealedTonight = false
				if ghostWreck then
					ghostWreck:Destroy()
					ghostWreck = nil
				end
			end
			wasNight = night
			if not night then
				continue
			elseif conditionsMet() and not driving and not revealedTonight then
				if os.clock() - lastTry >= RETRY_SECONDS then
					lastTry = os.clock()
					task.spawn(runOnce, false)
				end
			end
		end
	end)
end

function GhostCarService.route(): { Vector3 }
	return ROUTE
end

return GhostCarService
