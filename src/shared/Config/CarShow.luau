--!strict
-- C96 Car Show (flag carShow): ranks garages by cosmetic score. Pure and read-only; pays nothing.
local CarShow = {}

export type Entry = { name: string, userId: number, score: number }

CarShow.TOP_N = 5
CarShow.PER_PAINT = 10 -- points per unlocked paint
CarShow.PER_ITEM = 5 -- points per owned display item

CarShow.MAX_PAINTS = 40 -- C105 anti-cheese: counts above these caps score nothing more
CarShow.MAX_ITEMS = 60
CarShow.MIN_TIER = 1 -- a fresh account cannot enter the ranking

-- Whether a player may appear on the board at all.
function CarShow.eligible(tier: number): boolean
	return tier == tier and tier >= CarShow.MIN_TIER
end

-- Score from counts; negative or NaN counts score 0.
function CarShow.score(paints: number, items: number): number
	local p = if paints == paints and paints > 0
		then math.min(CarShow.MAX_PAINTS, math.floor(paints))
		else 0
	local i = if items == items and items > 0
		then math.min(CarShow.MAX_ITEMS, math.floor(items))
		else 0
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

-- C154: paints a player can use: free colors, plus those whose discovery key is set or Codex count is met.
function CarShow.paintCount(
	colors: { any },
	discoveries: { [string]: boolean },
	codexEntries: number
): number
	local n = 0
	for _, c in colors do
		local okDisc = c.requiresDiscovery == nil or discoveries[c.requiresDiscovery] == true
		local okEntries = c.requiresEntries == nil or codexEntries >= c.requiresEntries
		if okDisc and okEntries then
			n += 1
		end
	end
	return n
end

-- One line per ranked garage, "1. Name - 120". Empty list gives one placeholder line.
function CarShow.boardLines(top: { Entry }): { string }
	if #top == 0 then
		return { "No garages ranked yet" }
	end
	local out: { string } = {}
	for i, e in top do
		out[i] = i .. ". " .. e.name .. " - " .. e.score
	end
	return out
end

return CarShow
