--!strict
-- Retention rules (C54, options A + C of docs/DESIGN/RETENTION.md; decided in MANAGER_READY 2026-12-15).
-- A: every 14th streak day pays Gold Bolts (value that keeps up at any tier) on top of the day-7 bolts.
-- C: coming back after COMEBACK_DAYS or more days away pays a one-time bonus on the claim (COMEBACK_MULT x that day's cash).
-- Pure helpers; DailyService applies them behind Flags.retention. Nothing here is saved: the claim writes daily_day first,
-- so a bonus can never pay twice.
local DailyRetention = {}

DailyRetention.COMEBACK_DAYS = 3
DailyRetention.COMEBACK_MULT = 2
DailyRetention.FOURTEEN_BOLTS = 25

-- Whole UTC days since the last paid day; 0 for a brand-new player (no gap to reward).
function DailyRetention.daysAway(lastDay: number, today: number): number
	if lastDay <= 0 or today <= lastDay then
		return 0
	end
	return today - lastDay
end

function DailyRetention.isComeback(lastDay: number, today: number): boolean
	return DailyRetention.daysAway(lastDay, today) >= DailyRetention.COMEBACK_DAYS
end

-- Extra cash on top of the normal daily reward (0 when not a comeback).
function DailyRetention.comebackBonus(lastDay: number, today: number, dailyCash: number): number
	if not DailyRetention.isComeback(lastDay, today) then
		return 0
	end
	return math.floor(dailyCash * (DailyRetention.COMEBACK_MULT - 1))
end

function DailyRetention.fourteenBolts(streak: number): number
	if streak > 0 and streak % 14 == 0 then
		return DailyRetention.FOURTEEN_BOLTS
	end
	return 0
end

return DailyRetention
