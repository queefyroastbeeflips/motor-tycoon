--!strict
-- Recipes (BUILD_QUEUE_V2 V2-11): truck upgrades built from wreck parts. Data and pure functions only.
-- Design: docs/DESIGN/ROUTES_AND_RECIPES.md section 6. All numbers are TEST VALUES.
-- Only the recipes whose features and parts exist are listed: winches wait for V2-12, Torch Mk2 needs an
-- electrical part the catalog does not have, and the magnet crane is not built.

local PartCatalog = require(script.Parent.PartCatalog)

export type Recipe = {
	id: string,
	name: string,
	blurb: string,
	coins: number,
	materials: { [string]: number },
	partCount: number,
	partText: string,
	minRarity: number,
	truckPart: string?, -- id in Config/Parts that this unlocks
	perTruck: boolean?, -- applies to the one truck you have out
}

export type Candidate = { uid: number, defId: string, rarity: number }

local Recipes = {}

Recipes.BED_BONUS_PERCENT = 25

Recipes.LIST = {
	{
		id = "ApexBuild",
		name = "Build an Apex Engine",
		blurb = "The fastest engine for half the money, if you can find the heart of one.",
		coins = 6000,
		materials = {},
		partCount = 1,
		partText = "1 Rare or better engine",
		minRarity = 3,
		truckPart = "ApexEngine",
	},
	{
		id = "BigBed",
		name = "Bigger Bed",
		blurb = "This truck carries 25 percent more weight.",
		coins = 0,
		materials = { SteelBundle = 6 },
		partCount = 2,
		partText = "2 doors",
		minRarity = 1,
		perTruck = true,
	},
} :: { Recipe }

function Recipes.byId(id: string): Recipe?
	for _, recipe in Recipes.LIST do
		if recipe.id == id then
			return recipe
		end
	end
	return nil
end

-- The unlocks key that says a per-truck recipe is on this truck.
function Recipes.truckKey(id: string, vehicleId: string): string
	return "recipe_" .. id .. "_" .. vehicleId
end

function Recipes.accepts(recipe: Recipe, defId: string, rarity: number): boolean
	local entry = PartCatalog.byId[defId]
	if not entry or rarity < recipe.minRarity then
		return false
	end
	if recipe.id == "ApexBuild" then
		return entry.category == "Engine"
	elseif recipe.id == "BigBed" then
		return string.find(defId, "_door", 1, true) ~= nil
	end
	return false
end

-- The parts a craft would use up: the least rare ones that qualify. nil when there are not enough.
function Recipes.pick(recipe: Recipe, candidates: { Candidate }): { Candidate }?
	local fitting: { Candidate } = {}
	for _, candidate in candidates do
		if Recipes.accepts(recipe, candidate.defId, candidate.rarity) then
			table.insert(fitting, candidate)
		end
	end
	if #fitting < recipe.partCount then
		return nil
	end
	table.sort(fitting, function(a, b)
		if a.rarity ~= b.rarity then
			return a.rarity < b.rarity
		end
		return a.uid < b.uid
	end)
	local out = {}
	for i = 1, recipe.partCount do
		out[i] = fitting[i]
	end
	return out
end

-- Extra weight a truck with the bigger bed carries.
function Recipes.bedBonus(
	unlocks: { [string]: boolean },
	vehicleId: string,
	maxCargoWeight: number
): number
	if unlocks[Recipes.truckKey("BigBed", vehicleId)] ~= true then
		return 0
	end
	return maxCargoWeight * Recipes.BED_BONUS_PERCENT // 100
end

return Recipes
