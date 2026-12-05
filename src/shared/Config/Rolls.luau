--!strict
-- Rolls (docs/DESIGN/ROLLS_AUCTION_PREMIUM.md). Odds live here so what is shown and what is rolled are the same
-- numbers. Percentages in a row add up to 100. All TEST VALUES.

local PartCatalog = require(script.Parent.PartCatalog)

local Rolls = {}

export type Prize = { id: string, name: string }

export type Crate = {
	name: string,
	tab: string,
	price: number, -- Gold Bolts
	-- Percent per outcome, rarest last. Without items the outcomes are part rarities, Common .. Legendary.
	items: { Prize }?,
	odds: { number },
	pityAt: number, -- this many rolls without a top outcome, counting this one, makes it certain
	pityFloor: number, -- lowest rarity that counts as a top outcome
}

Rolls.CRATES = {
	Parts = {
		name = "Parts Crate",
		tab = "Parts",
		price = 5,
		odds = { 50, 30, 15, 4, 1 },
		pityAt = 20,
		pityFloor = 4,
	},
	Paint = {
		name = "Paint Crate",
		tab = "Paint",
		price = 3,
		items = {
			{ id = "paint_sandstorm", name = "Sandstorm" },
			{ id = "paint_olive", name = "Matte Olive" },
			{ id = "paint_candy", name = "Candy Apple" },
			{ id = "paint_chrome", name = "Chrome" },
		},
		odds = { 37.5, 37.5, 20, 5 },
		pityAt = 30,
		pityFloor = 4,
	},
} :: { [string]: Crate }

Rolls.ORDER = { "Parts", "Paint" } -- the order the screen shows them in

-- The name of outcome number i.
function Rolls.label(crate: Crate, i: number): string
	local items = crate.items
	return if items then items[i].name else PartCatalog.RARITY_NAMES[i]
end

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

-- r in [0, 1). Returns the number of the outcome.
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
-- Crusher cubes are left out: they are always Common and Good.
function Rolls.parts(): { string }
	local ids = {}
	for id, part in PartCatalog.byId do
		if part.category ~= "Cube" then
			table.insert(ids, id)
		end
	end
	table.sort(ids)
	return ids
end

-- The lines a screen must show before a roll.
function Rolls.describe(crate: Crate, pity: number): { string }
	local lines = {}
	for i, percent in Rolls.odds(crate, pity) do
		table.insert(lines, string.format("%s: %.2f%%", Rolls.label(crate, i), percent))
	end
	if crate.items then
		table.insert(lines, "You can get a colour you already own.")
	else
		local count = #Rolls.parts()
		table.insert(
			lines,
			string.format("Which part: each of the %d parts is %.3f%%.", count, 100 / count)
		)
		local conditions = {}
		for condition, percent in PartCatalog.CONDITION_ODDS do
			table.insert(
				conditions,
				string.format("%s %d%%", PartCatalog.CONDITION_NAMES[condition], percent)
			)
		end
		table.insert(lines, "Condition: " .. table.concat(conditions, ", "))
	end
	table.insert(
		lines,
		string.format(
			"Guaranteed %s or better every %d rolls. Next in %d or fewer.",
			Rolls.label(crate, crate.pityFloor),
			crate.pityAt,
			math.max(crate.pityAt - pity, 1)
		)
	)
	return lines
end

return Rolls
