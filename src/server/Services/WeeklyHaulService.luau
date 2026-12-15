--!strict
-- WeeklyHaulService (C58, flag weeklyHaul): kg sold this week per player on this server, top 10 published as an attribute
-- on ReplicatedStorage ("WeeklyHaulTop" = "Name:kg|Name:kg") for the town board. In memory, resets with the week; no coins.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Flags = require(script.Parent.Parent.Flags)
local WeeklyHaul = require(ReplicatedStorage.Shared.Config.WeeklyHaul)

local WeeklyHaulService = {}

local week = -1
local rows: { [number]: WeeklyHaul.Row } = {}

local function publish()
	local list = {}
	for _, r in WeeklyHaul.top(WeeklyHaul.rowsOf(rows)) do
		table.insert(list, r.name .. ":" .. r.kg)
	end
	ReplicatedStorage:SetAttribute("WeeklyHaulTop", table.concat(list, "|"))
end

function WeeklyHaulService.note(player: Player, kg: number, now: number?)
	if not Flags.enabled("weeklyHaul") then
		return
	end
	local add = WeeklyHaul.clampKg(kg)
	if add <= 0 then
		return
	end
	local w = WeeklyHaul.week(now or os.time())
	if w ~= week then
		week = w
		rows = {}
	end
	local row = rows[player.UserId]
	if not row then
		row = { userId = player.UserId, name = player.Name, kg = 0 }
		rows[player.UserId] = row
	end
	row.kg += add
	publish()
end

function WeeklyHaulService.kgOf(player: Player): number
	local row = rows[player.UserId]
	return if row then row.kg else 0
end

return WeeklyHaulService
