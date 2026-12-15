--!strict
-- PartRoutes (BUILD_QUEUE_V2 V2-2): what each wreck part could be used for, as data plus pure functions.
-- Design: docs/DESIGN/ROUTES_AND_RECIPES.md sections 1, 2, 5, 6 and 8. All numbers are TEST VALUES.
-- Read only: nothing here pays, takes or stores anything. The server builds the rows the route panel shows.

local PartCatalog = require(script.Parent.PartCatalog)
local Materials = require(script.Parent.Materials)

export type Row = {
	name: string,
	rarity: number,
	condition: number,
	sell: number,
	refine: number,
	yields: string,
	neededFor: { string },
}

local PartRoutes = {}

-- What shredding one part gives. Rarity and condition are lost, so they do not change the yield.
PartRoutes.YIELDS = {
	compact_hood = { SteelSheet = 1, MixedScrap = 1 },
	compact_door = { SteelSheet = 1 },
	compact_engine = { SteelSheet = 3, MixedScrap = 1 },
	compact_wheels = { SteelSheet = 1, MixedScrap = 2 },
	compact_glass = { MixedScrap = 3 },
	compact_scrap = { MixedScrap = 2 },
	sedan_hood = { SteelSheet = 1, MixedScrap = 2 },
	sedan_door = { SteelSheet = 1, MixedScrap = 1 },
	sedan_engine = { SteelSheet = 2, CopperWire = 1, MixedScrap = 1 },
	sedan_wheels = { SteelSheet = 2 },
	sedan_glass = { MixedScrap = 3 },
	sedan_seats = { MixedScrap = 5 },
	sedan_trunk = { SteelSheet = 1, MixedScrap = 1 },
	suv_hood = { SteelSheet = 2 },
	suv_door = { SteelSheet = 1, MixedScrap = 1 },
	suv_engine = { SteelSheet = 4, CopperWire = 1, MixedScrap = 1 },
	suv_wheels = { SteelSheet = 3 },
	suv_glass = { MixedScrap = 5 },
	suv_seats = { CopperWire = 1, MixedScrap = 1 },
	suv_roof = { SteelSheet = 1, MixedScrap = 2 },
	van_glass = { MixedScrap = 5 },
	van_door = { SteelSheet = 1, MixedScrap = 1 },
	van_panels = { SteelSheet = 2, MixedScrap = 1 },
	van_wheels = { SteelSheet = 3 },
	van_frame = { SteelSheet = 3 },
	van_engine = { SteelSheet = 4, CopperWire = 1, MixedScrap = 1 },
	pickup_door = { SteelSheet = 1, MixedScrap = 1 },
	pickup_hood = { SteelSheet = 2 },
	pickup_panels = { SteelSheet = 2, MixedScrap = 1 },
	pickup_wheels = { SteelSheet = 3 },
	pickup_frame = { SteelSheet = 3 },
	pickup_engine = { SteelSheet = 4, CopperWire = 1, MixedScrap = 1 },
	bus_glass = { MixedScrap = 7 },
	bus_door = { SteelSheet = 2 },
	bus_seats = { CopperWire = 2, MixedScrap = 2 },
	bus_roof = { SteelSheet = 3, MixedScrap = 2 },
	bus_wheels = { SteelSheet = 4 },
	bus_frame = { SteelSheet = 5, MixedScrap = 2 },
	bus_engine = { SteelSheet = 8, CopperWire = 2, MixedScrap = 1 },
	classic_trim = { SteelSheet = 7 },
	classic_badge = { CopperWire = 8 },
	classic_interior = { CopperWire = 4, MixedScrap = 1 },
	classic_panels = { SteelSheet = 8, MixedScrap = 2 },
	classic_frame = { SteelSheet = 7 },
	classic_engine = { SteelSheet = 8, CopperWire = 2, MixedScrap = 2 },
	industrial_plate = { SteelSheet = 2, MixedScrap = 2 },
	industrial_coil = { CopperWire = 4 },
	industrial_frame = { SteelSheet = 7 },
	industrial_motor = { SteelSheet = 4, CopperWire = 3 },
	-- Cubes refine as steel: the raw sheets are worth the cube's price, pressing them adds 30%.
	cube_compact = { SteelSheet = 8 },
	cube_sedan = { SteelSheet = 12 },
	cube_suv = { SteelSheet = 18 },
	cube_van = { SteelSheet = 22 },
	cube_pickup = { SteelSheet = 24 },
	cube_bus = { SteelSheet = 52 },
	cube_classic = { SteelSheet = 36 },
	cube_industrial = { SteelSheet = 30 },
} :: { [string]: { [string]: number } }

local MATERIAL_ORDER = { "SteelSheet", "CopperWire", "MixedScrap" }
PartRoutes.MATERIAL_ORDER = MATERIAL_ORDER

-- Shredder batch sizes (ZONES doc section 3 times: 1, 3 and 6 minutes, +15% yield on a big batch).
PartRoutes.QUICK_PARTS, PartRoutes.QUICK_SECONDS = 4, 60
PartRoutes.NORMAL_PARTS, PartRoutes.NORMAL_SECONDS = 12, 180
PartRoutes.BIG_SECONDS, PartRoutes.BIG_BONUS_PERCENT = 360, 15

-- What a batch of parts gives and how long it takes. Parts with no yields are the caller's to leave out.
local EMPTY_YIELD: { [string]: number } = {}
local function yieldsOf(defId: string): { [string]: number }
	local byPart: { [string]: { [string]: number } } = PartRoutes.YIELDS
	return byPart[defId] or EMPTY_YIELD
end

function PartRoutes.shredBatch(defIds: { string }): ({ [string]: number }, number)
	local total: { [string]: number } = {}
	for _, defId in defIds do
		for materialId, quantity in yieldsOf(defId) do
			total[materialId] = (total[materialId] or 0) + quantity
		end
	end
	local seconds = PartRoutes.QUICK_SECONDS
	if #defIds > PartRoutes.NORMAL_PARTS then
		seconds = PartRoutes.BIG_SECONDS
		for materialId, quantity in total do
			total[materialId] = quantity + quantity * PartRoutes.BIG_BONUS_PERCENT // 100
		end
	elseif #defIds > PartRoutes.QUICK_PARTS then
		seconds = PartRoutes.NORMAL_SECONDS
	end
	return total, seconds
end

-- Coins one unit is worth after the press (a bundle is four units).
local function pressedValue(materialId: string): number
	local material = Materials[materialId]
	local bundle = material.processedInto and Materials[material.processedInto]
	return if bundle then bundle.rawValue / 4 else material.rawValue
end

function PartRoutes.refineValue(defId: string): number
	local total = 0
	for materialId, quantity in yieldsOf(defId) do
		total += pressedValue(materialId) * quantity
	end
	return math.floor(total + 0.5)
end

function PartRoutes.yieldText(defId: string): string
	local yields = yieldsOf(defId)
	local pieces = {}
	for _, materialId in MATERIAL_ORDER do
		local quantity = yields[materialId]
		if quantity then
			table.insert(pieces, quantity .. " " .. Materials[materialId].displayName)
		end
	end
	return table.concat(pieces, ", ")
end

-- Recipes this exact part qualifies for. Restore needs at least Worn; named upgrades have their own floors.
function PartRoutes.neededFor(defId: string, rarity: number, condition: number): { string }
	local entry = PartCatalog.byId[defId]
	local out: { string } = {}
	if not entry or entry.category == "Scrap" then
		return out
	end
	if entry.category == "Cube" then
		return { "Build ramp" }
	end
	local class = PartCatalog.classOf(defId) or "Sedan"
	if condition >= 2 then
		table.insert(out, "Restore " .. class)
	end
	if string.find(defId, "_door", 1, true) then
		table.insert(out, "Build door")
		table.insert(out, "Bigger bed")
	elseif string.find(defId, "_hood", 1, true) then
		table.insert(out, "Build garage door")
	elseif entry.category == "Glass" then
		table.insert(out, "Build window")
	elseif entry.category == "Engine" then
		if condition >= 3 then
			table.insert(out, "Steel cable")
		end
		if rarity >= 3 then
			table.insert(out, "Heavy winch")
		end
		if rarity >= 4 then
			table.insert(out, "Magnet crane")
		end
	end
	return out
end

function PartRoutes.row(defId: string, rarity: number, condition: number): Row?
	local entry = PartCatalog.byId[defId]
	if not entry then
		return nil
	end
	return {
		name = entry.name,
		rarity = rarity,
		condition = condition,
		sell = PartCatalog.value(defId, rarity, condition),
		refine = PartRoutes.refineValue(defId),
		yields = PartRoutes.yieldText(defId),
		neededFor = PartRoutes.neededFor(defId, rarity, condition),
	}
end

-- "Mint Sedan Engine, Rare, $108"
function PartRoutes.nameplate(row: Row): string
	if string.find(row.name, " Cube", 1, true) then
		return string.format("%s, $%d", row.name, row.sell) -- rarity and condition mean nothing on a cube
	end
	return string.format(
		"%s %s, %s, $%d",
		PartCatalog.CONDITION_NAMES[row.condition] or "?",
		row.name,
		PartCatalog.RARITY_NAMES[row.rarity] or "?",
		row.sell
	)
end

return PartRoutes
