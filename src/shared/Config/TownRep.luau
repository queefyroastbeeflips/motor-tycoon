--!strict
-- C76 town reputation. Each finished job (a sale) in a town earns one "favor". Favors are saved as booleans
-- discoveries["rep_<town>_<n>"] (no schema change, max MAX_FAVORS per town). Levels unlock perks; rewards are one-time
-- coins at each level. Test values.
local TownRep = {}

TownRep.MAX_FAVORS = 30
TownRep.MIN_SALE = 50 -- a sale under this coin value earns no favor (no farming with junk)
TownRep.TOWNS = { "Westfield", "Ironworks", "PineRidge" } :: { string }

TownRep.LEVELS = {
	{
		level = 1,
		favors = 5,
		money = 100,
		perk = "Local contacts: the town bulletin shows its jobs",
	},
	{
		level = 2,
		favors = 15,
		money = 400,
		perk = "Trusted: a rare wreck type spawns near the town",
	},
	{ level = 3, favors = 30, money = 1200, perk = "Town hero: a gear discount at the town shop" },
} :: { { level: number, favors: number, money: number, perk: string } }

function TownRep.isTown(id: string): boolean
	return table.find(TownRep.TOWNS, id) ~= nil
end

function TownRep.favorKey(town: string, n: number): string
	return string.format("rep_%s_%d", town, n)
end

function TownRep.levelKey(town: string, level: number): string
	return string.format("rep_%s_level_%d", town, level)
end

function TownRep.favors(discoveries: { [string]: boolean }, town: string): number
	local n = 0
	for i = 1, TownRep.MAX_FAVORS do
		if discoveries[TownRep.favorKey(town, i)] == true then
			n += 1
		end
	end
	return n
end

function TownRep.levelFor(favors: number): number
	local lv = 0
	for _, l in TownRep.LEVELS do
		if favors >= l.favors then
			lv = l.level
		end
	end
	return lv
end

function TownRep.earns(saleValue: number): boolean
	return saleValue == saleValue and saleValue >= TownRep.MIN_SALE
end

-- C186: perk list lines for the town panel. levels maps town -> reputation level (missing = 0).
-- One line per town: "Westfield  level 2/3  - Trusted: ..." (the best perk earned) or the next goal when none yet.
function TownRep.perkLines(levels: { [string]: number }): { string }
	local out = {}
	for _, town in TownRep.TOWNS do
		local lv = math.clamp(math.floor(levels[town] or 0), 0, #TownRep.LEVELS)
		local text
		if lv > 0 then
			text = TownRep.LEVELS[lv].perk
		else
			text = string.format(
				"%d favors to unlock: %s",
				TownRep.LEVELS[1].favors,
				TownRep.LEVELS[1].perk
			)
		end
		table.insert(out, string.format("%s  level %d/%d  - %s", town, lv, #TownRep.LEVELS, text))
	end
	return out
end

return TownRep
