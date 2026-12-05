--!strict
-- CrushService (BUILD_QUEUE_V2 V2-6): the Car Crusher. A stripped shell towed onto the owner's pad is squashed into one
-- cube, a physical part that sells, hauls, stores or shreds like any other. A wreck with parts still on it is refused.
-- No money changes hands here. Does nothing while physical parts are off. Design: docs/DESIGN/ROUTES_AND_RECIPES.md 3.

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local PartCatalog = require(ReplicatedStorage.Shared.Config.PartCatalog)
local RateLimit = require(script.Parent.Parent.Util.RateLimit)
local DataService = require(script.Parent.DataService)
local NotifyService = require(script.Parent.NotifyService)
local PartWorldService = require(script.Parent.PartWorldService)
local TowService = require(script.Parent.TowService)
local WreckClassService = require(script.Parent.WreckClassService)

local CrushService = {}

local TAG = "CarCrusher" -- "Crusher" is already the tag of the map's crusher plant building
local CRUSH_SECONDS = 6
local PLAYER_REACH = 16

local busy: { [BasePart]: boolean } = {}

local function ram(pad: BasePart): Part
	local part = Instance.new("Part")
	part.Name = "Ram"
	part.Anchored = true
	part.CanCollide = false
	part.Size = Vector3.new(pad.Size.X, 1, pad.Size.Z)
	part.Color = Color3.fromRGB(60, 60, 66)
	part.Material = Enum.Material.DiamondPlate
	part.CFrame = pad.CFrame * CFrame.new(0, 9, 0)
	part.Parent = pad
	TweenService:Create(
		part,
		TweenInfo.new(CRUSH_SECONDS, Enum.EasingStyle.Quad, Enum.EasingDirection.In),
		{ CFrame = pad.CFrame * CFrame.new(0, 1.5, 0) }
	):Play()
	return part
end

local function finish(player: Player, pad: BasePart, shell: Model)
	-- Everything is checked again: six seconds is long enough to leave, pick the pad up or fill your hands.
	if
		not pad.Parent
		or player.Parent ~= Players
		or not PartWorldService.active()
		or TowService.shellOn(pad, player) ~= shell
		or not DataService.get(player)
	then
		return
	end
	if not PartWorldService.hasRoom(player, 1) then
		NotifyService.send(player, "Sell or load your loose parts first.")
		return
	end
	-- Shell gone first, cube second, with no yield between.
	local cube = "cube_" .. string.lower(WreckClassService.classOf(shell) or "Sedan")
	TowService.consumeShell(shell)
	PartWorldService.spawnFor(
		player,
		{ { defId = cube, rarity = 1, condition = PartCatalog.CUBE_CONDITION } },
		pad.Position + Vector3.new(0, 1, 0),
		1
	)
	NotifyService.send(player, "Crushed! Your cube is on the pad.")
end

-- Starts a crush. Returns true if it began.
function CrushService.crush(player: Player, pad: BasePart): boolean
	if
		not PartWorldService.active()
		or pad:GetAttribute("OwnerUserId") ~= player.UserId
		or busy[pad]
	then
		return false
	end
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not root or (root.Position - pad.Position).Magnitude > PLAYER_REACH then
		return false
	end
	local shell = TowService.shellOn(pad, player)
	if not shell then
		NotifyService.send(
			player,
			if TowService.unstrippedOver(pad)
				then "Strip it first."
				else "Tow a stripped shell onto the pad."
		)
		return false
	end
	if not PartWorldService.hasRoom(player, 1) then
		NotifyService.send(player, "Sell or load your loose parts first.")
		return false
	end
	busy[pad] = true
	TowService.lock(shell, true)
	local press = ram(pad)
	NotifyService.send(player, "Crushing...")
	task.delay(CRUSH_SECONDS, function()
		busy[pad] = nil
		press:Destroy()
		TowService.lock(shell, false)
		finish(player, pad, shell)
	end)
	return true
end

local function refresh()
	local on = PartWorldService.active()
	for _, pad in CollectionService:GetTagged(TAG) do
		if not pad:IsA("BasePart") then
			continue
		end
		local prompt = pad:FindFirstChild("CrushPrompt")
		if on and not prompt then
			local added = Instance.new("ProximityPrompt")
			added.Name = "CrushPrompt"
			added.ActionText = "Crush"
			added.ObjectText = "Car Crusher"
			added.KeyboardKeyCode = Enum.KeyCode.E
			added.HoldDuration = 0.8
			added.MaxActivationDistance = 12
			added.RequiresLineOfSight = false
			added.Parent = pad
			RateLimit.connectPrompt(added, "CrushService.prompt", function(who: Player)
				if who.UserId ~= pad:GetAttribute("OwnerUserId") then
					NotifyService.send(who, "That's not your machine.")
					return
				end
				CrushService.crush(who, pad)
			end)
		elseif not on and prompt then
			prompt:Destroy()
		end
	end
end

function CrushService.start()
	task.spawn(function()
		while true do
			refresh()
			task.wait(1)
		end
	end)

	if RunService:IsStudio() then
		-- DevCrush(player): press the player's own Car Crusher once.
		local hook = Instance.new("BindableEvent")
		hook.Name = "DevCrush"
		hook.Parent = game:GetService("ServerStorage")
		hook.Event:Connect(function(player: Player)
			for _, pad in CollectionService:GetTagged(TAG) do
				if pad:GetAttribute("OwnerUserId") == player.UserId then
					print("[DevCrush] started", CrushService.crush(player, pad :: BasePart))
					return
				end
			end
			print("[DevCrush] no crusher placed")
		end)
	end
end

return CrushService
