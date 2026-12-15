--!strict
-- BarnKeyService (BUILD_QUEUE_V2 V2-15): stripped road wrecks sometimes hold a garage key; a key opens the locked
-- garage in the hidden barn, which spills a whole Pickup or Classic as parts, all Rare or better. One per player per
-- window. Flag barnKeys plus the physical parts flags. Keys and the last opening are saved in data.stats.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local BarnKeys = require(ReplicatedStorage.Shared.Config.BarnKeys)
local Tiers = require(ReplicatedStorage.Shared.Config.Tiers)
local Flags = require(script.Parent.Parent.Flags)
local RateLimit = require(script.Parent.Parent.Util.RateLimit)
local DataService = require(script.Parent.DataService)
local NotifyService = require(script.Parent.NotifyService)
local PartWorldService = require(script.Parent.PartWorldService)

local BarnKeyService = {}

local ROAD_WRECKS = { CarWreck = true, PileupWreck = true, NightWreck = true }
local REACH = 14
local DOOR_OFFSET = Vector3.new(9, 3, -7) -- the back right corner of the barn

local rng = Random.new()

function BarnKeyService.active(): boolean
	return Flags.enabled("barnKeys") and PartWorldService.active()
end

-- Garage key count for the parts panel badge (C60); nil while the feature is off.
local function publish(player: Player)
	local data = DataService.get(player)
	local keys = if data and BarnKeyService.active() then (data.stats.barnKeys or 0) else nil
	if player:GetAttribute("BarnKeys") ~= keys then
		player:SetAttribute("BarnKeys", keys)
	end
	-- Map ping (C67): true while a key is held and the window is open, so a minimap can mark the hidden barn.
	local ready = if data and keys
		then BarnKeys.ready(keys, data.stats.barnOpenedAt, os.time())
		else nil
	if player:GetAttribute("BarnReady") ~= ready then
		player:SetAttribute("BarnReady", ready)
	end
end

-- Called for every finished strip.
function BarnKeyService.onStrip(player: Player, typeId: string)
	local data = DataService.get(player)
	if not data or not ROAD_WRECKS[typeId] or not BarnKeyService.active() then
		return
	end
	local keys = data.stats.barnKeys or 0
	if keys >= BarnKeys.MAX then
		return
	end
	local found, dry = BarnKeys.roll(rng:NextNumber(), data.stats.barnKeyDry or 0)
	data.stats.barnKeyDry = dry
	if found then
		data.stats.barnKeys = keys + 1
		publish(player)
		NotifyService.send(
			player,
			`You found a garage key! You have {keys + 1}. Something locked is in the hidden barn.`
		)
	end
	DataService.markDirty(player)
end

-- Opens the garage for this player. door is the position of the locked door.
function BarnKeyService.open(player: Player, door: Vector3, now: number?): boolean
	local data = DataService.get(player)
	if not data or not BarnKeyService.active() then
		return false
	end
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not root or (root.Position - door).Magnitude > REACH then
		return false
	end
	if Tiers.of(data.unlocks) < BarnKeys.TIER then
		NotifyService.send(player, `The lock is beyond you. Reach Tier {BarnKeys.TIER}.`)
		return false
	end
	local keys = data.stats.barnKeys or 0
	if keys < 1 then
		NotifyService.send(player, "Locked. Garage keys turn up in car wrecks.")
		return false
	end
	local time = now or os.time()
	local wait = (data.stats.barnOpenedAt or 0) + BarnKeys.WINDOW_SECONDS - time
	if wait > 0 then
		NotifyService.send(player, `Nothing new in there yet. Try in {math.ceil(wait / 3600)} h.`)
		return false
	end
	local class, rolls = BarnKeys.contents(rng :: any)
	if not PartWorldService.hasRoom(player, #rolls) then
		NotifyService.send(player, "Sell or load your loose parts first.")
		return false
	end
	-- Key and window first, parts second, with no yield between.
	data.stats.barnKeys = keys - 1
	data.stats.barnOpenedAt = time
	publish(player)
	DataService.markDirty(player)
	PartWorldService.spawnFor(player, rolls, door + Vector3.new(-3, 0, 6), 1)
	NotifyService.send(player, `A {class}, hidden all these years! Collect its parts.`)
	return true
end

local function refresh()
	local barn = Workspace:FindFirstChild("HiddenBarn")
	if not barn then
		return
	end
	local door = barn:FindFirstChild("LockedGarage") :: BasePart?
	if not BarnKeyService.active() then
		if door then
			door:Destroy()
		end
		return
	end
	if door then
		return
	end
	local chassis = barn:FindFirstChild("ClassicChassis") :: BasePart?
	if not chassis then
		return
	end
	local made = Instance.new("Part")
	made.Name = "LockedGarage"
	made.Anchored = true
	made.Size = Vector3.new(6, 6, 1)
	made.Color = Color3.fromRGB(70, 74, 82)
	made.Material = Enum.Material.DiamondPlate
	-- The chassis sits 2.2 above the barn floor centre.
	made.Position = chassis.Position - Vector3.new(0, 2.2, 0) + DOOR_OFFSET
	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = "OpenGarage"
	prompt.ActionText = "Open locked garage"
	prompt.ObjectText = "Locked garage"
	prompt.KeyboardKeyCode = Enum.KeyCode.R
	prompt.HoldDuration = 1.2
	prompt.MaxActivationDistance = 8
	prompt.RequiresLineOfSight = false
	prompt.Parent = made
	RateLimit.connectPrompt(prompt, "BarnKeyService.open", function(who: Player)
		BarnKeyService.open(who, made.Position)
	end)
	made.Parent = barn
end

function BarnKeyService.start()
	task.spawn(function()
		while true do
			refresh()
			for _, who in Players:GetPlayers() do
				publish(who)
			end
			task.wait(1)
		end
	end)

	if RunService:IsStudio() then
		-- DevKeys(player, "give" | "reset" | "go"): a key, forget the window, or move to the locked door.
		local hook = Instance.new("BindableEvent")
		hook.Name = "DevKeys"
		hook.Parent = game:GetService("ServerStorage")
		hook.Event:Connect(function(player: Player, action: unknown)
			local data = DataService.get(player)
			if not data or not Players:GetPlayerByUserId(player.UserId) then
				return
			end
			if action == "give" then
				data.stats.barnKeys = math.min(BarnKeys.MAX, (data.stats.barnKeys or 0) + 1)
			elseif action == "reset" then
				data.stats.barnOpenedAt = nil
			elseif action == "go" then
				local door = Workspace:FindFirstChild("LockedGarage", true) :: BasePart?
				local character = player.Character
				if door and character then
					pcall(function() -- C78: tell the move guard this is a server move
						require(script.Parent.MoveGuardService).graceChar(character)
					end)
					character:PivotTo(CFrame.new(door.Position + Vector3.new(0, 1, 6)))
				end
			end
			DataService.markDirty(player)
			print("[DevKeys] keys", data.stats.barnKeys or 0, "openedAt", data.stats.barnOpenedAt)
		end)
	end
end

return BarnKeyService
