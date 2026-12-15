--!strict
-- C68 weekly stuck-truck rescue board rules. Pure helpers; WeeklyRescueService keeps the numbers. Never pays coins:
-- the prize is a name on the board. Counts finished winch recoveries, one per job, so it cannot be farmed by volume
-- alone (the winch job already has its own respawn timer).
local WeeklyRescue = {}

WeeklyRescue.TOP_N = 10
WeeklyRescue.WEEK_SECONDS = 7 * 24 * 3600
WeeklyRescue.MAX_PER_CALL = 3 -- one report never counts more than this

function WeeklyRescue.week(now: number): number
	return math.floor(now / WeeklyRescue.WEEK_SECONDS)
end

function WeeklyRescue.clamp(count: number): number
	if count ~= count or count <= 0 then
		return 0
	end
	return math.min(math.floor(count), WeeklyRescue.MAX_PER_CALL)
end

export type Row = { userId: number, name: string, rescues: number }

function WeeklyRescue.rowsOf(map: { [number]: Row }): { Row }
	local list = {}
	for _, r in map do
		table.insert(list, r)
	end
	return list
end

-- Most rescues first; ties go to the lower userId so the order never flickers.
function WeeklyRescue.top(rows: { Row }, n: number?): { Row }
	local list = table.clone(rows)
	table.sort(list, function(a, b)
		if a.rescues ~= b.rescues then
			return a.rescues > b.rescues
		end
		return a.userId < b.userId
	end)
	local out = {}
	for i = 1, math.min(n or WeeklyRescue.TOP_N, #list) do
		out[i] = list[i]
	end
	return out
end

-- "Name:count|Name:count" for the board attribute.
function WeeklyRescue.encode(rows: { Row }): string
	local parts = {}
	for _, r in WeeklyRescue.top(rows) do
		table.insert(parts, r.name .. ":" .. r.rescues)
	end
	return table.concat(parts, "|")
end

return WeeklyRescue
