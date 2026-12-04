--!strict
-- ShredService (BUILD_QUEUE_V2 V2-7): the refine route. A placed Shredder takes the owner's physical parts and,
-- after a timed batch, returns materials (Config/PartRoutes). Rarity and condition are lost, so a batch holding a
-- Rare or better part needs a second press. No money changes hands here. Does nothing while physical parts are off.

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Materials = require(ReplicatedStorage.Shared.Config.Materials)
local PartRoutes = require(ReplicatedStorage.Shared.Config.PartRoutes)
local RateLimit = require(script.Parent.Parent.Util.RateLimit)
local MachineService = require(script.Parent.MachineService)
local NotifyService = require(script.Parent.NotifyService)
local PartWorldService = require(script.Parent.PartWorldService)

local ShredService = {}

local TAG = "Shredder"
local PART_REACH = 12 -- the machine is 12 studs square, so this is on it or right beside it
local TRUCK_REACH = 20
local PLAYER_REACH = 16
local CONFIRM_SECONDS = 6
local RARE = 3

local confirming: { [Player]: { key: string, at: number } } = {}

-- Returns the number of parts taken (0 when nothing happened).
function ShredService.shred(player: Player, machine: BasePart): number
	local machineUid = machine:GetAttribute("MachineUid")
	if
		not PartWorldService.active()
		or machine:GetAttribute("OwnerUserId") ~= player.UserId
		or typeof(machineUid) ~= "number"
	then
		return 0
	end
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not root or (root.Position - machine.Position).Magnitude > PLAYER_REACH then
		return 0
	end

	local uids: { number } = {}
	local defIds: { string } = {}
	local rare = 0
	for _, found in PartWorldService.near(player, machine.Position, PART_REACH, TRUCK_REACH) do
		if PartRoutes.YIELDS[found.defId] then -- never destroy a part that would give nothing
			table.insert(uids, found.uid)
			table.insert(defIds, found.defId)
			if found.rarity >= RARE then
				rare += 1
			end
		end
	end
	if #uids == 0 then
		NotifyService.send(
			player,
			"Put parts by the Shredder, or park your loaded truck beside it."
		)
		return 0
	end

	local yields, seconds = PartRoutes.shredBatch(defIds)
	local outputs = {}
	local words = {}
	for _, materialId in PartRoutes.MATERIAL_ORDER do
		local quantity = yields[materialId]
		if quantity then
			table.insert(outputs, { id = materialId, qty = quantity })
			table.insert(words, quantity .. " " .. Materials[materialId].displayName)
		end
	end

	if rare > 0 then
		local key = table.concat(uids, ",")
		local asked = confirming[player]
		if not asked or asked.key ~= key or os.clock() - asked.at > CONFIRM_SECONDS then
			confirming[player] = { key = key, at = os.clock() }
			NotifyService.send(
				player,
				string.format(
					"%d Rare or better here. Shredding loses rarity. Press again to shred.",
					rare
				)
			)
			return 0
		end
	end
	confirming[player] = nil

	local ok, reason = MachineService.startBatch(
		player,
		"Shredder",
		machineUid,
		outputs,
		seconds,
		function()
			return PartWorldService.consume(player, uids)
		end
	)
	if not ok then
		NotifyService.send(player, MachineService.reasonText(reason))
		return 0
	end
	NotifyService.send(
		player,
		string.format(
			"Shredding %d part(s): %s in %d min",
			#uids,
			table.concat(words, ", "),
			seconds // 60
		)
	)
	return #uids
end

local function refresh()
	local on = PartWorldService.active()
	-- The shop hides the Shredder from players while it could not be used.
	ReplicatedStorage:SetAttribute("PartsActive", if on then true else nil)
	for _, machine in CollectionService:GetTagged(TAG) do
		if not machine:IsA("BasePart") then
			continue
		end
		local prompt = machine:FindFirstChild("ShredPrompt")
		if on and not prompt then
			local added = Instance.new("ProximityPrompt")
			added.Name = "ShredPrompt"
			added.ActionText = "Shred parts"
			added.ObjectText = "Shredder"
			-- Not E: a loose part lying beside it would show "Pick up" and hide this one.
			added.KeyboardKeyCode = Enum.KeyCode.R
			added.HoldDuration = 0.6
			added.MaxActivationDistance = 12 -- measured from the middle of a 12 stud machine
			added.RequiresLineOfSight = false
			-- Above the "Pick up" / "Load into pickup" pair of a part in front, which hid this one (QA 79).
			added.UIOffset = Vector2.new(0, 80)
			added.Parent = machine
			RateLimit.connectPrompt(added, "ShredService.prompt", function(who: Player)
				if who.UserId ~= machine:GetAttribute("OwnerUserId") then
					NotifyService.send(who, "That's not your machine.")
					return
				end
				ShredService.shred(who, machine)
			end)
		elseif not on and prompt then
			prompt:Destroy()
		end
	end
end

function ShredService.start()
	Players.PlayerRemoving:Connect(function(player: Player)
		confirming[player] = nil
	end)
	task.spawn(function()
		while true do
			refresh()
			task.wait(1)
		end
	end)

	if RunService:IsStudio() then
		-- DevShred(player): press the player's own Shredder once.
		local hook = Instance.new("BindableEvent")
		hook.Name = "DevShred"
		hook.Parent = game:GetService("ServerStorage")
		hook.Event:Connect(function(player: Player)
			for _, machine in CollectionService:GetTagged(TAG) do
				if machine:GetAttribute("OwnerUserId") == player.UserId then
					print("[DevShred] parts taken", ShredService.shred(player, machine :: BasePart))
					return
				end
			end
			print("[DevShred] no shredder placed")
		end)
	end
end

return ShredService
