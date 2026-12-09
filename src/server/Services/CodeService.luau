--!strict
-- CodeService (DETAILS_BOOK section 13): redeems codes typed in the settings panel (remote RedeemCode, text) and
-- checks group membership for the Crew Member plate frame. Config/Codes decides; a code is used once per player
-- (discoveries.code_<CODE>). Coin rewards go through the Ledger (kind "code"). The limit is tight (one try every
-- 2 s, burst 3) so codes cannot be guessed by brute force. Also sets the player attribute CrewMember.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Codes = require(ReplicatedStorage.Shared.Config.Codes)
local Community = require(ReplicatedStorage.Shared.Config.Community)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local DataService = require(script.Parent.DataService)
local Ledger = require(script.Parent.Ledger)
local NotifyService = require(script.Parent.NotifyService)
local RateLimit = require(script.Parent.Parent.Util.RateLimit)

local CodeService = {}

local REASONS = {
	unknown = "That code does not work. Check the spelling.",
	used = "You already used that code.",
	expired = "That code has run out.",
}

function CodeService.redeem(player: Player, text: unknown): boolean
	if typeof(text) ~= "string" or #text == 0 then
		return false
	end
	local data = DataService.get(player)
	if not data then
		return false
	end
	local code, def, why = Codes.check(text, data.discoveries, os.time())
	if not code or not def then
		NotifyService.send(player, REASONS[why or "unknown"] or REASONS.unknown)
		return false
	end
	data.discoveries[Codes.key(code)] = true
	local reward = def.reward
	if reward.kind == "coins" and reward.amount then
		Ledger.source(player, "code", reward.amount)
	elseif reward.kind == "plate" and reward.discovery then
		data.discoveries[reward.discovery] = true
	end
	DataService.markDirty(player)
	Remotes.get("Celebrate")
		:FireClient(player, { title = "Code redeemed!", subtitle = reward.label })
	if reward.kind == "plate" then
		local VehicleService = require(script.Parent.VehicleService) :: any -- lazy: loads after this
		if VehicleService.refreshPlate then
			VehicleService.refreshPlate(player)
		end
	end
	return true
end

local function checkGroup(player: Player)
	if Community.GROUP_ID == 0 then
		return
	end
	local ok, member = pcall(function()
		return player:IsInGroup(Community.GROUP_ID)
	end)
	player:SetAttribute("CrewMember", ok and member == true)
	local VehicleService = require(script.Parent.VehicleService) :: any -- lazy: loads after this
	if VehicleService.refreshPlate then
		VehicleService.refreshPlate(player)
	end
end

function CodeService.start()
	Remotes.get("RedeemCode").OnServerEvent:Connect(function(player: Player, text: unknown)
		if not RateLimit.allow(player, "RedeemCode") then
			return
		end
		CodeService.redeem(player, text)
	end)
	Players.PlayerAdded:Connect(checkGroup)
	for _, player in Players:GetPlayers() do
		task.spawn(checkGroup, player)
	end
end

return CodeService
