--!strict
-- PartCatalog (BUILD_QUEUE_V2 V2-0): wreck parts, rarity and condition, as data plus pure functions.
-- Design: docs/DESIGN/PARTS_AND_RARITY.md. All numbers are TEST VALUES. Nothing in the game uses this yet.
-- Config/Parts is a different thing (truck upgrades). Rolls must only ever happen on the server.
-- Check in Studio: run tools/part_catalog_check.luau in the command bar.

export type PartDef = {
	id: string,
	name: string,
	category: string,
	weight: number,
	baseValue: number,
}

-- Anything with Random's NextNumber(); pass Random.new(seed) to repeat a roll.
export type Rng = { NextNumber: (any) -> number }

local PartCatalog = {}

PartCatalog.RARITY_NAMES = { "Common", "Uncommon", "Rare", "Epic", "Legendary" }
PartCatalog.RARITY_VALUE = { 1, 1.8, 3.5, 8, 25 }
PartCatalog.CONDITION_NAMES = { "Rusty", "Worn", "Good", "Mint" }
PartCatalog.CONDITION_VALUE = { 0.6, 0.85, 1, 1.4 }

-- Percent chance of Common, Uncommon, Rare, Epic, Legendary for each source tier. Each row adds up to 100.
PartCatalog.ODDS = {
	A = { 80, 17, 2.7, 0.28, 0.02 },
	B = { 68, 24, 6.5, 1.3, 0.2 },
	C = { 55, 28, 13, 3.5, 0.5 },
	D = { 20, 35, 30, 13, 2 },
	E = { 50, 30, 15, 4.5, 0.5 },
}

PartCatalog.CONDITION_ODDS = { 30, 35, 25, 10 }
PartCatalog.RAIN_RUST_SHIFT = 10 -- points moved from Good to Rusty while it rains

-- After this many strips in a row without Rare or better, the Rare chance is raised by half until one drops.
PartCatalog.PITY_STRIPS = 25
PartCatalog.PITY_MULT = 1.5

local function def(
	id: string,
	name: string,
	category: string,
	weight: number,
	baseValue: number
): PartDef
	return { id = id, name = name, category = category, weight = weight, baseValue = baseValue }
end

local list: { PartDef } = {
	def("compact_hood", "Compact Hood", "Body", 8, 6),
	def("compact_door", "Compact Door", "Body", 7, 5),
	def("compact_engine", "Compact Engine", "Engine", 22, 16),
	def("compact_wheels", "Compact Wheel Set", "Wheel", 14, 8),
	def("compact_glass", "Compact Glass", "Glass", 5, 4),
	def("compact_scrap", "Loose Scrap", "Scrap", 6, 3),

	def("sedan_hood", "Sedan Hood", "Body", 10, 8),
	def("sedan_door", "Sedan Door", "Body", 9, 6),
	def("sedan_engine", "Sedan Engine", "Engine", 30, 22),
	def("sedan_wheels", "Sedan Wheel Set", "Wheel", 18, 10),
	def("sedan_glass", "Sedan Glass", "Glass", 6, 5),
	def("sedan_seats", "Sedan Seats", "Interior", 12, 7),
	def("sedan_trunk", "Sedan Trunk Lid", "Body", 9, 6),

	def("suv_hood", "SUV Hood", "Body", 13, 10),
	def("suv_door", "SUV Door", "Body", 11, 6),
	def("suv_engine", "SUV Engine", "Engine", 42, 30),
	def("suv_wheels", "SUV Wheel Set", "Wheel", 24, 14),
	def("suv_glass", "SUV Glass", "Glass", 9, 8),
	def("suv_seats", "SUV Seats", "Interior", 18, 10),
	def("suv_roof", "SUV Roof", "Body", 20, 8),
}

-- V2-6: what the Car Crusher makes from a stripped shell. Values are ROUTES doc section 3; weights are about a third
-- of the wreck. A cube is an ordinary part (carry, load, store, sell, shred), always Common and Good, so it is worth
-- exactly its listed value. Only Sedan wrecks exist today.
PartCatalog.CUBE_CONDITION = 3
table.insert(list, def("cube_compact", "Compact Cube", "Cube", 22, 40))
table.insert(list, def("cube_sedan", "Sedan Cube", "Cube", 36, 60))
table.insert(list, def("cube_suv", "SUV Cube", "Cube", 56, 90))
table.insert(list, def("cube_van", "Van Cube", "Cube", 65, 110))
table.insert(list, def("cube_pickup", "Pickup Cube", "Cube", 70, 120))
table.insert(list, def("cube_bus", "Bus Cube", "Cube", 150, 260))
table.insert(list, def("cube_classic", "Classic Cube", "Cube", 40, 180))
table.insert(list, def("cube_industrial", "Industrial Cube", "Cube", 90, 150))

PartCatalog.byId = {} :: { [string]: PartDef }
for _, entry in list do
	PartCatalog.byId[entry.id] = entry
end

-- What one stripped wreck of each class gives, in strip order (a part listed twice drops twice).
PartCatalog.CLASSES = {
	Compact = {
		steps = 3,
		parts = {
			"compact_scrap",
			"compact_glass",
			"compact_door",
			"compact_door",
			"compact_hood",
			"compact_wheels",
			"compact_engine",
		},
	},
	Sedan = {
		steps = 4,
		parts = {
			"sedan_glass",
			"sedan_door",
			"sedan_door",
			"sedan_hood",
			"sedan_trunk",
			"sedan_seats",
			"sedan_wheels",
			"sedan_engine",
		},
	},
	SUV = {
		steps = 5,
		parts = {
			"suv_glass",
			"suv_door",
			"suv_door",
			"suv_door",
			"suv_door",
			"suv_hood",
			"suv_roof",
			"suv_seats",
			"suv_wheels",
			"suv_engine",
		},
	},
}

local function pick(odds: { number }, rng: Rng): number
	local total = 0
	for _, chance in odds do
		total += chance
	end
	local roll = rng:NextNumber() * total
	for index, chance in odds do
		roll -= chance
		if roll < 0 then
			return index
		end
	end
	return #odds
end

-- Rarity 1..5. pity = strips since the last Rare or better. shift = whole steps up (a mutation gives 1).
function PartCatalog.rollRarity(tier: string, pity: number, rng: Rng, shift: number?): number
	local row = PartCatalog.ODDS[tier] or PartCatalog.ODDS.A
	local odds = table.clone(row)
	if pity >= PartCatalog.PITY_STRIPS then
		local extra = math.min(odds[3] * (PartCatalog.PITY_MULT - 1), odds[1])
		odds[3] += extra
		odds[1] -= extra
	end
	return math.clamp(pick(odds, rng) + (shift or 0), 1, #PartCatalog.RARITY_NAMES)
end

-- The pity counter after a part of this rarity.
function PartCatalog.nextPity(pity: number, rarity: number): number
	return if rarity >= 3 then 0 else pity + 1
end

-- Condition 1..4. rain makes Rusty more likely; a barn find moves one step towards Good.
function PartCatalog.rollCondition(rng: Rng, rain: boolean?, barn: boolean?): number
	local odds = table.clone(PartCatalog.CONDITION_ODDS)
	if rain then
		odds[1] += PartCatalog.RAIN_RUST_SHIFT
		odds[3] -= PartCatalog.RAIN_RUST_SHIFT
	end
	local condition = pick(odds, rng)
	if barn and condition < 3 then
		condition += 1
	end
	return condition
end

-- Coins one part is worth; 0 for anything unknown, so a bad saved record can never pay out.
function PartCatalog.value(defId: string, rarity: number, condition: number): number
	local entry = PartCatalog.byId[defId]
	local rarityMult = PartCatalog.RARITY_VALUE[rarity]
	local conditionMult = PartCatalog.CONDITION_VALUE[condition]
	if not entry or not rarityMult or not conditionMult then
		return 0
	end
	return math.floor(entry.baseValue * rarityMult * conditionMult + 0.5)
end

return PartCatalog
