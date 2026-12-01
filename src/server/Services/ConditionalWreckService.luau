--!strict
-- ConditionalWreckService: rare wrecks that only exist under a condition, plus the 1-in-100 "Sinister
-- grade" roll shared with night wrecks.
--   * Storm Wreck: one appears while the weather is Rain or Storm, removed when it clears.
--   * Sinister: a Night or Storm Wreck can roll Sinister (red glow). Payout rules live in Config/Sinister
--     and SalvageService.paySinister ($1500 first ever, then $300, max 3 paid per profile per UTC day).
--     The roll mixes a random per-server salt with the day and spawn counter, so servers differ and a known
--     counter cannot be farmed by hopping. A hard cap limits live conditional wrecks.
-- Spec: docs/PLANNER.md item R. Odds and payouts are test values.

local RunService = game:GetService("RunService")
local ServerStorage = game:GetService("ServerStorage")
local Workspace = game:GetService("Workspace")

local Sinister = require(game.ReplicatedStorage.Shared.Config.Sinister)
local WeatherService = require(script.Parent.WeatherService)
local WorldService = require(script.Parent.WorldService)

local ConditionalWreckService = {}

-- Per-server salt (planner Q4): servers roll differently, so a known counter cannot be farmed by hopping.
-- Mixes JobId (empty in Studio) with a fresh random number made at server start.
local function makeSalt(): number
	local h = 0
	for i = 1, #game.JobId do
		h = (h * 31 + string.byte(game.JobId, i)) % 1000000007
	end
	return (h + Random.new():NextInteger(1, 1000000000)) % 1000000007
end
ConditionalWreckService.serverSalt = makeSalt()
local MAX_LIVE = 2 -- Night + Storm wrecks alive at the same time
-- Kept out of the yard rows (z -96 to -240 with expansions): 250 degrees would land inside slot 2.
local SPOT_ANGLES = { 50, 130, 190, 320, 350 }
local RADIUS = 105

-- Studio-only: DevSinister sets this so the next conditional wreck is Sinister.
ConditionalWreckService.devForceSinister = false

local live: { Model } = {}
local stormWreck: Model? = nil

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
	local sinister = ConditionalWreckService.devForceSinister
		or Sinister.rolls(ConditionalWreckService.serverSalt, Sinister.day(os.time()), salt)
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
		-- DevSinister("pay", player, dayOffset): run the real payout once for that day.
		-- DevSinister("roll"): compare two simulated server salts over spawn counters 1..2000.
		dev.Event:Connect(function(action: string?, player: Player?, dayOffset: number?)
			if action == "pay" and player then
				local SalvageService = require(script.Parent.SalvageService)
				local amount =
					SalvageService.paySinister(player, os.time() + (dayOffset or 0) * 86400)
				print("[DevSinister] pay day+" .. tostring(dayOffset or 0), "amount", amount)
				return
			elseif action == "roll" then
				local day = Sinister.day(os.time())
				local a, b, same, differ = {}, {}, 0, 0
				for c = 1, 2000 do
					local ra = Sinister.rolls(111111, day, c)
					local rb = Sinister.rolls(987654, day, c)
					if ra then
						table.insert(a, c)
					end
					if rb then
						table.insert(b, c)
					end
					if ra == rb then
						same += 1
					else
						differ += 1
					end
				end
				print(
					"[DevSinister] roll serverA hits",
					#a,
					"serverB hits",
					#b,
					"first A",
					a[1],
					"first B",
					b[1],
					"counters that differ",
					differ,
					"salt now",
					ConditionalWreckService.serverSalt
				)
				return
			end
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
