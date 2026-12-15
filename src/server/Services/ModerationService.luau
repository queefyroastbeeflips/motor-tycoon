--!strict
-- ModerationService (C57, design docs/DESIGN/MODERATION.md, rules Config/Moderation). Flag moderation (off).
-- One remote ModerationAction: "report" userId reason | "block" userId | "unblock" userId.
-- Reports are only logged on the server (warn line plus a ring buffer), no webhook. Roblox's own report menu stays the
-- real channel. Blocks are session-only for now (no schema change): they stop trade requests both ways and are
-- published as the player attribute BlockedIds ("id,id") so the client can hide the blocked player's tag.
-- Enough distinct reporters in a day hide the target's trade offers (hidden()) pending review.

local Players = game:GetService("Players")

local Remotes = require(game.ReplicatedStorage.Shared.Remotes)
local Moderation = require(game.ReplicatedStorage.Shared.Config.Moderation)
local Flags = require(script.Parent.Parent.Flags)
local NotifyService = require(script.Parent.NotifyService)
local RateLimit = require(script.Parent.Parent.Util.RateLimit)

local ModerationService = {}

local LOG_SIZE = 200
local histories: { [number]: Moderation.History } = {}
local against: { [number]: { { number } } } = {} -- target -> { { reporterId, time } }
local blocks: { [number]: { [number]: boolean } } = {}
local log: { { reporter: number, target: number, reason: string, time: number } } = {}

local function now(): number
	return os.time()
end

local function publish(player: Player)
	local ids = {}
	local set: { [number]: boolean } = blocks[player.UserId] or {}
	for id in pairs(set) do
		table.insert(ids, id)
	end
	table.sort(ids)
	if #ids == 0 then
		player:SetAttribute("BlockedIds", nil)
	else
		local parts = {}
		for _, id in ids do
			table.insert(parts, tostring(id))
		end
		player:SetAttribute("BlockedIds", table.concat(parts, ","))
	end
end

local function validId(id: unknown): boolean
	return type(id) == "number" and id == id and id > 0 and id % 1 == 0
end

function ModerationService.report(
	player: Player,
	targetId: unknown,
	reason: unknown
): (boolean, string?)
	local history = histories[player.UserId]
	if not history then
		history = { times = {}, byTarget = {} }
		histories[player.UserId] = history
	end
	local t = now()
	local ok, why = Moderation.canReport(history, player.UserId, targetId, reason, t)
	if not ok then
		return false, why
	end
	local target = targetId :: number
	Moderation.record(history, target, t)
	local list = against[target] or {}
	against[target] = list
	table.insert(list, { player.UserId, t })
	table.insert(
		log,
		{ reporter = player.UserId, target = target, reason = reason :: string, time = t }
	)
	if #log > LOG_SIZE then
		table.remove(log, 1)
	end
	warn(
		string.format("[moderation] report %d -> %d (%s)", player.UserId, target, reason :: string)
	)
	return true
end

function ModerationService.block(player: Player, targetId: unknown): (boolean, string?)
	if not validId(targetId) or targetId == player.UserId then
		return false, "target"
	end
	local set: { [number]: boolean } = blocks[player.UserId] or {}
	blocks[player.UserId] = set
	local count = 0
	for _ in pairs(set) do
		count += 1
	end
	if not set[targetId :: number] and count >= Moderation.BLOCK_LIST_MAX then
		return false, "full"
	end
	set[targetId :: number] = true
	publish(player)
	return true
end

function ModerationService.unblock(player: Player, targetId: unknown): boolean
	if not validId(targetId) then
		return false
	end
	local set = blocks[player.UserId]
	if set then
		set[targetId :: number] = nil
	end
	publish(player)
	return true
end

-- Either side blocked = refused. Always false while the flag is off.
function ModerationService.blocked(a: Player, b: Player): boolean
	if not Flags.enabled("moderation") then
		return false
	end
	return Moderation.blocked(blocks[a.UserId] or {}, a.UserId, blocks[b.UserId] or {}, b.UserId)
end

-- True when enough distinct reporters flagged this player today; their trade offers stay hidden pending review.
function ModerationService.hidden(userId: number): boolean
	if not Flags.enabled("moderation") then
		return false
	end
	return Moderation.shouldHide(against[userId] or {}, now())
end

function ModerationService.recentLog()
	return log
end

function ModerationService.start()
	Remotes.get("ModerationAction").OnServerEvent
		:Connect(function(player: Player, kind: unknown, id: unknown, reason: unknown)
			if not RateLimit.allow(player, "ModerationAction") then
				return
			end
			if not Flags.enabled("moderation") then
				return
			end
			if kind == "report" then
				local ok = ModerationService.report(player, id, reason)
				NotifyService.send(
					player,
					if ok then "Report sent. Thank you." else "Report not sent."
				)
			elseif kind == "block" then
				local ok = ModerationService.block(player, id)
				NotifyService.send(
					player,
					if ok then "Player blocked." else "Could not block that player."
				)
			elseif kind == "unblock" then
				ModerationService.unblock(player, id)
			end
		end)
	local function mark(player: Player)
		player:SetAttribute("ModerationOn", Flags.enabled("moderation"))
	end
	Players.PlayerAdded:Connect(mark)
	for _, p in Players:GetPlayers() do
		mark(p)
	end
	Players.PlayerRemoving:Connect(function(player: Player)
		histories[player.UserId] = nil
		blocks[player.UserId] = nil
	end)
end

return ModerationService
