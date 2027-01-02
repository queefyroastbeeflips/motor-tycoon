--!strict
-- Paint, finish, decal, and plate metadata matching assets/ui/skins/manifest.json & Config/VehicleSkins (G21/G34).
local GuiService = game:GetService("GuiService")

local UiKit = require(script.Parent:WaitForChild("UiKit"))

local SkinSwatches = {}

local BASE_RGB: UiKit.RgbTriplet = { 136, 146, 162 }
local BASE_COLOR = Color3.fromRGB(BASE_RGB[1], BASE_RGB[2], BASE_RGB[3])

SkinSwatches.MIN_CONTRAST = UiKit.MIN_TEXT_CONTRAST

SkinSwatches.RARITY_RGB = {
	[0] = BASE_RGB,
	[1] = { 158, 168, 184 }, -- Common
	[2] = { 68, 180, 98 }, -- Uncommon
	[3] = { 82, 152, 248 }, -- Rare
	[4] = { 188, 114, 246 }, -- Epic
	[5] = { 255, 170, 30 }, -- Legendary
	[6] = { 255, 84, 124 }, -- Mythic
} :: { [number]: UiKit.RgbTriplet }

SkinSwatches.COLORBLIND_RARITY_RGB = {
	[0] = BASE_RGB,
	[1] = { 154, 164, 180 }, -- Common
	[2] = { 0, 172, 154 }, -- Uncommon (teal-cyan distinct from red/orange)
	[3] = { 78, 154, 244 }, -- Rare (high-luminance cerulean)
	[4] = { 185, 130, 245 }, -- Epic
	[5] = { 245, 200, 55 }, -- Legendary (gold)
	[6] = { 242, 108, 56 }, -- Mythic (vermilion distinct from teal-cyan)
} :: { [number]: UiKit.RgbTriplet }

local function buildRarityColors(src: { [number]: UiKit.RgbTriplet }): { [number]: Color3 }
	local out: { [number]: Color3 } = {}
	for k, rgb in src do
		out[k] = Color3.fromRGB(rgb[1], rgb[2], rgb[3])
	end
	return out
end

SkinSwatches.RARITY_COLORS = buildRarityColors(SkinSwatches.RARITY_RGB)
SkinSwatches.COLORBLIND_RARITY_COLORS = buildRarityColors(SkinSwatches.COLORBLIND_RARITY_RGB)

SkinSwatches.RARITY_LABELS = {
	[0] = "Standard",
	[1] = "Common",
	[2] = "Uncommon",
	[3] = "Rare",
	[4] = "Epic",
	[5] = "Legendary",
	[6] = "Mythic",
} :: { [number]: string }

export type PlatePreset = {
	id: string,
	code: string,
	tag: string,
	bg: Color3,
	fg: Color3,
	bgRgb: UiKit.RgbTriplet,
	fgRgb: UiKit.RgbTriplet,
}
export type DecalPreset = { id: string, name: string, tag: string, file: string, accent: Color3 }

SkinSwatches.DECALS = {
	{
		id = "decal_racing_double",
		name = "Dual Racing Stripes",
		tag = "2X",
		file = "assets/ui/skins/decal_racing_double.png",
		accent = Color3.fromRGB(242, 240, 230),
	},
	{
		id = "decal_hazard_chevron",
		name = "Safety Hazard Chevron",
		tag = "HZ",
		file = "assets/ui/skins/decal_hazard_chevron.png",
		accent = Color3.fromRGB(255, 195, 35),
	},
	{
		id = "decal_twotone_roof",
		name = "Two-Tone Contrast Roof",
		tag = "2T",
		file = "assets/ui/skins/decal_twotone_roof.png",
		accent = Color3.fromRGB(232, 110, 86),
	},
	{
		id = "decal_guild_emblem",
		name = "Salvage Guild Crest",
		tag = "GL",
		file = "assets/ui/skins/decal_guild_emblem.png",
		accent = Color3.fromRGB(78, 176, 112),
	},
	{
		id = "decal_star_sprinkle",
		name = "Starburst Specks",
		tag = "ST",
		file = "assets/ui/skins/decal_star_sprinkle.png",
		accent = Color3.fromRGB(160, 235, 255),
	},
	{
		id = "decal_crack_ember",
		name = "Molten Crack Overlay",
		tag = "CR",
		file = "assets/ui/skins/decal_crack_ember.png",
		accent = Color3.fromRGB(255, 110, 20),
	},
	{
		id = "decal_flames_side",
		name = "Side Flame Graphics",
		tag = "FL",
		file = "assets/ui/skins/decal_flames_side.png",
		accent = Color3.fromRGB(235, 62, 24),
	},
	{
		id = "decal_number_roundel",
		name = "Speedway Number Roundel",
		tag = "07",
		file = "assets/ui/skins/decal_number_roundel.png",
		accent = Color3.fromRGB(244, 240, 228),
	},
} :: { DecalPreset }

SkinSwatches.PLATES = {
	{
		id = "plate_westfield",
		code = "WF-0100",
		tag = "SALVAGE",
		bg = Color3.fromRGB(236, 232, 216),
		fg = Color3.fromRGB(36, 54, 110),
		bgRgb = { 236, 232, 216 },
		fgRgb = { 36, 54, 110 },
	},
	{
		id = "plate_ironworks",
		code = "IW-404",
		tag = "HEAVY",
		bg = Color3.fromRGB(215, 108, 36),
		fg = Color3.fromRGB(26, 28, 34),
		bgRgb = { 215, 108, 36 },
		fgRgb = { 26, 28, 34 },
	},
	{
		id = "plate_pineridge",
		code = "PR-772",
		tag = "TIMBER",
		bg = Color3.fromRGB(52, 92, 54),
		fg = Color3.fromRGB(242, 236, 214),
		bgRgb = { 52, 92, 54 },
		fgRgb = { 242, 236, 214 },
	},
	{
		id = "plate_gold",
		code = "GOLD-1",
		tag = "CODEX",
		bg = Color3.fromRGB(212, 175, 55),
		fg = Color3.fromRGB(28, 24, 16),
		bgRgb = { 212, 175, 55 },
		fgRgb = { 28, 24, 16 },
	},
	{
		id = "plate_founder",
		code = "LNCH-1",
		tag = "LAUNCH",
		bg = UiKit.STANDARD_PALETTE.INK,
		fg = UiKit.STANDARD_PALETTE.GOLD,
		bgRgb = UiKit.PALETTE_RGB.INK,
		fgRgb = UiKit.PALETTE_RGB.GOLD,
	},
} :: { PlatePreset }

local function toRgbTriplet(c: Color3 | UiKit.RgbTriplet): UiKit.RgbTriplet?
	if typeof(c) == "table" then
		local t = c :: { number }
		if typeof(t[1]) == "number" and typeof(t[2]) == "number" and typeof(t[3]) == "number" then
			return t :: UiKit.RgbTriplet
		end
	end
	local col = c :: any
	if typeof(col) == "table" or typeof(col) == "userdata" then
		local r, g, b = col.R, col.G, col.B
		if typeof(r) == "number" and typeof(g) == "number" and typeof(b) == "number" then
			return {
				math.round(r * 255),
				math.round(g * 255),
				math.round(b * 255),
			}
		end
	end
	return nil
end

function SkinSwatches.contrastRatio(
	a: Color3 | UiKit.RgbTriplet,
	b: Color3 | UiKit.RgbTriplet
): number
	local ta = toRgbTriplet(a)
	local tb = toRgbTriplet(b)
	if not ta or not tb then
		return 1
	end
	return UiKit.contrastRatioRgb(ta, tb)
end

local PURE_WHITE_RGB: UiKit.RgbTriplet = { 255, 255, 255 }
local PURE_BLACK_RGB: UiKit.RgbTriplet = { 0, 0, 0 }
local PURE_WHITE = Color3.new(1, 1, 1)
local PURE_BLACK = Color3.new(0, 0, 0)

-- Returns whichever of UiKit TEXT / INK (or pure white/black fallback on mid-tones) meets >= 4.5:1 contrast.
function SkinSwatches.readableTextOn(bg: Color3 | UiKit.RgbTriplet): (Color3, number)
	local pal = UiKit.PALETTE
	local rgb = toRgbTriplet(bg)
	if not rgb then
		return pal.TEXT, SkinSwatches.MIN_CONTRAST
	end
	local palRgb = if UiKit.isColorblindSafe() then UiKit.COLORBLIND_RGB else UiKit.PALETTE_RGB
	local lightRatio = UiKit.contrastRatioRgb(palRgb.TEXT, rgb)
	local darkRatio = UiKit.contrastRatioRgb(palRgb.INK, rgb)
	local bestCol = if darkRatio > lightRatio then pal.INK else pal.TEXT
	local bestRatio = math.max(lightRatio, darkRatio)
	if bestRatio >= UiKit.MIN_TEXT_CONTRAST then
		return bestCol, bestRatio
	end
	local whiteRatio = UiKit.contrastRatioRgb(PURE_WHITE_RGB, rgb)
	local blackRatio = UiKit.contrastRatioRgb(PURE_BLACK_RGB, rgb)
	if blackRatio > whiteRatio and blackRatio > bestRatio then
		return PURE_BLACK, blackRatio
	elseif whiteRatio > bestRatio then
		return PURE_WHITE, whiteRatio
	end
	return bestCol, bestRatio
end

function SkinSwatches.meetsContrast(
	fg: Color3 | UiKit.RgbTriplet,
	bg: Color3 | UiKit.RgbTriplet,
	minRatio: number?
): boolean
	local target = if typeof(minRatio) == "number" and minRatio > 0
		then minRatio
		else SkinSwatches.MIN_CONTRAST
	return SkinSwatches.contrastRatio(fg, bg) >= target
end

function SkinSwatches.rarityColor(rarity: number?, colorblindSafe: boolean?): Color3
	local useCb = if typeof(colorblindSafe) == "boolean"
		then colorblindSafe
		else UiKit.isColorblindSafe()
	local map = if useCb then SkinSwatches.COLORBLIND_RARITY_COLORS else SkinSwatches.RARITY_COLORS
	if typeof(rarity) == "number" and map[rarity] then
		return map[rarity]
	end
	return map[0] or BASE_COLOR
end

function SkinSwatches.rarityLabel(rarity: number?): string
	if typeof(rarity) == "number" and SkinSwatches.RARITY_LABELS[rarity] then
		return SkinSwatches.RARITY_LABELS[rarity]
	end
	return "Standard"
end

function SkinSwatches.finishLabel(finish: string?): string
	if typeof(finish) == "string" and finish ~= "" then
		return string.upper(finish)
	end
	return "GLOSS"
end

function SkinSwatches.matchPaint(paintName: string, vehicleSkins: any): any?
	if typeof(vehicleSkins) ~= "table" or typeof(vehicleSkins.SKINS) ~= "table" then
		return nil
	end
	for _, entry in vehicleSkins.SKINS do
		if entry.name == paintName then
			return entry
		end
	end
	if paintName == "Chrome" then
		return vehicleSkins.byId and vehicleSkins.byId("e_chrome")
	elseif paintName == "Candy Apple" then
		return vehicleSkins.byId and vehicleSkins.byId("u_candy")
	elseif paintName == "Launch Silver" then
		return vehicleSkins.byId and vehicleSkins.byId("c_primer")
	end
	return nil
end

type DecoratedSwatchEntry = {
	stroke: UIStroke,
	badge: TextLabel,
	textLim: UITextSizeConstraint,
	rarity: number?,
	glowColor: Color3?,
	selected: boolean?,
}

type PickerRowEntry = {
	applyPalette: () -> (),
	applyTextScale: () -> (),
}

local decoratedSwatches: { [GuiButton]: DecoratedSwatchEntry } = setmetatable({}, { __mode = "k" }) :: any
local pickerRows: { [Frame]: PickerRowEntry } = setmetatable({}, { __mode = "k" }) :: any
local liveHooksBound = false

local function applySwatchPalette(entry: DecoratedSwatchEntry)
	local pal = UiKit.PALETTE
	local borderColor: Color3
	if entry.selected then
		borderColor = pal.GOLD
	elseif UiKit.isColorblindSafe() and typeof(entry.rarity) == "number" and entry.rarity > 0 then
		borderColor = SkinSwatches.rarityColor(entry.rarity, true)
	elseif entry.glowColor and UiKit.meetsChromeContrast(entry.glowColor, pal.CARD) then
		borderColor = entry.glowColor
	else
		borderColor = SkinSwatches.rarityColor(entry.rarity)
	end
	entry.stroke.Color = borderColor
	entry.badge.BackgroundColor3 = pal.TRACK
	entry.badge.TextColor3 = if UiKit.meetsTextContrast(pal.TEXT, pal.TRACK)
		then pal.TEXT
		else PURE_WHITE
end

local function applySwatchTextScale(entry: DecoratedSwatchEntry)
	local badgeW = math.max(68, UiKit.fontSize(56))
	local badgeH = math.max(18, UiKit.fontSize(14) + 6)
	local maxText = math.max(UiKit.MIN_BODY_TEXT, UiKit.fontSize(14))
	entry.badge.Size = UDim2.fromOffset(badgeW, badgeH)
	entry.textLim.MinTextSize = UiKit.MIN_BODY_TEXT
	entry.textLim.MaxTextSize = maxText
end

local function syncAllPalettes()
	for _, entry in decoratedSwatches do
		applySwatchPalette(entry)
	end
	for _, rowEntry in pickerRows do
		rowEntry.applyPalette()
	end
end

local function syncAllTextScale()
	for _, entry in decoratedSwatches do
		applySwatchTextScale(entry)
	end
	for _, rowEntry in pickerRows do
		rowEntry.applyTextScale()
	end
end

local function ensureLiveHooks()
	if liveHooksBound then
		return
	end
	liveHooksBound = true
	UiKit.onPaletteChanged(function(_enabled: boolean)
		syncAllPalettes()
	end)
	pcall(function()
		GuiService:GetPropertyChangedSignal("PreferredTextSize"):Connect(syncAllTextScale)
	end)
end

function SkinSwatches.decorateSwatch(
	button: GuiButton,
	finish: string?,
	rarity: number?,
	stripeColor: Color3?,
	glowColor: Color3?,
	selected: boolean?
)
	ensureLiveHooks()
	local stroke = button:FindFirstChildOfClass("UIStroke") or Instance.new("UIStroke")
	stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	stroke.Thickness = if selected then 2.5 else 1.5
	stroke.Transparency = if selected then 0 else 0.15
	stroke.Parent = button

	if stripeColor then
		local bar = Instance.new("Frame")
		bar.Name = "StripeAccent"
		bar.Size = UDim2.fromScale(0.24, 1)
		bar.Position = UDim2.fromScale(0.68, 0)
		bar.BackgroundColor3 = stripeColor
		bar.BorderSizePixel = 0
		bar.ZIndex = button.ZIndex + 1
		bar.Parent = button
	end

	local badge = Instance.new("TextLabel")
	badge.Name = "FinishTag"
	badge.AnchorPoint = Vector2.new(1, 1)
	badge.Position = UDim2.new(1, -2, 1, -2)
	badge.BackgroundTransparency = 0.1
	badge.Font = UiKit.FONTS.BOLD
	badge.TextScaled = true
	badge.TextWrapped = false
	badge.TextTruncate = Enum.TextTruncate.AtEnd
	badge.Text = SkinSwatches.finishLabel(finish)
	badge.ZIndex = button.ZIndex + 2
	badge.Parent = button
	local textLim = Instance.new("UITextSizeConstraint")
	textLim.Parent = badge
	local pad = Instance.new("UIPadding")
	pad.PaddingLeft = UDim.new(0, 3)
	pad.PaddingRight = UDim.new(0, 3)
	pad.Parent = badge
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, 4)
	c.Parent = badge

	local entry: DecoratedSwatchEntry = {
		stroke = stroke,
		badge = badge,
		textLim = textLim,
		rarity = rarity,
		glowColor = glowColor,
		selected = selected,
	}
	decoratedSwatches[button] = entry
	applySwatchTextScale(entry)
	applySwatchPalette(entry)
end

function SkinSwatches.decalById(decalId: string?): DecalPreset?
	if typeof(decalId) ~= "string" then
		return nil
	end
	for _, decal in SkinSwatches.DECALS do
		if decal.id == decalId then
			return decal
		end
	end
	return nil
end

-- Client-only >= 44 px decal picker row using live UiKit.PALETTE dark ink + gold selection ring.
function SkinSwatches.createDecalPickerRow(
	parent: Instance?,
	selectedDecalId: string?,
	onSelect: ((DecalPreset) -> ())?
): Frame
	ensureLiveHooks()
	local F = UiKit.FONTS

	local row = Instance.new("Frame")
	row.Name = "DecalPickerRow"
	row.Size = UDim2.fromScale(1, 0)
	row.AutomaticSize = Enum.AutomaticSize.Y
	row.BorderSizePixel = 0

	local rowCorner = Instance.new("UICorner")
	rowCorner.CornerRadius = UDim.new(0, 8)
	rowCorner.Parent = row

	local pad = Instance.new("UIPadding")
	pad.PaddingTop = UDim.new(0, 6)
	pad.PaddingBottom = UDim.new(0, 6)
	pad.PaddingLeft = UDim.new(0, 8)
	pad.PaddingRight = UDim.new(0, 8)
	pad.Parent = row

	local grid = Instance.new("UIGridLayout")
	grid.CellPadding = UDim2.fromOffset(6, 6)
	grid.SortOrder = Enum.SortOrder.LayoutOrder
	grid.Parent = row

	local buttons: { TextButton } = {}
	local textLimits: { UITextSizeConstraint } = {}
	local strokesById: { [string]: UIStroke } = {}
	local accentsById: { [string]: { frame: Frame, baseAccent: Color3 } } = {}
	local activeId = selectedDecalId

	local function resolveDecalAccent(
		id: string,
		baseAccent: Color3,
		pal: { [string]: Color3 }
	): Color3
		if UiKit.isColorblindSafe() then
			if id == "decal_guild_emblem" then
				return pal.SUCCESS_TEXT
			elseif id == "decal_flames_side" or id == "decal_twotone_roof" then
				return pal.ERROR
			end
		end
		if UiKit.meetsChromeContrast(baseAccent, pal.CARD) then
			return baseAccent
		end
		return pal.GOLD
	end

	local function applySelection(nextId: string?)
		activeId = nextId
		local pal = UiKit.PALETTE
		for id, stroke in strokesById do
			local picked = id == activeId
			stroke.Color = if picked then pal.GOLD else pal.MUTED
			stroke.Thickness = if picked then 2.5 else 1.5
			stroke.Transparency = if picked then 0 else 0.45
		end
	end

	local function applyPalette()
		local pal = UiKit.PALETTE
		row.BackgroundColor3 = pal.INK
		for _, btn in buttons do
			btn.BackgroundColor3 = pal.CARD
			btn.TextColor3 = pal.TEXT
		end
		for id, info in accentsById do
			info.frame.BackgroundColor3 = resolveDecalAccent(id, info.baseAccent, pal)
		end
		applySelection(activeId)
	end

	local function applyTextScale()
		local cellSide = math.max(48, math.floor(48 * UiKit.textScale() + 0.5))
		local maxText = math.max(UiKit.MIN_BODY_TEXT, UiKit.fontSize(14))
		grid.CellSize = UDim2.fromOffset(cellSide, cellSide)
		for _, btn in buttons do
			btn.Size = UDim2.fromOffset(cellSide, cellSide)
		end
		for _, lim in textLimits do
			lim.MinTextSize = UiKit.MIN_BODY_TEXT
			lim.MaxTextSize = maxText
		end
	end

	for idx, decal in SkinSwatches.DECALS do
		local btn = Instance.new("TextButton")
		btn.Name = "Decal_" .. decal.id
		btn.LayoutOrder = idx
		btn.BorderSizePixel = 0
		btn.AutoButtonColor = true
		btn.Font = F.BOLD
		btn.TextScaled = true
		btn.TextWrapped = true
		btn.TextTruncate = Enum.TextTruncate.AtEnd
		btn.Text = decal.tag
		btn:SetAttribute("DecalId", decal.id)
		btn:SetAttribute("DecalFile", decal.file)
		btn.Parent = row
		table.insert(buttons, btn)

		local corner = Instance.new("UICorner")
		corner.CornerRadius = UDim.new(0, 6)
		corner.Parent = btn

		local btnPad = Instance.new("UIPadding")
		btnPad.PaddingTop = UDim.new(0, 2)
		btnPad.PaddingBottom = UDim.new(0, 8)
		btnPad.PaddingLeft = UDim.new(0, 4)
		btnPad.PaddingRight = UDim.new(0, 4)
		btnPad.Parent = btn

		local textLim = Instance.new("UITextSizeConstraint")
		textLim.Parent = btn
		table.insert(textLimits, textLim)

		local accent = Instance.new("Frame")
		accent.Name = "Accent"
		accent.Size = UDim2.new(1, -8, 0, 4)
		accent.Position = UDim2.new(0, 4, 1, -6)
		accent.BackgroundColor3 = decal.accent
		accent.BorderSizePixel = 0
		accent.ZIndex = btn.ZIndex + 1
		accent.Parent = btn
		accentsById[decal.id] = { frame = accent, baseAccent = decal.accent }
		local accentCorner = Instance.new("UICorner")
		accentCorner.CornerRadius = UDim.new(0, 2)
		accentCorner.Parent = accent

		local stroke = Instance.new("UIStroke")
		stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
		stroke.Parent = btn
		strokesById[decal.id] = stroke

		btn.Activated:Connect(function()
			applySelection(decal.id)
			if typeof(onSelect) == "function" then
				onSelect(decal)
			end
		end)
	end

	pickerRows[row] = {
		applyPalette = applyPalette,
		applyTextScale = applyTextScale,
	}
	applyTextScale()
	applyPalette()
	if parent then
		row.Parent = parent
	end
	return row
end

return SkinSwatches
