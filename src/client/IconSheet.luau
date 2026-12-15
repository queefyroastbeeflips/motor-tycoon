--!strict
-- Shared icon sheet atlas and semantic card helpers for Shop and Parts screens (G10).
-- Sheet layout matches tools/art/make_icons.py (7 columns x 4 rows of 256x256 PNG tiles in assets/ui/icons/icons_sheet.png).
-- Parker fills SHEET_ID after uploading assets/ui/icons/icons_sheet.png in Roblox Studio Asset Manager.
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
}

local SLOT_ICON: { [string]: string } = {
	tires = "Wheel",
	engine = "Engine",
	bed = "Bed",
	bumper = "Bumper",
	rack = "Rack",
}

local SHOP_ITEM_ICON: { [string]: string } = {
	HeavyPickup = "Wheel",
	Offroad4x4 = "Wheel",
	TowTruck = "Winch",
	MudCrawler = "Wheel",
	Flatbed = "Bed",
	Forklift = "Frame",
	UtilityTrailer = "Bed",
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
	SortingConveyor = "SteelSheet",
	MetalPress = "Cube",
	Shredder = "Gear",
	Crusher = "Cube",
	RestorationBench = "Engine",
	DismantleBay = "Door",
}

function IconSheet.rectFor(key: string): (number, number, number)
	local coord = IconSheet.TILES[key] or IconSheet.TILES.Bolts
	return coord.col * IconSheet.TILE_SIZE, coord.row * IconSheet.TILE_SIZE, IconSheet.TILE_SIZE
end

function IconSheet.keyForPart(slot: string): string
	return SLOT_ICON[slot] or "Gear"
end

function IconSheet.keyForShopItem(itemId: string, kind: string): string
	local mapped = SHOP_ITEM_ICON[itemId]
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
	return FALLBACK_TAG[key] or "ITM"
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
	box.BackgroundColor3 = if locked then Color3.fromRGB(28, 31, 40) else Color3.fromRGB(32, 37, 48)
	box.Parent = parent

	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 8)
	corner.Parent = box

	local stroke = Instance.new("UIStroke")
	stroke.Thickness = 1.5
	stroke.Color = accent
	stroke.Transparency = if locked then 0.55 else 0.25
	stroke.Parent = box

	local x, y, tile = IconSheet.rectFor(key)
	local img = Instance.new("ImageLabel")
	img.Name = "SheetIcon"
	img.Size = UDim2.new(1, -6, 1, -6)
	img.Position = UDim2.fromOffset(3, 3)
	img.BackgroundTransparency = 1
	img.Image = IconSheet.SHEET_ID
	img.ImageRectOffset = Vector2.new(x, y)
	img.ImageRectSize = Vector2.new(tile, tile)
	img.ScaleType = Enum.ScaleType.Fit
	img.ImageTransparency = if locked then 0.45 else 0
	img.Visible = IconSheet.SHEET_ID ~= ""
	img.Parent = box

	local tag = Instance.new("TextLabel")
	tag.Name = "FallbackTag"
	tag.Size = UDim2.new(1, -4, 1, -4)
	tag.Position = UDim2.fromOffset(2, 2)
	tag.BackgroundTransparency = 1
	tag.Font = Enum.Font.GothamBlack
	tag.TextScaled = true
	tag.TextColor3 = accent
	tag.TextTransparency = if locked then 0.35 else 0
	tag.Text = if locked then "LCK\n" .. IconSheet.tagFor(key) else IconSheet.tagFor(key)
	tag.Visible = IconSheet.SHEET_ID == ""
	tag.Parent = box
	local limit = Instance.new("UITextSizeConstraint")
	limit.MaxTextSize = if locked then 11 else 13
	limit.MinTextSize = 9
	limit.Parent = tag

	return box
end

return IconSheet
