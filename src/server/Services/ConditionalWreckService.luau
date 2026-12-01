--!strict
-- ConditionalWreckService: rare wrecks that only exist under a condition, plus the 1-in-100 "Sinister
-- grade" roll shared with night wrecks.
--   * Storm Wreck: one appears while the weather is Rain or Storm, removed when it clears.
--   * Sinister: a Night or Storm Wreck can roll Sinister (red glow). Codex entry plus a big one-time payout
--     on the final dismantle step (paid in SalvageService). The roll uses a per-day seed so server hopping
--     does not re-roll it, and a hard cap limits live conditional wrecks.
-- Spec: docs/PLANNER.md item R. Odds and payouts are test values.

local RunService = game:GetService("RunService")
local ServerStorage = game:GetService("ServerStorage")
local Workspace = game:GetService("Workspace")

local WeatherService = require(script.Parent.WeatherService)
local WorldService = require(script.Parent.WorldService)

local ConditionalWreckService = {}

ConditionalWreckService.SINISTER_CHANCE = 0.01
ConditionalWreckService.SINISTER_PAYOUT = 1500
local MAX_LIVE = 2 -- Night + Storm wrecks alive at the same time
-- Kept out of the yard rows (z -96 to -240 with expansions): 250 degrees would land inside slot 2.
local SPOT_ANGLES = { 50, 130, 190, 320, 350 }
local RADIUS = 105

-- Studio-only: DevSinister sets this so the next conditional wreck is Sinister.
ConditionalWreckService.devForceSinister = false

local live: { Model } = {}
local stormWreck: Model? = nil

local function daySeed(): number
	return math.floor(os.time() / 86400)
end

function ConditionalWreckService.liveCount(): number
	for i = #live, 1, -1 do
		if not live[i].Parent then
			table.remove(live, i)
		end
	end
	return #live
end

-- True when a new conditional wreck may spawn (cap not reached).
function ConditionalWreckService.canSpawn(): boolean
	return ConditionalWreckService.liveCount() < MAX_LIVE
end

-- Registers a conditional wreck and rolls its Sinister grade. `salt` separates kinds and spawn counters.
function ConditionalWreckService.register(model: Model, salt: number)
	table.insert(live, model)
	local roll = Random.new(daySeed() * 131 + salt):NextNumber()
	local sinister = ConditionalWreckService.devForceSinister
		or roll < ConditionalWreckService.SINISTER_CHANCE
	ConditionalWreckService.devForceSinister = false
	if not sinister then
		return
	end
	model:SetAttribute("Sinister", true)
	local body = model.PrimaryPart
	if body then
		local light = Instance.new("PointLight")
		light.Color = Color3.fromRGB(255, 30, 30)
		light.Range = 40
		light.Brightness = 3
		light.Parent = body
		for _, side in { -1, 1 } do
			local trim = Instance.new("Part")
			trim.Name = "SinisterTrim"
			trim.Anchored = true
			trim.CanCollide = false
			trim.Material = Enum.Material.Neon
			trim.Color = Color3.fromRGB(255, 20, 20)
			trim.Size = Vector3.new(0.4, 0.5, body.Size.Z)
			trim.Position = body.Position + Vector3.new(side * (body.Size.X / 2 + 0.1), 0.5, 0)
			trim.Parent = model
		end
		local gui = body:FindFirstChildOfClass("BillboardGui")
		local label = gui and gui:FindFirstChildOfClass("TextLabel")
		if label then
			label.Text = "Sinister " .. label.Text
			label.TextColor3 = Color3.fromRGB(255, 90, 90)
		end
	end
end

local spawnCounter = 0

local function spawnStormWreck()
	if not ConditionalWreckService.canSpawn() then
		return
	end
	spawnCounter += 1
	local angle = math.rad(SPOT_ANGLES[math.random(1, #SPOT_ANGLES)])
	local pos = Vector3.new(math.cos(angle) * RADIUS, 0, math.sin(angle) * RADIUS)
	local folder = Workspace:FindFirstChild("WestfieldStarterField") or Workspace
	local model = WorldService.spawnSalvage("StormWreck", pos, folder)
	model:SetAttribute("Storm", true)
	ConditionalWreckService.register(model, 7000 + spawnCounter)
	stormWreck = model
end

function ConditionalWreckService.get(): Model?
	return stormWreck
end

function ConditionalWreckService.start()
	if RunService:IsStudio() then
		-- DevSinister(): the next Night or Storm Wreck that spawns is Sinister.
		local dev = Instance.new("BindableEvent")
		dev.Name = "DevSinister"
		dev.Parent = ServerStorage
		dev.Event:Connect(function()
			ConditionalWreckService.devForceSinister = true
			print("[DevSinister] next conditional wreck will be Sinister")
		end)
	end
	task.spawn(function()
		while true do
			task.wait(2)
			local w = WeatherService.get()
			local wet = w == "Rain" or w == "Storm"
			if wet and not stormWreck then
				spawnStormWreck()
			elseif not wet and stormWreck then
				stormWreck:Destroy()
				stormWreck = nil
			end
			if stormWreck and not stormWreck.Parent then
				-- dismantled and removed elsewhere; stay empty until the weather clears and returns
				stormWreck = nil
				if wet then
					task.wait(30)
				end
			end
		end
	end)
end

return ConditionalWreckService
