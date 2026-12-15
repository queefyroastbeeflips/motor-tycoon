--!strict
-- C96 Car Show (flag carShow): ranks garages by cosmetic score. Pure and read-only; pays nothing.
local CarShow = {}

export type Entry = { name: string, userId: number, score: number }

CarShow.TOP_N = 5
CarShow.PER_PAINT = 10 -- points per unlocked paint
CarShow.PER_ITEM = 5 -- points per owned display item

-- Score from counts; negative or NaN counts score 0.
function CarShow.score(paints: number, items: number): number
	local p = if paints == paints and paints > 0 then math.floor(paints) else 0
	local i = if items == items and items > 0 then math.floor(items) else 0
	return p * CarShow.PER_PAINT + i * CarShow.PER_ITEM
end

-- Top N by score, ties broken by lower userId (stable, same on every server). Does not change the input.
function CarShow.top(entries: { Entry }): { Entry }
	local copy: { Entry } = table.clone(entries)
	table.sort(copy, function(a: Entry, b: Entry)
		if a.score ~= b.score then
			return a.score > b.score
		end
		return a.userId < b.userId
	end)
	local out: { Entry } = {}
	for i = 1, math.min(CarShow.TOP_N, #copy) do
		out[i] = copy[i]
	end
	return out
end

return CarShow
