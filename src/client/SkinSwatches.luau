--!strict
-- Paint, finish, decal, and plate metadata matching assets/ui/skins/manifest.json & Config/VehicleSkins (G21/G34).
local UiKit = require(script.Parent:WaitForChild("UiKit"))

local SkinSwatches = {}

local BASE_RGB: UiKit.RgbTriplet = { 126, 136, 152 }
local BASE_COLOR = Color3.fromRGB(BASE_RGB[1], BASE_RGB[2], BASE_RGB[3])

SkinSwatches.MIN_CONTRAST = 4.0

SkinSwatches.RARITY_RGB = {
	[0] = BASE_RGB,
	[1] = { 150, 160, 175 }, -- Common
	[2] = { 65, 175, 95 }, -- Uncommon
	[3] = { 68, 140, 240 }, -- Rare
	[4] = { 178, 102, 238 }, -- Epic
	[5] = { 255, 170, 30 }, -- Legendary
	[6] = { 255, 80, 120 }, -- Mythic
} :: { [number]: UiKit.RgbTriplet }

SkinSwatches.COLORBLIND_RARITY_RGB = {
	[0] = BASE_RGB,
	[1] = { 145, 155, 170 }, -- Common
	[2] = { 0, 168, 150 }, -- Uncommon (teal-cyan distinct from red/orange)
	[3] = { 70, 150, 240 }, -- Rare (high-luminance cerulean)
	[4] = { 185, 130, 245 }, -- Epic
	[5] = { 245, 200, 55 }, -- Legendary (gold)
	[6] = { 230, 95, 45 }, -- Mythic (vermilion distinct from teal-cyan)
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
		accent = Color3.fromRGB(170, 60, 40),
	},
	{
		id = "decal_guild_emblem",
		name = "Salvage Guild Crest",
		tag = "GL",
		file = "assets/ui/skins/decal_guild_emblem.png",
		accent = Color3.fromRGB(40, 90, 60),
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
		bg = Color3.fromRGB(24, 28, 36),
		fg = Color3.fromRGB(255, 205, 60),
		bgRgb = { 24, 28, 36 },
		fgRgb = { 255, 205, 60 },
	},
} :: { PlatePreset }

local function toRgbTriplet(c: Color3 | UiKit.RgbTriplet): UiKit.RgbTriplet
	if typeof(c) == "table" then
		local t = c :: { number }
		if typeof(t[1]) == "number" and typeof(t[2]) == "number" and typeof(t[3]) == "number" then
			return t :: UiKit.RgbTriplet
		end
	end
	local col = c :: Color3
	return {
		math.round(col.R * 255),
		math.round(col.G * 255),
		math.round(col.B * 255),
	}
end

function SkinSwatches.contrastRatio(
	a: Color3 | UiKit.RgbTriplet,
	b: Color3 | UiKit.RgbTriplet
): number
	return UiKit.contrastRatioRgb(toRgbTriplet(a), toRgbTriplet(b))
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
	return BASE_COLOR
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

function SkinSwatches.decorateSwatch(
	button: GuiButton,
	finish: string?,
	rarity: number?,
	stripeColor: Color3?,
	glowColor: Color3?,
	selected: boolean?
)
	local P = UiKit.PALETTE
	local stroke = button:FindFirstChildOfClass("UIStroke") or Instance.new("UIStroke")
	stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	stroke.Thickness = if selected then 2.5 else 1.5
	stroke.Color = if selected then P.GOLD else (glowColor or SkinSwatches.rarityColor(rarity))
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
	badge.Size = UDim2.fromOffset(44, 14)
	badge.BackgroundColor3 = P.TRACK
	badge.BackgroundTransparency = 0.1
	badge.Font = UiKit.FONTS.BOLD
	badge.TextColor3 = P.TEXT
	badge.TextScaled = true
	badge.Text = SkinSwatches.finishLabel(finish)
	badge.ZIndex = button.ZIndex + 2
	badge.Parent = button
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, 4)
	c.Parent = badge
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

-- Client-only 44 px decal picker row using UiKit.PALETTE dark ink + gold selection ring.
function SkinSwatches.createDecalPickerRow(
	parent: Instance?,
	selectedDecalId: string?,
	onSelect: ((DecalPreset) -> ())?
): Frame
	local P = UiKit.PALETTE
	local F = UiKit.FONTS

	local row = Instance.new("Frame")
	row.Name = "DecalPickerRow"
	row.Size = UDim2.fromScale(1, 0)
	row.AutomaticSize = Enum.AutomaticSize.Y
	row.BackgroundColor3 = P.INK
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
	grid.CellSize = UDim2.fromOffset(44, 44)
	grid.CellPadding = UDim2.fromOffset(6, 6)
	grid.SortOrder = Enum.SortOrder.LayoutOrder
	grid.Parent = row

	local strokesById: { [string]: UIStroke } = {}
	local activeId = selectedDecalId

	local function applySelection(nextId: string?)
		activeId = nextId
		for id, stroke in strokesById do
			local picked = id == activeId
			stroke.Color = if picked then P.GOLD else P.MUTED
			stroke.Thickness = if picked then 2.5 else 1.5
			stroke.Transparency = if picked then 0 else 0.45
		end
	end

	for idx, decal in SkinSwatches.DECALS do
		local btn = Instance.new("TextButton")
		btn.Name = "Decal_" .. decal.id
		btn.LayoutOrder = idx
		btn.Size = UDim2.fromOffset(44, 44)
		btn.BackgroundColor3 = P.CARD
		btn.BorderSizePixel = 0
		btn.AutoButtonColor = true
		btn.Font = F.BOLD
		btn.TextColor3 = P.TEXT
		btn.TextScaled = true
		btn.Text = decal.tag
		btn:SetAttribute("DecalId", decal.id)
		btn:SetAttribute("DecalFile", decal.file)
		btn.Parent = row

		local corner = Instance.new("UICorner")
		corner.CornerRadius = UDim.new(0, 6)
		corner.Parent = btn

		local textLim = Instance.new("UITextSizeConstraint")
		textLim.MinTextSize = UiKit.MIN_READABLE_TEXT
		textLim.MaxTextSize = 12
		textLim.Parent = btn

		local accent = Instance.new("Frame")
		accent.Name = "Accent"
		accent.Size = UDim2.new(1, -8, 0, 4)
		accent.Position = UDim2.new(0, 4, 1, -6)
		accent.BackgroundColor3 = decal.accent
		accent.BorderSizePixel = 0
		accent.ZIndex = btn.ZIndex + 1
		accent.Parent = btn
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

	applySelection(activeId)
	if parent then
		row.Parent = parent
	end
	return row
end

return SkinSwatches
