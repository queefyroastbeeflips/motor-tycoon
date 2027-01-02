--!strict
-- Shared icon sheet atlas and semantic card helpers for Shop and Parts screens (G10).
-- Sheet layout matches tools/art/make_icons.py (7 columns x 5 rows of 256x256 PNG tiles in assets/ui/icons/icons_sheet.png).
-- Parker fills SHEET_ID after uploading assets/ui/icons/icons_sheet.png in Roblox Studio Asset Manager.
local UiKit = require(script.Parent:WaitForChild("UiKit"))

local IconSheet = {}

IconSheet.SHEET_ID = "" -- e.g. "rbxassetid://..." once assets/ui/icons/icons_sheet.png is uploaded
IconSheet.TILE_SIZE = 256
IconSheet.COLS = 7

export type TileCoord = { col: number, row: number }

IconSheet.TILES = {
	Engine = { col = 0, row = 0 },
	Door = { col = 1, row = 0 },
	Hood = { col = 2, row = 0 },
	Wheel = { col = 3, row = 0 },
	Glass = { col = 4, row = 0 },
	Seats = { col = 5, row = 0 },
	SteelSheet = { col = 6, row = 0 },
	CopperWire = { col = 0, row = 1 },
	Bundle = { col = 1, row = 1 },
	Cube = { col = 2, row = 1 },
	Coins = { col = 3, row = 1 },
	Gear = { col = 4, row = 1 },
	MixedScrap = { col = 5, row = 1 },
	Aluminium = { col = 6, row = 1 },
	CopperBundle = { col = 0, row = 2 },
	AluminiumBundle = { col = 1, row = 2 },
	ChromeTrim = { col = 2, row = 2 },
	GoldWire = { col = 3, row = 2 },
	VintageBadge = { col = 4, row = 2 },
	SpectralChrome = { col = 5, row = 2 },
	Bed = { col = 6, row = 2 },
	Bumper = { col = 0, row = 3 },
	Rack = { col = 1, row = 3 },
	Frame = { col = 2, row = 3 },
	Electrical = { col = 3, row = 3 },
	Torch = { col = 4, row = 3 },
	Winch = { col = 5, row = 3 },
	Bolts = { col = 6, row = 3 },
	RecoveryBuggy = { col = 0, row = 4 },
	HeavyWrecker = { col = 1, row = 4 },
	RollbackWrecker = { col = 2, row = 4 },
	DumpTruck = { col = 3, row = 4 },
	DuneBuggy = { col = 4, row = 4 },
} :: { [string]: TileCoord }

local FALLBACK_TAG: { [string]: string } = {
	Engine = "ENG",
	Door = "DOR",
	Hood = "HOD",
	Wheel = "TIR",
	Glass = "GLS",
	Seats = "SET",
	SteelSheet = "CNV",
	CopperWire = "WIR",
	Bundle = "BND",
	Cube = "PRS",
	Coins = "CSH",
	Gear = "MCH",
	MixedScrap = "SCR",
	Aluminium = "ALU",
	CopperBundle = "CBD",
	AluminiumBundle = "ABD",
	ChromeTrim = "TRM",
	GoldWire = "GLD",
	VintageBadge = "BDG",
	SpectralChrome = "SPC",
	Bed = "BED",
	Bumper = "BMP",
	Rack = "RCK",
	Frame = "FRK",
	Electrical = "DET",
	Torch = "CUT",
	Winch = "WIN",
	Bolts = "ITM",
	RecoveryBuggy = "BUG",
	HeavyWrecker = "WRK",
	RollbackWrecker = "RBK",
	DumpTruck = "DMP",
	DuneBuggy = "DUN",
}

local SLOT_ICON: { [string]: string } = {
	tires = "Wheel",
	engine = "Engine",
	bed = "Bed",
	bumper = "Bumper",
	rack = "Rack",
}

local PART_ICON: { [string]: string } = {
	StreetTires = "Wheel",
	AllTerrainTires = "Wheel",
	MudTires = "Wheel",
	MonsterTires = "Wheel",
	StockEngine = "Engine",
	TunedEngine = "Engine",
	TurboEngine = "Engine",
	ApexEngine = "Engine",
	V8MonsterEngine = "Engine",
	StockBed = "Bed",
	HaulerBed = "Bed",
	HeavyBed = "Bed",
	StockBumper = "Bumper",
	BullBar = "Bumper",
	WinchBumper = "Winch",
	NoRack = "Rack",
	RoofRack = "Rack",
	LightBar = "Electrical",
}

local BADGE_ICON: { [string]: { tile: string, tag: string } } = {
	welcome = { tile = "VintageBadge", tag = "WL" },
	first_paycheck = { tile = "Coins", tag = "$1" },
	wheels = { tile = "Wheel", tag = "TRK" },
	tool_time = { tile = "Torch", tag = "TOL" },
	open_for_business = { tile = "Gear", tag = "MCH" },
	tier_1 = { tile = "VintageBadge", tag = "T1" },
	tier_2 = { tile = "VintageBadge", tag = "T2" },
	tier_3 = { tile = "VintageBadge", tag = "T3" },
	tier_4 = { tile = "VintageBadge", tag = "T4" },
	tier_5 = { tile = "VintageBadge", tag = "T5" },
	lucky_find = { tile = "ChromeTrim", tag = "RAR" },
	purple_haze = { tile = "SpectralChrome", tag = "EPC" },
	gold_rush = { tile = "GoldWire", tag = "LGD" },
	tow_pro = { tile = "Winch", tag = "TOW" },
	night_shift = { tile = "Electrical", tag = "NGT" },
	storm_chaser = { tile = "Torch", tag = "STM" },
	i_believe = { tile = "SpectralChrome", tag = "GHO" },
	tuned_in = { tile = "Electrical", tag = "RAD" },
	grave_digger = { tile = "Hood", tag = "DIG" },
	barn_finder = { tile = "Door", tag = "BRN" },
	team_player = { tile = "Bed", tag = "CNV" },
	week_warrior = { tile = "Coins", tag = "7D" },
	rush_hour = { tile = "Engine", tag = "RSH" },
	bookworm = { tile = "MixedScrap", tag = "CDX" },
	full_load = { tile = "Bundle", tag = "90%" },
	combo_king = { tile = "Cube", tag = "x10" },
	sky_high = { tile = "Bumper", tag = "150" },
	last_hauler = { tile = "Winch", tag = "END" },
	rescuer = { tile = "Winch", tag = "RES" },
	good_neighbour = { tile = "Door", tag = "NBR" },
	story_start = { tile = "MixedScrap", tag = "QST" },
	skilled = { tile = "Gear", tag = "SKL" },
	crew_boss = { tile = "Frame", tag = "CRW" },
}

local PASS_KIND_ICON: { [string]: string } = {
	coins = "Coins",
	crate = "Bundle",
	paint = "ChromeTrim",
	skin = "Hood",
	decor = "Electrical",
	title = "VintageBadge",
	slot = "Bolts",
	vehicle = "Winch",
}

local COSMETIC_TRACK_ICON: { [string]: string } = {
	r1 = "ChromeTrim",
	r2 = "Winch",
	r3 = "SpectralChrome",
	track_slate = "ChromeTrim",
	track_ember = "Winch",
	track_royal = "SpectralChrome",
}

local SECRET_REGION_FALLBACK = { tile = "SpectralChrome", tag = "???" }

local REGION_ICON: { [string]: { tile: string, tag: string, secret: boolean? } } = {
	Westfield = { tile = "Door", tag = "WF" },
	Ironworks = { tile = "Gear", tag = "IW" },
	PineRidge = { tile = "Rack", tag = "PR" },
	CrusherQuarry = { tile = "Cube", tag = "CQ" },
	OldSmokey = { tile = "Torch", tag = "OS" },
	Dustbowl = { tile = "Wheel", tag = "DB" },
	Bogwater = { tile = "Winch", tag = "BW" },
	WhiteoutValley = {
		tile = SECRET_REGION_FALLBACK.tile,
		tag = SECRET_REGION_FALLBACK.tag,
		secret = true,
	},
}

local VEHICLE_ICON: { [string]: string } = {
	StarterPickup = "Wheel",
	UtilityTrailer = "Bed",
	HeavyPickup = "Wheel",
	Offroad4x4 = "Wheel",
	TowTruck = "Winch",
	RecoveryBuggy = "RecoveryBuggy",
	HeavyWrecker = "HeavyWrecker",
	Flatbed = "Bed",
	MudCrawler = "Wheel",
	RollbackWrecker = "RollbackWrecker",
	DumpTruck = "DumpTruck",
	DuneBuggy = "DuneBuggy",
	Forklift = "Frame",
}

local TOOL_ICON: { [string]: string } = {
	CuttingTorch = "Torch",
	PlasmaCutter = "Torch",
	HydraulicShear = "Torch",
	DemolitionRig = "Torch",
	IndustrialShredder = "Gear",
	WreckingCrane = "Winch",
	HandCart = "Frame",
	MetalDetector = "Electrical",
	WinchRope = "Winch",
	SteelCable = "Winch",
	HeavyWinch = "Winch",
}

local MACHINE_ICON: { [string]: string } = {
	DismantleBay = "Door",
	Crusher = "Cube",
	RestorationBench = "Engine",
	Shredder = "Gear",
	SortingConveyor = "SteelSheet",
	MetalPress = "Cube",
}

local INVENTORY_KIND_ICON: { [string]: string } = {
	vehicle = "Wheel",
	part = "Gear",
	tool = "Torch",
	machine = "Gear",
	crate = "Bundle",
	bolt = "Bolts",
	cash = "Coins",
	plate = "SteelSheet",
	skin = "Hood",
	decal = "ChromeTrim",
	bundle = "Bundle",
	wreck = "MixedScrap",
}

local SHOP_ITEM_ICON: { [string]: string } = {}
for _, source in { VEHICLE_ICON, TOOL_ICON, MACHINE_ICON } do
	for id, tile in source do
		SHOP_ITEM_ICON[id] = tile
	end
end

-- Normalizes a populated Roblox asset ID (number, numeric string, or rbxassetid://<id>) into "rbxassetid://<id>",
-- returning nil for unset placeholders (nil, "", 0, "0", "rbxassetid://0") or malformed values.
function IconSheet.normalizeAssetId(rawId: unknown): string?
	if typeof(rawId) == "number" then
		if
			rawId == rawId
			and rawId ~= math.huge
			and rawId ~= -math.huge
			and rawId > 0
			and math.floor(rawId) == rawId
		then
			return "rbxassetid://" .. string.format("%.0f", rawId)
		end
		return nil
	end
	if typeof(rawId) ~= "string" then
		return nil
	end
	local trimmed = string.match(rawId, "^%s*(.-)%s*$") or ""
	local digits = string.match(trimmed, "^rbxassetid://([1-9]%d*)$")
		or string.match(trimmed, "^([1-9]%d*)$")
	return if digits ~= nil then "rbxassetid://" .. digits else nil
end

function IconSheet.isValidAssetId(rawId: unknown): boolean
	return IconSheet.normalizeAssetId(rawId) ~= nil
end

function IconSheet.resolvedSheetId(): string?
	return IconSheet.normalizeAssetId(IconSheet.SHEET_ID)
end

function IconSheet.hasSheetId(): boolean
	return IconSheet.resolvedSheetId() ~= nil
end

function IconSheet.hasTile(key: string): boolean
	return typeof(key) == "string" and IconSheet.TILES[key] ~= nil
end

function IconSheet.hasTag(key: string): boolean
	return typeof(key) == "string" and FALLBACK_TAG[key] ~= nil
end

function IconSheet.rectFor(key: string): (number, number, number)
	local coord = (if typeof(key) == "string" then IconSheet.TILES[key] else nil)
		or IconSheet.TILES.Bolts
	return coord.col * IconSheet.TILE_SIZE, coord.row * IconSheet.TILE_SIZE, IconSheet.TILE_SIZE
end

function IconSheet.hasPart(partOrSlot: string): boolean
	if typeof(partOrSlot) ~= "string" or partOrSlot == "" then
		return false
	end
	return PART_ICON[partOrSlot] ~= nil
		or SLOT_ICON[partOrSlot] ~= nil
		or SLOT_ICON[string.lower(partOrSlot)] ~= nil
end

function IconSheet.keyForPart(partOrSlot: string): string
	if typeof(partOrSlot) ~= "string" or partOrSlot == "" then
		return "Gear"
	end
	return PART_ICON[partOrSlot]
		or SLOT_ICON[partOrSlot]
		or SLOT_ICON[string.lower(partOrSlot)]
		or "Gear"
end

function IconSheet.hasTool(toolId: string): boolean
	return typeof(toolId) == "string" and TOOL_ICON[toolId] ~= nil
end

function IconSheet.keyForTool(toolId: string): string
	if typeof(toolId) == "string" and TOOL_ICON[toolId] ~= nil then
		return TOOL_ICON[toolId]
	end
	return "Torch"
end

function IconSheet.hasMachine(machineId: string): boolean
	return typeof(machineId) == "string" and MACHINE_ICON[machineId] ~= nil
end

function IconSheet.keyForMachine(machineId: string): string
	if typeof(machineId) == "string" and MACHINE_ICON[machineId] ~= nil then
		return MACHINE_ICON[machineId]
	end
	return "Gear"
end

function IconSheet.hasVehicle(vehicleId: string): boolean
	return typeof(vehicleId) == "string" and VEHICLE_ICON[vehicleId] ~= nil
end

function IconSheet.keyForVehicle(vehicleId: string): string
	if typeof(vehicleId) == "string" and VEHICLE_ICON[vehicleId] ~= nil then
		return VEHICLE_ICON[vehicleId]
	end
	return "Wheel"
end

function IconSheet.hasInventoryKind(kind: string): boolean
	return typeof(kind) == "string" and INVENTORY_KIND_ICON[string.lower(kind)] ~= nil
end

function IconSheet.keyForInventory(kind: string, id: string?): string
	local normalizedKind = if typeof(kind) == "string" then string.lower(kind) else ""
	if typeof(id) == "string" and id ~= "" then
		if normalizedKind == "vehicle" and IconSheet.hasVehicle(id) then
			return IconSheet.keyForVehicle(id)
		elseif normalizedKind == "part" and IconSheet.hasPart(id) then
			return IconSheet.keyForPart(id)
		elseif normalizedKind == "tool" and IconSheet.hasTool(id) then
			return IconSheet.keyForTool(id)
		elseif normalizedKind == "machine" and IconSheet.hasMachine(id) then
			return IconSheet.keyForMachine(id)
		elseif IconSheet.TILES[id] ~= nil then
			return id
		end
	end
	return INVENTORY_KIND_ICON[normalizedKind] or "Bolts"
end

function IconSheet.hasBadge(badgeKey: string): boolean
	return typeof(badgeKey) == "string" and BADGE_ICON[badgeKey] ~= nil
end

function IconSheet.keyForBadge(badgeKey: string): string
	local entry = if typeof(badgeKey) == "string" then BADGE_ICON[badgeKey] else nil
	return if entry then entry.tile else "VintageBadge"
end

function IconSheet.tagForBadge(badgeKey: string): string
	local entry = if typeof(badgeKey) == "string" then BADGE_ICON[badgeKey] else nil
	return if entry then entry.tag else FALLBACK_TAG.VintageBadge
end

function IconSheet.hasPassKind(kind: string): boolean
	return typeof(kind) == "string" and PASS_KIND_ICON[kind] ~= nil
end

function IconSheet.hasPassReward(iconKey: string?, kind: string?): boolean
	if typeof(iconKey) == "string" and iconKey ~= "" then
		return IconSheet.TILES[iconKey] ~= nil and FALLBACK_TAG[iconKey] ~= nil
	end
	return typeof(kind) == "string" and PASS_KIND_ICON[kind] ~= nil
end

function IconSheet.keyForPassReward(iconKey: string?, kind: string?): string
	if typeof(iconKey) == "string" and iconKey ~= "" and IconSheet.TILES[iconKey] ~= nil then
		return iconKey
	end
	if typeof(kind) == "string" and PASS_KIND_ICON[kind] ~= nil then
		return PASS_KIND_ICON[kind]
	end
	return "Bolts"
end

function IconSheet.hasSeasonReward(
	level: number,
	_premium: boolean?,
	bolts: number?,
	coins: number?
): boolean
	if typeof(bolts) == "number" and bolts > 0 then
		return true
	end
	if typeof(coins) == "number" and coins > 0 then
		return true
	end
	if typeof(level) == "number" and level >= 1 and level % 5 == 0 then
		return true
	end
	return false
end

function IconSheet.keyForSeasonReward(
	level: number,
	premium: boolean?,
	bolts: number?,
	coins: number?
): string
	if typeof(bolts) == "number" and bolts > 0 then
		return "Bolts"
	end
	if typeof(coins) == "number" and coins > 0 then
		return "Coins"
	end
	if typeof(level) == "number" and level >= 1 and level % 5 == 0 then
		if level == 40 then
			return "Winch"
		end
		return if premium then "SpectralChrome" else "VintageBadge"
	end
	return "Bolts"
end

function IconSheet.hasCosmeticRung(rungOrDiscovery: string): boolean
	return typeof(rungOrDiscovery) == "string" and COSMETIC_TRACK_ICON[rungOrDiscovery] ~= nil
end

function IconSheet.keyForCosmeticRung(rungOrDiscovery: string): string
	if typeof(rungOrDiscovery) == "string" and COSMETIC_TRACK_ICON[rungOrDiscovery] ~= nil then
		return COSMETIC_TRACK_ICON[rungOrDiscovery]
	end
	return "ChromeTrim"
end

function IconSheet.hasRegion(regionId: string, isSecret: boolean?): boolean
	if isSecret then
		return IconSheet.TILES[SECRET_REGION_FALLBACK.tile] ~= nil
	end
	return typeof(regionId) == "string" and REGION_ICON[regionId] ~= nil
end

function IconSheet.keyForRegion(regionId: string, isSecret: boolean?): string
	if isSecret then
		return SECRET_REGION_FALLBACK.tile
	end
	local entry = if typeof(regionId) == "string" then REGION_ICON[regionId] else nil
	return if entry then entry.tile else "Bolts"
end

function IconSheet.tagForRegion(regionId: string, isSecret: boolean?): string
	if isSecret then
		return SECRET_REGION_FALLBACK.tag
	end
	local entry = if typeof(regionId) == "string" then REGION_ICON[regionId] else nil
	return if entry then entry.tag else FALLBACK_TAG.Bolts
end

function IconSheet.hasShopItem(itemId: string): boolean
	return typeof(itemId) == "string" and SHOP_ITEM_ICON[itemId] ~= nil
end

function IconSheet.keyForShopItem(itemId: string, kind: string): string
	local mapped = if typeof(itemId) == "string" then SHOP_ITEM_ICON[itemId] else nil
	if mapped then
		return mapped
	end
	if kind == "Vehicle" then
		return "Wheel"
	elseif kind == "Tool" then
		return "Torch"
	elseif kind == "Machine" then
		return "Gear"
	end
	return "Bolts"
end

function IconSheet.tagFor(key: string): string
	return (if typeof(key) == "string" then FALLBACK_TAG[key] else nil) or "ITM"
end

function IconSheet.fallbackGlyph(key: string): string
	if typeof(key) ~= "string" or key == "" then
		return FALLBACK_TAG.Bolts
	end
	local direct = FALLBACK_TAG[key]
	if direct and direct ~= "" then
		return direct
	end
	local lower = string.lower(key)
	local resolvedTile = PART_ICON[key]
		or SLOT_ICON[key]
		or SLOT_ICON[lower]
		or TOOL_ICON[key]
		or MACHINE_ICON[key]
		or VEHICLE_ICON[key]
		or COSMETIC_TRACK_ICON[key]
		or COSMETIC_TRACK_ICON[lower]
		or INVENTORY_KIND_ICON[lower]
		or PASS_KIND_ICON[lower]
	if resolvedTile and FALLBACK_TAG[resolvedTile] and FALLBACK_TAG[resolvedTile] ~= "" then
		return FALLBACK_TAG[resolvedTile]
	end
	local badge = BADGE_ICON[key]
	if badge and badge.tag ~= "" then
		return badge.tag
	end
	local region = REGION_ICON[key]
	if region and region.tag ~= "" then
		return region.tag
	end
	return FALLBACK_TAG.Bolts
end

function IconSheet.unlockRequirement(
	needTier: number,
	progression: { any },
	formatMoney: (number) -> string
): string
	if needTier <= 0 then
		return ""
	end
	for _, entry in progression do
		if
			typeof(entry) == "table"
			and entry.tier == needTier
			and typeof(entry.earned) == "number"
		then
			return string.format("Locked: Tier %d (%s earned)", needTier, formatMoney(entry.earned))
		end
	end
	return string.format("Locked: Reach Tier %d", needTier)
end

-- Cards stack into two bands when the container is narrow (360x640 portrait phone) and stay horizontal on 640x360 & 1920x1080.
function IconSheet.isCompactCard(viewportWidth: number): boolean
	return viewportWidth < 460
end

function IconSheet.badgeBackgroundColor(locked: boolean?): Color3
	return if locked then UiKit.PALETTE.TRACK else UiKit.PALETTE.INK
end

-- Renders an icon tile inside a rounded badge frame: draws from the uploaded sprite sheet when SHEET_ID is set,
-- otherwise displays a crisp fallback code badge so card spacing stays aligned across all viewports.
function IconSheet.createIconBadge(
	parent: Instance,
	key: string,
	sizePx: number,
	pos: UDim2,
	accent: Color3,
	locked: boolean?
): Frame
	local box = Instance.new("Frame")
	box.Name = "ItemIcon"
	box.Size = UDim2.fromOffset(sizePx, sizePx)
	box.Position = pos
	local bg = IconSheet.badgeBackgroundColor(locked)
	box.BackgroundColor3 = bg
	box.Parent = parent

	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 8)
	corner.Parent = box

	local stroke = Instance.new("UIStroke")
	stroke.Thickness = 1.5
	stroke.Color = if UiKit.meetsChromeContrast(accent, bg) then accent else UiKit.PALETTE.GOLD
	stroke.Transparency = if locked then 0.55 else 0.25
	stroke.Parent = box

	local sheetId = IconSheet.resolvedSheetId()
	local hasSheet = sheetId ~= nil
	local x, y, tile = IconSheet.rectFor(key)
	local img = Instance.new("ImageLabel")
	img.Name = "SheetIcon"
	img.Size = UDim2.new(1, -6, 1, -6)
	img.Position = UDim2.fromOffset(3, 3)
	img.BackgroundTransparency = 1
	img.Image = if sheetId ~= nil then sheetId else ""
	img.ImageRectOffset = Vector2.new(x, y)
	img.ImageRectSize = Vector2.new(tile, tile)
	img.ScaleType = Enum.ScaleType.Fit
	img.ImageTransparency = if locked then 0.45 else 0
	img.Visible = hasSheet
	img.Parent = box

	local tag = Instance.new("TextLabel")
	tag.Name = "FallbackTag"
	tag.Size = UDim2.new(1, -4, 1, -4)
	tag.Position = UDim2.fromOffset(2, 2)
	tag.BackgroundTransparency = 1
	tag.Font = Enum.Font.GothamBlack
	tag.TextScaled = true
	tag.TextColor3 = if UiKit.meetsTextContrast(accent, bg) then accent else UiKit.PALETTE.TEXT
	tag.TextTransparency = if locked then 0.35 else 0
	local glyph = IconSheet.fallbackGlyph(key)
	tag.Text = if locked then "LCK\n" .. glyph else glyph
	tag.Visible = not hasSheet
	tag.Parent = box
	local limit = Instance.new("UITextSizeConstraint")
	limit.MaxTextSize = if locked then 11 else 13
	limit.MinTextSize = 9
	limit.Parent = tag

	return box
end

return IconSheet
