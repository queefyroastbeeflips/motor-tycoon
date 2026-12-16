--!strict
-- RadioWreckService (planner S1, secret 2). An old radio stands beside the Yard Office. Tuning it gives
-- static, except between 02:30 and 03:30 in-game, when a dead frequency reads out this week's
-- coordinates. The "Abandoned Car" (RadioWreck) sits at those coordinates all week: one per server per
-- week, never labelled with its real name, Codex entry on the first strip. Spot comes from a weekly seed
-- that is the same on every server; it is always on the north side, far from the player yards.

local Lighting = game:GetService("Lighting")
local RunService = game:GetService("RunService")
local ServerStorage = game:GetService("ServerStorage")
local Workspace = game:GetService("Workspace")

local WorldService = require(script.Parent.WorldService)
local NotifyService = require(script.Parent.NotifyService)
local RateLimit = require(script.Parent.Parent.Util.RateLimit)

local RadioWreckService = {}

local RADIO_POS = Vector3.new(-37, 0, 5)
local WreckClock = require(game:GetService("ReplicatedStorage").Shared.Config.WreckClock)
local RadioClues = require(game:GetService("ReplicatedStorage").Shared.Config.RadioClues)
local Landmarks = require(game:GetService("ReplicatedStorage").Shared.Config.Landmarks)
local Flags = require(script.Parent.Parent.Flags)
local ANGLES = { 15, 45, 75, 105, 135, 165 } -- north half only (z > 0); yards are all at z < -90
local RADII = { 160, 185, 210 }
local DIGITS = { "zero", "one", "two", "three", "four", "five", "six", "seven", "eight", "nine" }

local wreck: Model? = nil
local week = -1

function RadioWreckService.positionForWeek(w: number): Vector3
	local rng = Random.new(w * 104729 + 3)
	local a = math.rad(ANGLES[rng:NextInteger(1, #ANGLES)])
	local r = RADII[rng:NextInteger(1, #RADII)]
	return Vector3.new(math.floor(math.cos(a) * r + 0.5), 0, math.floor(math.sin(a) * r + 0.5))
end

local function spoken(n: number): string
	local parts = {}
	if n < 0 then
		table.insert(parts, "minus")
	end
	for c in string.gmatch(tostring(math.abs(n)), "%d") do
		table.insert(parts, DIGITS[tonumber(c) :: number + 1])
	end
	return table.concat(parts, "-")
end

function RadioWreckService.inWindow(): boolean
	return WreckClock.inRadioWindow(Lighting.ClockTime)
end

-- What the radio says right now. C127b: every third week (flag dustbowl) a Dustbowl rumour follows the clue; the
-- weekly spot itself is never in the Dustbowl, so the rumour is flavour, not a location.
function RadioWreckService.broadcast(): string
	local base = RadioWreckService.baseBroadcast()
	if Flags.enabled("dustbowl") and RadioClues.dustbowlWeek(week) then
		return base .. " " .. RadioClues.dustbowlLine(week)
	end
	return base
end

function RadioWreckService.baseBroadcast(): string
	if not RadioWreckService.inWindow() then
		return "Only static... (try again in the small hours)"
	end
	local pos = RadioWreckService.positionForWeek(week)
	if Flags.enabled("radioClues") then
		local places: { RadioClues.Place } = {}
		for _, l in Landmarks.list do
			table.insert(places, { name = l.displayName, x = l.position.X, z = l.position.Z })
		end
		return RadioClues.clue(pos.X, pos.Z, places, RadioClues.isRare(week))
	end
	return string.format(
		'A flat voice through the static: "...%s... %s..."',
		spoken(pos.X),
		spoken(pos.Z)
	)
end

local function placeWreck()
	if wreck then
		wreck:Destroy()
	end
	local folder = Workspace:FindFirstChild("WestfieldStarterField") or Workspace
	wreck = WorldService.spawnSalvage("RadioWreck", RadioWreckService.positionForWeek(week), folder)
end

local function buildRadio()
	local tableTop = Instance.new("Part")
	tableTop.Name = "RadioTable"
	tableTop.Anchored = true
	tableTop.Size = Vector3.new(3, 2.6, 2)
	tableTop.Position = RADIO_POS + Vector3.new(0, 1.3, 0)
	tableTop.Color = Color3.fromRGB(90, 70, 50)
	tableTop.Material = Enum.Material.Wood
	tableTop.Parent = Workspace
	local radio = Instance.new("Part")
	radio.Name = "OldRadio"
	radio.Anchored = true
	radio.Size = Vector3.new(1.8, 1.1, 1)
	radio.Position = RADIO_POS + Vector3.new(0, 3.15, 0)
	radio.Color = Color3.fromRGB(140, 110, 70)
	radio.Material = Enum.Material.SmoothPlastic
	radio.Parent = Workspace
	local prompt = Instance.new("ProximityPrompt")
	prompt.ActionText = "Tune"
	prompt.ObjectText = "Old radio"
	prompt.HoldDuration = 0.8
	prompt.MaxActivationDistance = 8
	prompt.RequiresLineOfSight = false
	prompt.Parent = radio
	RateLimit.connectPrompt(prompt, "RadioWreckService.prompt", function(player: Player)
		NotifyService.send(player, RadioWreckService.broadcast())
	end)
end

function RadioWreckService.start()
	buildRadio()
	week = math.floor(os.time() / (7 * 86400))
	placeWreck()
	if RunService:IsStudio() then
		-- DevRadio(action): "say" (print the current broadcast) | "info".
		local dev = Instance.new("BindableEvent")
		dev.Name = "DevRadio"
		dev.Parent = ServerStorage
		dev.Event:Connect(function(action: string)
			print(
				"[DevRadio]",
				action,
				"clock",
				Lighting.ClockTime,
				"says:",
				RadioWreckService.broadcast(),
				"wreck",
				wreck and wreck:GetPivot().Position
			)
		end)
	end
	task.spawn(function()
		while true do
			task.wait(10)
			local now = math.floor(os.time() / (7 * 86400))
			if now ~= week then
				week = now
				placeWreck()
			end
		end
	end)
end

return RadioWreckService
