--!strict
-- FriendsService (planner item FR): while a Roblox friend is in the same server, sales pay +5 percent per friend, up to
-- +15 percent. Friendship is asked once when players join, never per sale. Off unless Flags.friendsBonus.

local Players = game:GetService("Players")

local Flags = require(script.Parent.Parent.Flags)
local NotifyService = require(script.Parent.NotifyService)

local FriendsService = {}

FriendsService.PER_FRIEND = 0.05
FriendsService.CAP = 0.15

local friends: { [Player]: { [Player]: boolean } } = {}
local told: { [Player]: boolean } = {}

function FriendsService.multiplier(player: Player): number
	if not Flags.enabled("friendsBonus") then
		return 1
	end
	local count = 0
	for _ in pairs(friends[player] or {}) do
		count += 1
	end
	return 1 + math.min(FriendsService.CAP, count * FriendsService.PER_FRIEND)
end

local function link(a: Player, b: Player)
	local set = friends[a] or {}
	set[b] = true
	friends[a] = set
	if not told[a] and Flags.enabled("friendsBonus") then
		told[a] = true
		NotifyService.send(a, "A friend is here: you both sell for more.")
	end
end

local function onAdded(player: Player)
	friends[player] = friends[player] or {}
	for _, other in Players:GetPlayers() do
		if other ~= player then
			task.spawn(function()
				local ok, yes = pcall(player.IsFriendsWith, player, other.UserId)
				if ok and yes and player.Parent and other.Parent then
					link(player, other)
					link(other, player)
				end
			end)
		end
	end
end

local function onRemoving(player: Player)
	friends[player] = nil
	told[player] = nil
	for _, set in friends do
		set[player] = nil
	end
end

-- Studio only (WorldService hook DevFriends): pretend `count` friends are in the server so the sale multiplier can be tested.
function FriendsService.devFake(player: Player, count: number)
	local set: { [any]: boolean } = {}
	for i = 1, count do
		set["fake" .. i] = true
	end
	friends[player] = set :: any
end

function FriendsService.start()
	Players.PlayerAdded:Connect(onAdded)
	Players.PlayerRemoving:Connect(onRemoving)
	for _, player in Players:GetPlayers() do
		onAdded(player)
	end
end

return FriendsService
