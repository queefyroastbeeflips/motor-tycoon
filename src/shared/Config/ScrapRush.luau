--!strict
-- Scrap Rush: a weekly public event. Fixed slot Saturday 20:00 UTC (14:00 US Central standard time; it
-- shifts one hour against Central daylight time, accepted for now). For DURATION seconds rare drop odds
-- and mutation odds are multiplied server-wide. Reward: the Rush Orange truck paint, once, for anyone
-- online who strips a wreck during the event. Cosmetic only. Numbers are test values.

local ScrapRush = {}

ScrapRush.DURATION = 25 * 60
ScrapRush.RARE_MULT = 3
ScrapRush.MUTATION_MULT = 2
ScrapRush.REWARD_KEY = "rush_orange" -- discoveries key, also unlocks the Rush Orange paint
ScrapRush.SLOT_SECONDS_INTO_DAY = 20 * 3600
local SATURDAY = 6

-- Start (epoch seconds) of the most recent slot at or before `now`.
function ScrapRush.lastStart(now: number): number
	local day = math.floor(now / 86400)
	local weekday = (day + 4) % 7 -- 1970-01-01 was a Thursday; 0 = Sunday
	local back = (weekday - SATURDAY) % 7
	local start = (day - back) * 86400 + ScrapRush.SLOT_SECONDS_INTO_DAY
	if start > now then
		start -= 7 * 86400
	end
	return start
end

function ScrapRush.isActive(now: number): boolean
	return now - ScrapRush.lastStart(now) < ScrapRush.DURATION
end

-- End of the slot that is active at `now` (only meaningful when isActive).
function ScrapRush.endsAt(now: number): number
	return ScrapRush.lastStart(now) + ScrapRush.DURATION
end

function ScrapRush.nextStart(now: number): number
	return ScrapRush.lastStart(now) + 7 * 86400
end

-- C105 polish: a heads-up before the slot, and an anti-cheese gap between strips that count for the reward.
ScrapRush.WARN_SECONDS = 10 * 60
ScrapRush.MIN_STRIP_GAP = 3 -- strips closer together than this (seconds) do not count toward the reward

-- True in the 10 minutes before the next slot (and not while a rush runs).
function ScrapRush.isWarning(now: number): boolean
	if ScrapRush.isActive(now) then
		return false
	end
	local untilNext = ScrapRush.nextStart(now) - now
	return untilNext > 0 and untilNext <= ScrapRush.WARN_SECONDS
end

-- Whether a strip at `now` counts, given the player's previous counted strip time (nil = none yet).
function ScrapRush.stripCounts(lastCounted: number?, now: number): boolean
	return lastCounted == nil or now - lastCounted >= ScrapRush.MIN_STRIP_GAP
end

return ScrapRush
