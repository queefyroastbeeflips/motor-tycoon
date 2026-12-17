--!strict
-- C181: weekly leaderboard helpers (pure). Ranks players on the server by what they earned this week.
-- Ties break by lower name so the order never flickers. Trophy cosmetic is not part of this step.
local WeeklyBoard = {}

export type Entry = { name: string, gain: number }

WeeklyBoard.SIZE = 3

function WeeklyBoard.top(entries: { Entry }): { Entry }
	local list: { Entry } = {}
	for _, e in entries do
		if e.gain == e.gain and e.gain > 0 then
			table.insert(list, e)
		end
	end
	table.sort(list, function(a, b)
		if a.gain ~= b.gain then
			return a.gain > b.gain
		end
		return a.name < b.name
	end)
	local out: { Entry } = {}
	for i = 1, math.min(WeeklyBoard.SIZE, #list) do
		out[i] = list[i]
	end
	return out
end

function WeeklyBoard.lines(top: { Entry }): { string }
	if #top == 0 then
		return { "Nobody has earned this week yet" }
	end
	local out: { string } = {}
	for i, e in top do
		out[i] = string.format("%d. %s - $%d", i, e.name, math.floor(e.gain))
	end
	return out
end

return WeeklyBoard
