--!strict
-- ArrivalService (docs/LAUNCH_SPECS.md L10, bible decision 6c): the first time a player enters a place (a region,
-- Lake Rust or open country) the arrival banner shows its name, tagline and what it is rich in (Config/RegionTaglines),
-- and discoveries["visited_<id>"] is saved. Later visits get a small name toast, at most one per Arrival.TOAST_GAP.
-- Pays nothing (decision 6). Checks each player once a second; display only on the client. Off unless
-- Flags.arrivalBanner.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Arrival = require(ReplicatedStorage.Shared.Config.Arrival)
local RegionTaglines = require(ReplicatedStorage.Shared.Config.RegionTaglines)
local Flags = require(script.Parent.Parent.Flags)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local DataService = require(script.Parent.DataService)
local NotifyService = require(script.Parent.NotifyService)

local ArrivalService = {}

local current: { [Player]: string } = {}
local lastToast: { [Player]: number } = {}

local function check(player: Player)
	local data = DataService.get(player)
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not data or not root or not root:IsA("BasePart") then
		return
	end
	local place = Arrival.placeAt(root.Position.X, root.Position.Z)
	if current[player] == place then
		return
	end
	local first = current[player] == nil -- the spawn place on joining: no banner, no toast
	current[player] = place
	local info = RegionTaglines.get(place)
	if not info then
		return
	end
	local key = Arrival.key(place)
	if not data.discoveries[key] then
		data.discoveries[key] = true
		DataService.markDirty(player)
		if first then
			return
		end
		local subtitle = info.tagline
		if info.richIn ~= "" then
			subtitle ..= "  -  " .. info.richIn
		end
		Remotes.get("Celebrate"):FireClient(player, { title = info.name, subtitle = subtitle })
		return
	end
	local now = os.clock()
	if not first and now - (lastToast[player] or -math.huge) >= Arrival.TOAST_GAP then
		lastToast[player] = now
		NotifyService.send(player, info.name)
	end
end

function ArrivalService.start()
	if not Flags.enabled("arrivalBanner") then
		return
	end
	Players.PlayerRemoving:Connect(function(player: Player)
		current[player] = nil
		lastToast[player] = nil
	end)
	task.spawn(function()
		while true do
			for _, player in Players:GetPlayers() do
				check(player)
			end
			task.wait(1)
		end
	end)
end

return ArrivalService
