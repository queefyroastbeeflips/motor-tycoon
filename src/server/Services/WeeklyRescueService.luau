--!strict
-- WeeklyRescueService (C68, flag weeklyRescue): winch rescues this week per player on this server, top 10 published as
-- the attribute "WeeklyRescueTop" ("Name:count|Name:count") on ReplicatedStorage for a town board. In memory, resets
-- with the week; no coins.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Flags = require(script.Parent.Parent.Flags)
local WeeklyRescue = require(ReplicatedStorage.Shared.Config.WeeklyRescue)

local WeeklyRescueService = {}

local week = -1
local rows: { [number]: WeeklyRescue.Row } = {}

function WeeklyRescueService.note(player: Player, count: number, now: number?)
	if not Flags.enabled("weeklyRescue") then
		return
	end
	local add = WeeklyRescue.clamp(count)
	if add <= 0 then
		return
	end
	local w = WeeklyRescue.week(now or os.time())
	if w ~= week then
		week = w
		rows = {}
	end
	local row = rows[player.UserId]
	if not row then
		row = { userId = player.UserId, name = player.Name, rescues = 0 }
		rows[player.UserId] = row
	end
	row.rescues += add
	ReplicatedStorage:SetAttribute(
		"WeeklyRescueTop",
		WeeklyRescue.encode(WeeklyRescue.rowsOf(rows))
	)
end

function WeeklyRescueService.countOf(player: Player): number
	local row = rows[player.UserId]
	return if row then row.rescues else 0
end

return WeeklyRescueService
