--!strict
-- Rolls (docs/DESIGN/ROLLS_AUCTION_PREMIUM.md). Odds live here so what is shown and what is rolled are the same
-- numbers. Percentages in a row add up to 100. All TEST VALUES.

local PartCatalog = require(script.Parent.PartCatalog)

local Rolls = {}

export type Crate = {
	name: string,
	price: number, -- Gold Bolts
	odds: { number }, -- percent of Common .. Legendary
	pityAt: number, -- this many rolls without a top outcome, counting this one, makes it certain
	pityFloor: number, -- lowest rarity that counts as a top outcome
}

Rolls.CRATES = {
	Parts = {
		name = "Parts Crate",
		price = 5,
		odds = { 50, 30, 15, 4, 1 },
		pityAt = 20,
		pityFloor = 4,
	},
} :: { [string]: Crate }

-- The odds of the NEXT roll, pity included. pity = rolls so far without a top outcome.
function Rolls.odds(crate: Crate, pity: number): { number }
	if pity + 1 < crate.pityAt then
		return table.clone(crate.odds)
	end
	local top = 0
	for rarity = crate.pityFloor, #crate.odds do
		top += crate.odds[rarity]
	end
	local out = {}
	for rarity, percent in crate.odds do
		out[rarity] = if rarity >= crate.pityFloor then percent * 100 / top else 0
	end
	return out
end

-- r in [0, 1). Returns a rarity 1..5.
function Rolls.pick(odds: { number }, r: number): number
	local point, sum, last = r * 100, 0, 1
	for rarity, percent in odds do
		if percent > 0 then
			sum += percent
			last = rarity
			if point < sum then
				return rarity
			end
		end
	end
	return last
end

function Rolls.nextPity(crate: Crate, pity: number, rarity: number): number
	return if rarity >= crate.pityFloor then 0 else pity + 1
end

-- The parts a crate can hold, each equally likely, sorted so the order never depends on table iteration.
function Rolls.parts(): { string }
	local ids = {}
	for id in PartCatalog.byId do
		table.insert(ids, id)
	end
	table.sort(ids)
	return ids
end

-- The lines a screen must show before a roll.
function Rolls.describe(crate: Crate, pity: number): { string }
	local lines = {}
	for rarity, percent in Rolls.odds(crate, pity) do
		table.insert(lines, string.format("%s: %.2f%%", PartCatalog.RARITY_NAMES[rarity], percent))
	end
	local count = #Rolls.parts()
	table.insert(
		lines,
		string.format("Which part: each of the %d parts is %.3f%%.", count, 100 / count)
	)
	local parts = {}
	for condition, percent in PartCatalog.CONDITION_ODDS do
		table.insert(
			parts,
			string.format("%s %d%%", PartCatalog.CONDITION_NAMES[condition], percent)
		)
	end
	table.insert(lines, "Condition: " .. table.concat(parts, ", "))
	table.insert(
		lines,
		string.format(
			"Guarantee: after %d rolls in a row below %s, the next is %s or better. Yours is in %d.",
			crate.pityAt - 1,
			PartCatalog.RARITY_NAMES[crate.pityFloor],
			PartCatalog.RARITY_NAMES[crate.pityFloor],
			math.max(crate.pityAt - pity, 1)
		)
	)
	return lines
end

return Rolls
