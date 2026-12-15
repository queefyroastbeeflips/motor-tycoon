--!strict
-- C95 happenings calendar (flag happenings): a themed week, picked from the UTC date so every server agrees.
-- Display only: names a theme and the day it ends. It pays nothing and changes no prices.
local Happenings = {}

export type Theme = { id: string, name: string, line: string }

Happenings.DAY = 86400
Happenings.WEEK = 604800
Happenings.EPOCH_OFFSET = 259200 -- 1970-01-01 was a Thursday; shift so weeks start on Monday 00:00 UTC

Happenings.THEMES = {
	{ id = "storm", name = "Storm Week", line = "Wild weather. Watch your rope strain." },
	{ id = "haul", name = "Big Haul Week", line = "Fill the truck and see the town boards." },
	{ id = "rescue", name = "Rescue Week", line = "Stuck vehicles everywhere. Bring a winch." },
	{ id = "restore", name = "Restore Week", line = "Rebuild a wreck and show it off." },
} :: { Theme }

function Happenings.week(now: number): number
	return math.floor((now + Happenings.EPOCH_OFFSET) / Happenings.WEEK)
end

function Happenings.current(now: number): Theme
	local n = #Happenings.THEMES
	return Happenings.THEMES[(Happenings.week(now) % n) + 1]
end

-- Seconds until the theme changes (Monday 00:00 UTC).
function Happenings.secondsLeft(now: number): number
	local start = Happenings.week(now) * Happenings.WEEK - Happenings.EPOCH_OFFSET
	return start + Happenings.WEEK - now
end

return Happenings
