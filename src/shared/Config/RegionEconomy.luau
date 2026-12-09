--!strict
-- RegionEconomy (docs/ECONOMY_CHECK.md E3): how rich each region's salvage is, and the extra region materials it
-- carries. Pure data and functions, shared so tests and any future UI read the same numbers.
-- richness multiplies the COMMON rewards of anything stripped in that region (rare finds are never scaled), on top of
-- the tool yield for wrecks. The region is where the object spawned (attribute SpawnRegion), so a wreck towed home
-- keeps its region's value. Starting values come from tools/planner/pace_model.py; tune with the [Pace] log.

local Regions = require(script.Parent.Regions)

local RegionEconomy = {}

-- Region ids match Config/Regions; "Wilderness" is open country (Lake Rust and the roads between regions).
RegionEconomy.RICHNESS = {
	Westfield = 1.0,
	Wilderness = 1.5,
	OpenCountry = 1.5, -- salvage spot zones outside the regions (World/SalvageSpots)
	LakeRust = 2.5,
	Ironworks = 4.5,
	PineRidge = 3.1,
	CrusherQuarry = 3.5,
	OldSmokey = 3.9,
	Dustbowl = 1.4,
	Bogwater = 0.95,
	WhiteoutValley = 0.95,
} :: { [string]: number }

-- Extra common materials added to an object's rewards when stripped in that region: { material = { min, max } }.
-- Only materials that exist in Config/Materials go here; Brass, Catalytic Converters and Battery Cells arrive with
-- their regions (ECONOMY_CHECK E7).
RegionEconomy.EXTRAS = {
	PineRidge = {
		CarWreck = { Aluminium = { 2, 4 } },
		Appliance = { Aluminium = { 1, 1 } },
	},
} :: { [string]: { [string]: { [string]: { number } } } }

-- Salvage types that count as wrecks for the tool yield (ECONOMY_CHECK E1: every wreck, not only three of them).
RegionEconomy.WRECKS = {
	CarWreck = true,
	PileupWreck = true,
	NightWreck = true,
	StormWreck = true,
	GhostWreck = true,
	RadioWreck = true,
} :: { [string]: boolean }

-- Areas behind the frontier barrier (World/Frontier): the spawner fills their spots only once FrontierOpen is true.
RegionEconomy.FRONTIER = {
	CrusherQuarry = true,
	OldSmokey = true,
	Dustbowl = true,
	Bogwater = true,
	WhiteoutValley = true,
} :: { [string]: boolean }

-- Small-object mix for spot zones that have no RegionLoot table (open country, Lake Rust).
RegionEconomy.SMALL_FALLBACK =
	{ Appliance = 35, MetalCrate = 40, ElectricalCabinet = 25 } :: { [string]: number }

-- Picks a small salvage type for a Small spot from a RegionLoot table (wrecks are left out; Wreck spots hold those).
-- `r` is a number in [0, 1). Sorted order so a seeded roll gives the same pick on every server.
function RegionEconomy.pickSmall(weights: { [string]: number }?, r: number): string
	local source = weights or RegionEconomy.SMALL_FALLBACK
	local ids: { string } = {}
	local total = 0
	for id, w in source do
		if not RegionEconomy.WRECKS[id] and w > 0 then
			table.insert(ids, id)
			total += w
		end
	end
	if total <= 0 then
		return RegionEconomy.pickSmall(RegionEconomy.SMALL_FALLBACK, r)
	end
	table.sort(ids)
	local target = r * total
	local running = 0
	for _, id in ids do
		running += source[id]
		if target < running then
			return id
		end
	end
	return ids[#ids]
end

-- Which salvage type a spot holds: a Car Wreck on a Wreck spot, else a pick from the region's small mix.
function RegionEconomy.spotType(
	_region: string, -- kept so callers read naturally; the loot table already carries the region's mix
	kind: unknown,
	lootTable: { [string]: number }?,
	r: number
): string
	if kind == "Wreck" then
		return "CarWreck"
	end
	return RegionEconomy.pickSmall(lootTable, r)
end

-- Whether a spot's region is open to players (frontier areas need the frontier open).
function RegionEconomy.spotOpen(region: string, frontierOpen: boolean): boolean
	if not RegionEconomy.FRONTIER[region] then
		return true
	end
	return Regions.areaOpen(region, frontierOpen)
end

function RegionEconomy.richness(regionId: string?): number
	return RegionEconomy.RICHNESS[regionId or "Wilderness"] or 1
end

-- Adds the region's extra materials for this object type to `rewards`. `roll(min, max)` picks a whole number
-- (math.random in the game, a fixed function in tests).
function RegionEconomy.addExtras(
	regionId: string?,
	objectType: string,
	rewards: { [string]: number },
	roll: (number, number) -> number
)
	local byType = RegionEconomy.EXTRAS[regionId or "Wilderness"]
	local extras = byType and byType[objectType]
	if not extras then
		return
	end
	for material, range in extras do
		local n = roll(range[1], range[2])
		if n > 0 then
			rewards[material] = (rewards[material] or 0) + n
		end
	end
end

-- The multiplier on common rewards: tool yield (wrecks only) times the region's richness.
function RegionEconomy.factor(regionId: string?, objectType: string, toolYield: number): number
	local yield = if RegionEconomy.WRECKS[objectType] then toolYield else 1
	return yield * RegionEconomy.richness(regionId)
end

return RegionEconomy
