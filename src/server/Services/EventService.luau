--!strict
-- EventService: server-driven world events (config in Config/Events). Launch scope: Cargo Spill only.
-- Events never destroy player assets. Each event spawns a temporary folder in Workspace, announces an
-- in-world clue to everyone, shows a beacon, and cleans itself up when the timer ends.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Events = require(ReplicatedStorage.Shared.Config.Events)
local NotifyService = require(script.Parent.NotifyService)
local WorldService = require(script.Parent.WorldService)

local EventService = {}

local FIRST_EVENT_DELAY = if RunService:IsStudio() then 45 else 120
local SPILL_CENTER = Vector3.new(110, 0, -70) -- "Ironworks gate" east of town
local SPILL_CRATES = 8

local active: string? = nil

local function broadcast(text: string)
	for _, player in Players:GetPlayers() do
		NotifyService.send(player, text)
	end
end

local function spawnCargoSpill(folder: Folder)
	-- Jackknifed truck prop (static, decorative).
	local prop = Instance.new("Part")
	prop.Name = "JackknifedTruck"
	prop.Anchored = true
	prop.Size = Vector3.new(7, 5, 16)
	prop.Color = Color3.fromRGB(150, 60, 50)
	prop.CFrame = CFrame.new(SPILL_CENTER + Vector3.new(0, 2.5, 0))
		* CFrame.Angles(0, math.rad(35), 0)
	prop.Parent = folder

	-- Beacon: tall thin neon column so the spill can be spotted from town.
	local beacon = Instance.new("Part")
	beacon.Name = "Beacon"
	beacon.Anchored = true
	beacon.CanCollide = false
	beacon.Material = Enum.Material.Neon
	beacon.Color = Color3.fromRGB(255, 200, 60)
	beacon.Size = Vector3.new(1.5, 90, 1.5)
	beacon.Position = SPILL_CENTER + Vector3.new(0, 45, 0)
	beacon.Parent = folder

	for i = 1, SPILL_CRATES do
		local angle = (i / SPILL_CRATES) * math.pi * 2 + math.random() * 0.4
		local radius = 12 + math.random() * 12
		local pos = SPILL_CENTER
			+ Vector3.new(math.cos(angle) * radius, 0, math.sin(angle) * radius)
		WorldService.spawnSalvage("SpillCrate", pos, folder)
	end
end

function EventService.run(eventId: string): boolean
	local def = Events[eventId]
	if not def or active then
		return false
	end
	if eventId ~= "CargoSpill" then
		return false -- only the launch event is implemented
	end
	active = eventId
	local folder = Instance.new("Folder")
	folder.Name = "Event_" .. eventId
	folder.Parent = Workspace
	Workspace:SetAttribute("ActiveEvent", eventId)
	Workspace:SetAttribute("ActiveEventEndsAt", os.time() + def.durationSeconds)

	spawnCargoSpill(folder)
	broadcast(def.clue)

	task.delay(def.durationSeconds, function()
		folder:Destroy()
		Workspace:SetAttribute("ActiveEvent", nil)
		Workspace:SetAttribute("ActiveEventEndsAt", nil)
		active = nil
		broadcast(def.displayName .. " has ended.")
	end)
	return true
end

function EventService.start()
	task.spawn(function()
		task.wait(FIRST_EVENT_DELAY)
		while true do
			local def = Events.CargoSpill
			if EventService.run("CargoSpill") then
				task.wait(def.durationSeconds + def.cooldownSeconds)
			else
				task.wait(30)
			end
		end
	end)

	if RunService:IsStudio() then
		local ServerStorage = game:GetService("ServerStorage")
		local dev = Instance.new("BindableEvent")
		dev.Name = "DevStartEvent"
		dev.Parent = ServerStorage
		dev.Event:Connect(function(eventId: string)
			print("[DevStartEvent]", eventId, EventService.run(eventId))
		end)
	end
end

return EventService
