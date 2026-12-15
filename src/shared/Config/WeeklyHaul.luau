--!strict
-- C58 weekly haul board rules (docs/IDEAS.md #9). Pure helpers; WeeklyHaulService keeps the numbers. Never pays coins:
-- the prize is a name on the board, so it cannot be farmed for money.
local WeeklyHaul = {}

WeeklyHaul.TOP_N = 10
WeeklyHaul.TROPHIES = 3 -- top three get a trophy mark
WeeklyHaul.WEEK_SECONDS = 7 * 24 * 3600
WeeklyHaul.MAX_PER_SALE = 5000 -- one sale never counts more kg than this (a bug or exploit cannot top the board alone)

function WeeklyHaul.week(now: number): number
	return math.floor(now / WeeklyHaul.WEEK_SECONDS)
end

function WeeklyHaul.clampKg(kg: number): number
	if kg ~= kg or kg <= 0 then
		return 0
	end
	return math.min(math.floor(kg), WeeklyHaul.MAX_PER_SALE)
end

export type Row = { userId: number, name: string, kg: number }

function WeeklyHaul.rowsOf(map: { [number]: Row }): { Row }
	local list = {}
	for _, r in map do
		table.insert(list, r)
	end
	return list
end

-- Highest kg first; ties go to the lower userId so the order never flickers.
function WeeklyHaul.top(rows: { Row }, n: number?): { Row }
	local list = table.clone(rows)
	table.sort(list, function(a, b)
		if a.kg ~= b.kg then
			return a.kg > b.kg
		end
		return a.userId < b.userId
	end)
	local out = {}
	for i = 1, math.min(n or WeeklyHaul.TOP_N, #list) do
		out[i] = list[i]
	end
	return out
end

return WeeklyHaul
