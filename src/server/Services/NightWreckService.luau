--!strict
-- NightWreckService: while Lighting.ClockTime is between 20 and 5, one glowing Night Wreck appears
-- near a random wreck spot; it despawns at dawn. One per night (dismantling it does not respawn it).
-- Loot is a Car Wreck's with doubled rare odds (Config/SalvageObjects). Spec: docs/PLANNER.md item 10.

local Lighting = game:GetService("Lighting")
local Workspace = game:GetService("Workspace")

local WorldService = require(script.Parent.WorldService)
local ConditionalWreckService = require(script.Parent.ConditionalWreckService)

local NightWreckService = {}

local SPOT_ANGLES = { 20, 100, 160, 215 } -- same angles as the daytime wrecks, pushed 14 studs further out
local RADIUS = 119
local WreckClock = require(game:GetService("ReplicatedStorage").Shared.Config.WreckClock)

local wreck: Model? = nil
local nightCounter = 0
local spawnedTonight = false

function NightWreckService.isNight(): boolean
	return WreckClock.isNight(Lighting.ClockTime)
end

local function spawnWreck()
	local angle = math.rad(SPOT_ANGLES[math.random(1, #SPOT_ANGLES)])
	local pos = Vector3.new(math.cos(angle) * RADIUS, 0, math.sin(angle) * RADIUS)
	local folder = Workspace:FindFirstChild("WestfieldStarterField") or Workspace
	local model = WorldService.spawnSalvage("NightWreck", pos, folder)
	local body = model.PrimaryPart :: BasePart
	-- Cyan neon trim along both sides plus a glow so it is visible in the dark.
	for _, side in { -1, 1 } do
		local trim = Instance.new("Part")
		trim.Name = "NeonTrim"
		trim.Anchored = true
		trim.CanCollide = false
		trim.Material = Enum.Material.Neon
		trim.Color = Color3.fromRGB(0, 230, 255)
		trim.Size = Vector3.new(0.3, 0.4, body.Size.Z)
		trim.Position = body.Position + Vector3.new(side * (body.Size.X / 2 + 0.1), 0.5, 0)
		trim.Parent = model
	end
	local light = Instance.new("PointLight")
	light.Color = Color3.fromRGB(0, 230, 255)
	light.Range = 30
	light.Brightness = 2
	light.Parent = body
	model:SetAttribute("Night", true)
	nightCounter += 1
	ConditionalWreckService.register(model, nightCounter)
	wreck = model
end

function NightWreckService.get(): Model?
	return wreck
end

function NightWreckService.start()
	if not require(script.Parent.Parent.Flags).enabled("nightWrecks") then
		return -- kill switch (Flags.nightWrecks)
	end
	task.spawn(function()
		while true do
			task.wait(2)
			if NightWreckService.isNight() then
				if not spawnedTonight then
					spawnedTonight = true
					spawnWreck()
				end
			else
				spawnedTonight = false
				if wreck then
					wreck:Destroy()
					wreck = nil
				end
			end
		end
	end)
end

return NightWreckService
