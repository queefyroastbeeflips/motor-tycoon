--!strict
-- EventService: server-driven world events (config in Config/Events). Implemented: Cargo Spill, Highway Pileup.
-- Events never destroy player assets. Each event spawns a temporary folder in Workspace, announces an
-- in-world clue to everyone, shows a beacon, and cleans itself up when the timer ends.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Events = require(ReplicatedStorage.Shared.Config.Events)
local EventSites = require(ReplicatedStorage.Shared.Config.EventSites)
local Roads = require(ReplicatedStorage.Shared.Config.Roads)
local CollectionService = game:GetService("CollectionService")
local DataService = require(script.Parent.DataService)
local Ledger = require(script.Parent.Ledger)
local EventParticipation = require(script.Parent.EventParticipation)
local NotifyService = require(script.Parent.NotifyService)
local WorldService = require(script.Parent.WorldService)

local EventService = {}

local FIRST_EVENT_DELAY = if RunService:IsStudio() then 45 else 120
local SPILL_CENTER = EventSites.cargoSpill
local PILEUP_CENTER = EventSites.highwayPileup
local SPILL_TRUCK_SIZE = Vector3.new(7, 5, 16)
local ROTATION = { "CargoSpill", "HighwayPileup" }

local active: string? = nil

local function broadcast(text: string)
	for _, player in Players:GetPlayers() do
		-- Someone without a truck yet cannot get there, and the headline would cover their goal line.
		if player:GetAttribute("NewDriver") ~= true then
			NotifyService.send(player, text)
		end
	end
end

local function addBeacon(folder: Folder, center: Vector3, color: Color3)
	-- Tall thin neon column so the site can be spotted from town.
	local beacon = Instance.new("Part")
	beacon.Name = "Beacon"
	beacon.Anchored = true
	beacon.CanCollide = false
	beacon.Material = Enum.Material.Neon
	beacon.Color = color
	beacon.Size = Vector3.new(1.5, 90, 1.5)
	beacon.Position = center + Vector3.new(0, 45, 0)
	beacon.Parent = folder
end

local function spawnHighwayPileup(folder: Folder)
	addBeacon(folder, PILEUP_CENTER, Color3.fromRGB(255, 90, 60))
	for _, offset in EventSites.wreckOffsets do
		WorldService.spawnSalvage("PileupWreck", PILEUP_CENTER + offset, folder)
	end
end

local function spawnCargoSpill(folder: Folder)
	-- A radius around the footprint covers every rotation if the road layout changes.
	local radius = Vector3.new(SPILL_TRUCK_SIZE.X, 0, SPILL_TRUCK_SIZE.Z).Magnitude / 2
	if not Roads.inCorridor(SPILL_CENTER, radius + 2) then
		local prop = Instance.new("Part")
		prop.Name = "JackknifedTruck"
		prop.Anchored = true
		prop.Size = SPILL_TRUCK_SIZE
		prop.Color = Color3.fromRGB(150, 60, 50)
		prop.CFrame = CFrame.new(SPILL_CENTER + Vector3.new(0, 2.5, 0))
			* CFrame.Angles(0, math.rad(35), 0)
		prop.Parent = folder
	end

	addBeacon(folder, SPILL_CENTER, Color3.fromRGB(255, 200, 60))

	for _, offset in EventSites.crateOffsets do
		WorldService.spawnSalvage("SpillCrate", SPILL_CENTER + offset, folder)
	end
end

-- Pays the participation bonus (planner item 3) to everyone who dismantled an event object.
local function payParticipationBonus(eventId: string)
	local participants = EventParticipation.take(eventId)
	local present = {}
	for player in participants do
		if player.Parent == Players then
			table.insert(present, player)
		end
	end
	local bonus = EventParticipation.bonusFor(#present)
	if bonus <= 0 then
		return
	end
	for _, player in present do
		local data = DataService.get(player)
		if data then
			Ledger.source(player, "event", bonus)
			DataService.markDirty(player)
			NotifyService.send(
				player,
				string.format("Event bonus +$%d (%d players)", bonus, #present)
			)
		end
	end
end

function EventService.run(eventId: string, durationOverride: number?): boolean
	local def = Events[eventId]
	if not def or active then
		return false
	end
	local spawners: { [string]: (Folder) -> () } = {
		CargoSpill = spawnCargoSpill,
		HighwayPileup = spawnHighwayPileup,
	}
	local spawn = spawners[eventId]
	if not spawn then
		return false -- not implemented yet
	end
	active = eventId
	local folder = Instance.new("Folder")
	folder.Name = "Event_" .. eventId
	folder.Parent = Workspace
	Workspace:SetAttribute("ActiveEvent", eventId)
	local duration = durationOverride or def.durationSeconds
	Workspace:SetAttribute("ActiveEventEndsAt", os.time() + duration)

	EventParticipation.reset(eventId)
	spawn(folder)
	-- Tag every salvage object of this event so SalvageService can credit participants.
	for _, descendant in folder:GetDescendants() do
		if descendant:IsA("Model") and CollectionService:HasTag(descendant, "Salvage") then
			descendant:SetAttribute("EventId", eventId)
		end
	end
	broadcast(def.clue)

	task.delay(duration, function()
		payParticipationBonus(eventId)
		folder:Destroy()
		Workspace:SetAttribute("ActiveEvent", nil)
		Workspace:SetAttribute("ActiveEventEndsAt", nil)
		active = nil
		broadcast(def.displayName .. " has ended.")
	end)
	return true
end

function EventService.start()
	if not require(script.Parent.Parent.Flags).enabled("events") then
		return -- kill switch (Flags.events)
	end
	task.spawn(function()
		task.wait(FIRST_EVENT_DELAY)
		local nextIndex = 1
		while true do
			local eventId = ROTATION[nextIndex]
			local def = Events[eventId]
			if EventService.run(eventId) then
				nextIndex = nextIndex % #ROTATION + 1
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
		dev.Event:Connect(function(eventId: string, durationSeconds: number?)
			print("[DevStartEvent]", eventId, EventService.run(eventId, durationSeconds))
		end)
	end
end

return EventService
