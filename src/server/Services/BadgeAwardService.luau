--!strict
-- BadgeAwardService (docs/LAUNCH_SPECS.md L6): awards Roblox badges. award(player, key) looks the key up in
-- Config/Badges; a badge with no id yet (0) is skipped. Each key is tried once per player per session; a failed call
-- is retried once after 10 s and then only logged (the player never sees a badge error). Never yields the caller.

local BadgeService = game:GetService("BadgeService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Badges = require(ReplicatedStorage.Shared.Config.Badges)

local BadgeAwardService = {}

local tried: { [Player]: { [string]: boolean } } = {}

local function attempt(player: Player, id: number): boolean
	local ok, result = pcall(function()
		return BadgeService:AwardBadge(player.UserId, id)
	end)
	return ok and result == true
end

-- C107: feature event name -> award (also records the local fallback).
function BadgeAwardService.feature(player: Player, event: string)
	local key = Badges.FEATURE[event]
	if key then
		BadgeAwardService.award(player, key)
	end
end

function BadgeAwardService.award(player: Player, key: string)
	if Badges.IDS[key] == nil and Badges.FEATURE_IDS[key] == nil then
		return
	end
	-- Local fallback: always remember it, so the UI works before the Roblox badge exists.
	local data: any = require(script.Parent.DataService).get(player)
	if
		data
		and type(data.discoveries) == "table"
		and not data.discoveries[Badges.localKey(key)]
	then
		data.discoveries[Badges.localKey(key)] = true
		require(script.Parent.DataService).markDirty(player)
	end
	local id = Badges.idFor(key)
	if not id then
		return
	end
	local mine = tried[player]
	if not mine then
		mine = {}
		tried[player] = mine
	end
	if mine[key] then
		return
	end
	mine[key] = true
	task.spawn(function()
		if attempt(player, id) or not player.Parent then
			return
		end
		task.wait(10)
		if player.Parent and not attempt(player, id) then
			warn(string.format("[Badges] could not award %s (%d) to %d", key, id, player.UserId))
		end
	end)
end

function BadgeAwardService.start()
	Players.PlayerAdded:Connect(function(player: Player)
		task.delay(3, function()
			if player.Parent then
				BadgeAwardService.award(player, "welcome")
			end
		end)
	end)
	Players.PlayerRemoving:Connect(function(player: Player)
		tried[player] = nil
	end)
end

return BadgeAwardService
