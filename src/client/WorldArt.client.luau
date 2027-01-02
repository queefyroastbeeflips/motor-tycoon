--!strict
-- WorldArt: turns the gray boxes a new player sees first (salvage, shop stands, the pickup) into readable objects
-- and gives their floating names one style. Cosmetic and client-only; see PartDress.
local CollectionService = game:GetService("CollectionService")
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")

local PartDress = require(script.Parent:WaitForChild("PartDress"))
local UiKit = require(script.Parent:WaitForChild("UiKit"))

type PieceSpec = PartDress.PieceSpec
type PieceOptions = {
	color: Color3?,
	tint: number?,
	material: Enum.Material?,
	shape: Enum.PartType?,
	alpha: number?,
	shadow: boolean?,
	paletteKey: string?,
}
type PalettePart = {
	part: BasePart,
	key: string,
}

type StyledWorldGui = {
	gui: BillboardGui,
	label: TextLabel,
	stroke: UIStroke,
	limit: UITextSizeConstraint,
	baseSize: UDim2,
	baseTextSize: number,
	syncText: boolean,
}

local DEFAULT_MAX_DISTANCE = 120
local styledWorldGuis: { StyledWorldGui } = {}
local paletteParts: { PalettePart } = {}

-- Legitimate 3D PBR material / physical prop colors (glass, rubber, metal, rust, bulbs, cork, beacon, awnings).
local GLASS = Color3.fromRGB(60, 90, 115)
local DARK = Color3.fromRGB(30, 32, 36)
local STEEL = Color3.fromRGB(165, 170, 178)
local RUST = Color3.fromRGB(145, 80, 40)
local LAMP = Color3.fromRGB(255, 240, 190)
local RED = Color3.fromRGB(215, 50, 40)
local CREAM = Color3.fromRGB(240, 232, 210)
local CORK = Color3.fromRGB(175, 135, 90)
local AMBER_BEACON = Color3.fromRGB(255, 170, 30)
local SHOP_AWNING = Color3.fromRGB(60, 95, 185)

local function box(
	x: number,
	y: number,
	z: number,
	sx: number,
	sy: number,
	sz: number,
	extra: PieceOptions?
): PieceSpec
	local spec: PieceSpec = {
		size = Vector3.new(sx, sy, sz),
		at = CFrame.new(x, y, z),
	}
	if extra then
		spec.color = extra.color
		spec.tint = extra.tint
		spec.material = extra.material
		spec.shape = extra.shape
		spec.alpha = extra.alpha
		spec.shadow = extra.shadow
		spec.paletteKey = extra.paletteKey
	end
	return spec
end

-- A wheel: a cylinder whose round faces look along X.
local function wheel(
	list: { PieceSpec },
	x: number,
	y: number,
	z: number,
	diameter: number,
	width: number
)
	table.insert(
		list,
		box(x, y, z, width, diameter, diameter, {
			shape = Enum.PartType.Cylinder,
			color = DARK,
			material = Enum.Material.Rubber,
		})
	)
	table.insert(
		list,
		box(x, y, z, width + 0.1, diameter * 0.45, diameter * 0.45, {
			shape = Enum.PartType.Cylinder,
			color = STEEL,
			material = Enum.Material.Metal,
		})
	)
end

local function wreck(s: Vector3): { PieceSpec }
	local w, h, d = s.X, s.Y, s.Z
	local top = h / 2
	local list = {
		box(
			0,
			top + 0.75,
			d * 0.04,
			w * 0.9,
			1.5,
			d * 0.36,
			{ tint = -0.12, material = Enum.Material.CorrodedMetal }
		),
		box(
			0,
			top + 1.6,
			d * 0.04,
			w * 0.92,
			0.2,
			d * 0.38,
			{ tint = -0.3, material = Enum.Material.CorrodedMetal }
		),
		box(
			0,
			top + 0.8,
			d * 0.04,
			w * 0.92,
			0.9,
			d * 0.28,
			{ color = GLASS, material = Enum.Material.Glass, alpha = 0.25 }
		),
		box(
			w * 0.12,
			top + 0.06,
			-d * 0.3,
			w * 0.5,
			0.1,
			d * 0.16,
			{ color = RUST, material = Enum.Material.CorrodedMetal }
		),
		box(
			0,
			-h * 0.2,
			-d / 2 - 0.15,
			w * 0.96,
			0.6,
			0.3,
			{ color = STEEL, material = Enum.Material.CorrodedMetal }
		),
		box(
			w * 0.3,
			h * 0.12,
			-d / 2 - 0.05,
			1,
			0.55,
			0.15,
			{ color = LAMP, material = Enum.Material.Glass }
		),
		box(-w * 0.3, h * 0.12, -d / 2 - 0.05, 1, 0.55, 0.15, { color = DARK }),
		box(w * 0.34, h * 0.1, d / 2 + 0.05, 1, 0.5, 0.15, { color = RED }),
	}
	-- Three wheels: one is long gone.
	wheel(list, w / 2, -h * 0.22, -d * 0.3, h * 0.72, 0.6)
	wheel(list, -w / 2, -h * 0.22, -d * 0.3, h * 0.72, 0.6)
	wheel(list, w / 2, -h * 0.22, d * 0.3, h * 0.72, 0.6)
	return list
end

local function appliance(s: Vector3): { PieceSpec }
	local w, h, d = s.X, s.Y, s.Z
	local front = d / 2 + 0.04
	return {
		box(0, h * 0.34, front, w * 0.92, h * 0.22, 0.08, { tint = -0.08 }),
		box(0, -h * 0.13, front, w * 0.86, h * 0.64, 0.1, { tint = 0.35 }),
		box(
			w * 0.3,
			h * 0.02,
			front + 0.15,
			0.18,
			h * 0.3,
			0.18,
			{ color = STEEL, material = Enum.Material.Metal }
		),
		box(-w * 0.22, h * 0.34, front + 0.08, 0.35, 0.35, 0.1, { color = DARK }),
		box(
			w * 0.14,
			h * 0.34,
			front + 0.08,
			w * 0.3,
			0.25,
			0.1,
			{ color = GLASS, material = Enum.Material.Neon }
		),
		box(0, h / 2 + 0.08, 0, w + 0.1, 0.16, d + 0.1, { tint = -0.2 }),
		box(0, -h / 2 + 0.15, 0, w + 0.08, 0.3, d + 0.08, { color = DARK }),
	}
end

local function crate(s: Vector3): { PieceSpec }
	local w, h, d = s.X, s.Y, s.Z
	local list = {}
	local extra = { tint = -0.45, material = Enum.Material.DiamondPlate }
	for _, x in { -w / 2, w / 2 } do
		for _, z in { -d / 2, d / 2 } do
			table.insert(list, box(x, 0, z, 0.3, h + 0.1, 0.3, extra))
		end
	end
	for _, y in { -h / 2, h / 2 } do
		for _, z in { -d / 2, d / 2 } do
			table.insert(list, box(0, y, z, w, 0.3, 0.3, extra))
		end
		for _, x in { -w / 2, w / 2 } do
			table.insert(list, box(x, y, 0, 0.3, 0.3, d, extra))
		end
	end
	table.insert(list, box(0, 0, d / 2 + 0.03, w * 0.5, 0.5, 0.06, { color = CREAM }))
	return list
end

local function cabinet(s: Vector3): { PieceSpec }
	local w, h, d = s.X, s.Y, s.Z
	local front = d / 2 + 0.04
	local list = {
		box(0, 0, front, 0.08, h * 0.9, 0.06, { color = DARK }),
		box(
			0,
			h / 2 + 0.12,
			0,
			w + 0.3,
			0.24,
			d + 0.3,
			{ tint = -0.3, material = Enum.Material.Metal }
		),
		box(
			w * 0.22,
			h * 0.18,
			front + 0.02,
			w * 0.3,
			w * 0.3,
			0.08,
			{ color = UiKit.PALETTE.GOLD, paletteKey = "GOLD" }
		),
		box(
			-0.25,
			0,
			front + 0.1,
			0.12,
			0.6,
			0.12,
			{ color = STEEL, material = Enum.Material.Metal }
		),
	}
	for i = 0, 3 do
		table.insert(
			list,
			box(0, -h * 0.22 - i * 0.28, front + 0.02, w * 0.72, 0.1, 0.08, { color = DARK })
		)
	end
	return list
end

-- A stall: roof cap, striped awning and a counter on its +Z face (turned for the shop row, see dressStand).
local function stall(s: Vector3, accent: Color3): { PieceSpec }
	local w, h, d = s.X, s.Y, s.Z
	local list = {
		box(
			0,
			h / 2 + 0.25,
			0,
			w + 0.8,
			0.5,
			d + 0.8,
			{ color = DARK, material = Enum.Material.Metal }
		),
		box(
			0,
			-h / 2 + 1.1,
			d / 2 + 0.45,
			w * 0.86,
			0.25,
			1,
			{ color = CREAM, material = Enum.Material.WoodPlanks }
		),
		box(
			0,
			-h / 2 + 0.5,
			d / 2 + 0.25,
			w * 0.82,
			1,
			0.5,
			{ tint = -0.3, material = Enum.Material.WoodPlanks }
		),
		box(
			0,
			0.35,
			d / 2 + 0.03,
			w * 0.7,
			h * 0.32,
			0.08,
			{ color = GLASS, material = Enum.Material.Glass }
		),
	}
	local stripes = 7
	local each = (w + 0.4) / stripes
	for i = 1, stripes do
		local spec = box(0, 0, 0, each, 0.18, 2, { color = if i % 2 == 0 then CREAM else accent })
		spec.at = CFrame.new(-(w + 0.4) / 2 + (i - 0.5) * each, h / 2 - 1, d / 2 + 0.85)
			* CFrame.Angles(math.rad(18), 0, 0)
		table.insert(list, spec)
	end
	return list
end

local function garage(s: Vector3): { PieceSpec }
	local w, h, d = s.X, s.Y, s.Z
	local front = d / 2 + 0.05
	local list = {
		box(
			0,
			h / 2 + 0.3,
			0,
			w + 0.8,
			0.6,
			d + 0.8,
			{ color = DARK, material = Enum.Material.Metal }
		),
		box(
			0,
			-h * 0.1,
			front,
			w * 0.72,
			h * 0.78,
			0.1,
			{ color = STEEL, material = Enum.Material.Metal }
		),
		box(
			0,
			h * 0.36,
			front + 0.1,
			w * 0.8,
			0.45,
			0.2,
			{ color = UiKit.PALETTE.GOLD, paletteKey = "GOLD" }
		),
	}
	for i = 0, 5 do
		table.insert(
			list,
			box(0, -h * 0.4 + i * h * 0.12, front + 0.08, w * 0.7, 0.1, 0.06, { color = DARK })
		)
	end
	for _, side in { -1, 1 } do
		table.insert(
			list,
			box(side * w * 0.43, -h * 0.1, front + 0.15, 0.35, h * 0.8, 0.35, { color = RED })
		)
	end
	return list
end

local function noticeBoard(s: Vector3): { PieceSpec }
	local w, h, d = s.X, s.Y, s.Z
	local front = d / 2 + 0.05
	local list = {
		box(0, h / 2 + 0.3, 0, w + 0.8, 0.5, d + 0.8, { color = DARK }),
		box(
			0,
			0,
			front,
			w * 0.9,
			h * 0.82,
			0.05,
			{ color = CORK, material = Enum.Material.Fabric }
		),
	}
	for i = 0, 5 do
		local x = -w * 0.27 + (i % 3) * w * 0.27
		local y = if i < 3 then h * 0.18 else -h * 0.2
		table.insert(list, box(x, y, front + 0.06, w * 0.2, h * 0.28, 0.04, { color = CREAM }))
		table.insert(list, box(x, y + h * 0.11, front + 0.1, 0.18, 0.18, 0.06, { color = RED }))
	end
	return list
end

-- The pickup, in chassis space (front is -Z). Matches the boxes VehicleService builds.
local function pickup(w: number, flatbed: boolean): { PieceSpec }
	local half = w / 2
	local list = {
		box(0, 4.1, -3, w + 0.15, 0.22, 5.15, { tint = -0.15 }),
		box(0, 3, -5.52, w - 0.7, 1.4, 0.08, { color = GLASS, material = Enum.Material.Glass }),
		box(0, 3, -0.48, w - 1.4, 1.1, 0.08, { color = GLASS, material = Enum.Material.Glass }),
		box(half + 0.02, 3, -3, 0.08, 1.3, 3.8, { color = GLASS, material = Enum.Material.Glass }),
		box(-half - 0.02, 3, -3, 0.08, 1.3, 3.8, { color = GLASS, material = Enum.Material.Glass }),
		box(
			0,
			0.35,
			-6.05,
			w * 0.42,
			0.55,
			0.12,
			{ color = DARK, material = Enum.Material.DiamondPlate }
		),
		box(0, -0.3, -6.2, w + 0.4, 0.45, 0.45, { color = STEEL, material = Enum.Material.Metal }),
		box(0, -0.3, 6.2, w + 0.4, 0.4, 0.35, { color = STEEL, material = Enum.Material.Metal }),
		box(
			0,
			4.35,
			-3.6,
			w * 0.5,
			0.25,
			0.5,
			{ color = AMBER_BEACON, material = Enum.Material.Neon }
		),
	}
	for _, side in { -1, 1 } do
		local x = side * (half - 0.75)
		table.insert(
			list,
			box(x, 0.35, -6.07, 1, 0.55, 0.14, { color = LAMP, material = Enum.Material.Neon })
		)
		table.insert(
			list,
			box(
				side * (half - 0.4),
				0.2,
				6.08,
				0.6,
				0.5,
				0.12,
				{ color = RED, material = Enum.Material.Neon }
			)
		)
		table.insert(list, box(side * (half + 0.55), 0.75, -4, 1.4, 0.25, 3.1, { tint = -0.25 }))
		table.insert(list, box(side * (half + 0.55), 0.75, 4, 1.4, 0.25, 3.1, { tint = -0.25 }))
		table.insert(list, box(side * (half + 0.35), 2.9, -5.1, 0.55, 0.5, 0.25, { color = DARK }))
		if not flatbed then
			table.insert(list, box(side * (half - 0.15), 1.65, 3, 0.3, 1.1, 5.5, { tint = 0 }))
		end
	end
	if not flatbed then
		table.insert(list, box(0, 1.65, 5.88, w - 0.3, 1.1, 0.24, { tint = -0.1 }))
	end
	return list
end

-- A processing station: a feed hopper on top and an outfeed belt with rollers toward the street.
local function station(s: Vector3): { PieceSpec }
	local w, h, d = s.X, s.Y, s.Z
	local list = {
		box(
			0,
			h / 2 + 0.5,
			-d * 0.1,
			w * 0.55,
			1,
			d * 0.55,
			{ color = STEEL, material = Enum.Material.Metal }
		),
		box(
			0,
			h / 2 + 1.15,
			-d * 0.1,
			w * 0.72,
			0.3,
			d * 0.72,
			{ color = DARK, material = Enum.Material.Metal }
		),
		box(
			0,
			-h * 0.2,
			d / 2 + 1.1,
			w * 0.6,
			0.25,
			2.2,
			{ color = DARK, material = Enum.Material.Rubber }
		),
		box(0, h * 0.14, d / 2 + 0.05, w * 0.64, h * 0.3, 0.1, { color = DARK }),
		box(w * 0.38, h * 0.32, d / 2 + 0.1, 0.45, 0.45, 0.12, {
			color = UiKit.PALETTE.SUCCESS_TEXT,
			material = Enum.Material.Neon,
			paletteKey = "SUCCESS_TEXT",
		}),
	}
	for i = 0, 3 do
		table.insert(
			list,
			box(0, -h * 0.2 - 0.2, d / 2 + 0.4 + i * 0.55, w * 0.66, 0.35, 0.35, {
				shape = Enum.PartType.Cylinder,
				color = STEEL,
				material = Enum.Material.Metal,
			})
		)
	end
	for _, side in { -1, 1 } do
		table.insert(
			list,
			box(side * w * 0.34, -h * 0.35, d / 2 + 2, 0.25, h * 0.3, 0.25, { color = STEEL })
		)
		table.insert(
			list,
			box(
				side * (w / 2 - 0.2),
				0,
				d / 2 + 0.06,
				0.4,
				h,
				0.1,
				{ color = UiKit.PALETTE.GOLD, paletteKey = "GOLD" }
			)
		)
	end
	return list
end

local function applyEntryTextScale(entry: StyledWorldGui, scale: number, maxTextSize: number)
	local base = entry.baseSize
	entry.gui.Size = UDim2.new(
		base.X.Scale,
		math.ceil(base.X.Offset * scale),
		base.Y.Scale,
		math.ceil(base.Y.Offset * scale)
	)
	entry.limit.MinTextSize = UiKit.MIN_BODY_TEXT
	entry.limit.MaxTextSize = maxTextSize
	if not entry.label.TextScaled then
		entry.label.TextSize = math.max(UiKit.MIN_BODY_TEXT, UiKit.fontSize(entry.baseTextSize))
	end
end

local function applyTextScale()
	local scale = math.clamp(UiKit.textScale(), 1, 1.4)
	local maxTextSize = math.max(UiKit.MIN_BODY_TEXT, UiKit.fontSize(20))
	for i = #styledWorldGuis, 1, -1 do
		local entry = styledWorldGuis[i]
		if entry.gui.Parent and entry.label.Parent and entry.limit.Parent then
			applyEntryTextScale(entry, scale, maxTextSize)
		else
			table.remove(styledWorldGuis, i)
		end
	end
end

local function dress(root: BasePart, specs: { PieceSpec })
	local parts = PartDress.add(root, specs)
	local pal = UiKit.PALETTE
	for i, part in parts do
		local spec = specs[i]
		local key = if spec then spec.paletteKey else nil
		if key then
			local col = pal[key]
			if col then
				part.Color = col
			end
			table.insert(paletteParts, { part = part, key = key })
		end
	end
end

local function applyPalette()
	local pal = UiKit.PALETTE
	for i = #styledWorldGuis, 1, -1 do
		local entry = styledWorldGuis[i]
		if entry.gui.Parent and entry.label.Parent and entry.stroke.Parent then
			entry.label.BackgroundColor3 = pal.INK
			entry.stroke.Color = pal.GOLD
			if entry.syncText then
				entry.label.TextColor3 = pal.TEXT
			end
		else
			table.remove(styledWorldGuis, i)
		end
	end
	for i = #paletteParts, 1, -1 do
		local item = paletteParts[i]
		if item.part.Parent then
			local col = pal[item.key]
			if col then
				item.part.Color = col
			end
		else
			table.remove(paletteParts, i)
		end
	end
end

local function isPlainWhiteOrBlack(c: Color3): boolean
	local black = c.R < 0.08 and c.G < 0.08 and c.B < 0.08
	local white = c.R > 0.92 and c.G > 0.92 and c.B > 0.92
	return black or white
end

local function styleGui(gui: Instance?)
	if not gui or not gui:IsA("BillboardGui") then
		return
	end
	if gui.MaxDistance <= 0 or gui.MaxDistance == math.huge then
		gui.MaxDistance = DEFAULT_MAX_DISTANCE
	end
	local label = gui:FindFirstChildOfClass("TextLabel")
	if not label or label:FindFirstChildOfClass("UICorner") then
		return
	end
	local pal = UiKit.PALETTE
	local baseSize = gui.Size
	local baseTextSize = math.max(UiKit.MIN_BODY_TEXT, label.TextSize)
	local syncText = isPlainWhiteOrBlack(label.TextColor3)
	label.Font = Enum.Font.GothamBold
	label.TextWrapped = true
	label.TextTruncate = Enum.TextTruncate.AtEnd
	label.BackgroundColor3 = pal.INK
	label.BackgroundTransparency = 0.2
	if syncText then
		label.TextColor3 = pal.TEXT
	end
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 10)
	corner.Parent = label
	local stroke = Instance.new("UIStroke")
	stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	stroke.Color = pal.GOLD
	stroke.Thickness = 1.5
	stroke.Parent = label
	local padding = Instance.new("UIPadding")
	padding.PaddingLeft = UDim.new(0, 8)
	padding.PaddingRight = UDim.new(0, 8)
	padding.PaddingTop = UDim.new(0, 5)
	padding.PaddingBottom = UDim.new(0, 5)
	padding.Parent = label
	local existingLimit = label:FindFirstChildOfClass("UITextSizeConstraint")
	local limit: UITextSizeConstraint
	if existingLimit then
		limit = existingLimit
	else
		local created = Instance.new("UITextSizeConstraint")
		created.Parent = label
		limit = created
	end
	local entry: StyledWorldGui = {
		gui = gui,
		label = label,
		stroke = stroke,
		limit = limit,
		baseSize = baseSize,
		baseTextSize = baseTextSize,
		syncText = syncText,
	}
	table.insert(styledWorldGuis, entry)
	applyEntryTextScale(
		entry,
		math.clamp(UiKit.textScale(), 1, 1.4),
		math.max(UiKit.MIN_BODY_TEXT, UiKit.fontSize(20))
	)
end

GuiService:GetPropertyChangedSignal("PreferredTextSize"):Connect(applyTextScale)

applyPalette()
UiKit.onPaletteChanged(applyPalette)

local function styleName(part: BasePart)
	for _, child in part:GetChildren() do
		if child:IsA("BillboardGui") then
			styleGui(child)
		end
	end
end

-- The server puts a lamp on top of a yard machine right where its name floats: lift both tags clear of it.
local function liftTags(part: BasePart)
	for _, child in part:GetChildren() do
		if child:IsA("BillboardGui") then
			local height = if child.Name == "Status" then 4.9 else 3.3
			child.StudsOffset = Vector3.new(0, part.Size.Y / 2 + height, 0)
		end
	end
end

-- A machine placed in a yard: panel, lamp strip and corner posts, kept inside its grid cells. The fan and
-- status lamp the server puts on top stay clear.
local function yardMachine(s: Vector3): { PieceSpec }
	local w, h, d = s.X, s.Y, s.Z
	local front = d / 2 + 0.04
	local list = {
		box(0, h * 0.08, front, w * 0.62, h * 0.4, 0.08, { color = DARK }),
		box(w * 0.2, h * 0.16, front + 0.06, 0.4, 0.4, 0.08, {
			color = UiKit.PALETTE.SUCCESS_TEXT,
			material = Enum.Material.Neon,
			paletteKey = "SUCCESS_TEXT",
		}),
		box(
			-w * 0.1,
			h * 0.16,
			front + 0.06,
			w * 0.28,
			0.3,
			0.08,
			{ color = GLASS, material = Enum.Material.Glass }
		),
		box(
			0,
			-h / 2 + 0.25,
			0,
			w + 0.12,
			0.5,
			d + 0.12,
			{ color = DARK, material = Enum.Material.Metal }
		),
		box(
			0,
			h / 2 + 0.08,
			0,
			w * 0.7,
			0.16,
			d * 0.7,
			{ color = STEEL, material = Enum.Material.DiamondPlate }
		),
	}
	for i = -2, 2 do
		table.insert(
			list,
			box(i * w * 0.11, -h * 0.24, front, w * 0.06, h * 0.16, 0.08, { color = DARK })
		)
	end
	for _, x in { -w / 2, w / 2 } do
		for _, z in { -d / 2, d / 2 } do
			table.insert(
				list,
				box(x, 0, z, 0.35, h + 0.1, 0.35, {
					color = UiKit.PALETTE.GOLD,
					material = Enum.Material.Metal,
					paletteKey = "GOLD",
				})
			)
		end
	end
	return list
end

local dressedMachines: { [BasePart]: boolean } = setmetatable({}, { __mode = "k" }) :: any

local function dressYard(yard: Instance)
	for _, model in yard:GetChildren() do
		if model:IsA("Model") and string.sub(model.Name, 1, 8) == "Machine_" then
			for _, part in model:GetChildren() do
				if part:IsA("BasePart") then
					local id = part:GetAttribute("MachineId")
					-- The Dismantle Bay is a flat pad a wreck sits on: leave it bare.
					if id and id ~= "DismantleBay" and not dressedMachines[part] then
						dressedMachines[part] = true
						dress(part, yardMachine(part.Size))
						styleName(part)
						liftTags(part)
					end
				end
			end
		end
	end
end

local SALVAGE: { [string]: (Vector3) -> { PieceSpec } } = {
	Appliance = appliance,
	MetalCrate = crate,
	SpillCrate = crate,
	ElectricalCabinet = cabinet,
}

local function dressSalvage(model: Instance)
	task.spawn(function()
		local body = model:WaitForChild("Body", 15)
		if not body or not body:IsA("BasePart") then
			return
		end
		local kind = model:GetAttribute("SalvageType")
		local maker: ((Vector3) -> { PieceSpec })? = if typeof(kind) == "string"
			then SALVAGE[kind]
			else nil
		if
			not maker
			and typeof(kind) == "string"
			and string.find(kind, "Wreck")
			and kind ~= "GhostWreck"
		then
			maker = wreck
		end
		if maker then
			local activeMaker = maker
			dress(body, activeMaker(body.Size))
			-- Wreck classes change the size after spawning.
			body:GetPropertyChangedSignal("Size"):Connect(function()
				dress(body, activeMaker(body.Size))
			end)
		end
		body:WaitForChild("BillboardGui", 5)
		styleName(body)
	end)
end

CollectionService:GetInstanceAddedSignal("Salvage"):Connect(dressSalvage)
for _, model in CollectionService:GetTagged("Salvage") do
	dressSalvage(model)
end

local STALLS: { [string]: Color3 } = {
	LocalScrapDealer = Color3.fromRGB(45, 140, 75),
	YardOffice = Color3.fromRGB(95, 125, 80),
}

-- Half a turn, for stands whose street is on their -Z side (the shop row backs onto the buildings).
local function turned(specs: { PieceSpec }): { PieceSpec }
	for _, spec in specs do
		spec.at = CFrame.Angles(0, math.pi, 0) * spec.at
	end
	return specs
end

-- The same face on both sides, for boards people walk up to from either way.
local function bothFaces(specs: { PieceSpec }): { PieceSpec }
	for i = 1, #specs do
		local copy = table.clone(specs[i])
		copy.at = CFrame.Angles(0, math.pi, 0) * copy.at
		table.insert(specs, copy)
	end
	return specs
end

local done: { [BasePart]: boolean } = setmetatable({}, { __mode = "k" }) :: any

local function dressStand(part: Instance)
	if not part:IsA("BasePart") or done[part] then
		return
	end
	local specs: { PieceSpec }? = nil
	if part.Name == "StarterGarage" then
		specs = garage(part.Size)
	elseif part.Name == "ContractBoard" then
		specs = bothFaces(noticeBoard(part.Size))
	elseif STALLS[part.Name] then
		local stallSpecs = stall(part.Size, STALLS[part.Name])
		if part.Name == "LocalScrapDealer" then
			turned(stallSpecs)
		end
		specs = stallSpecs
	elseif string.find(part.Name, "_%d+$") then
		specs = station(part.Size)
	elseif part:GetAttribute("ShopId") then
		specs = turned(stall(part.Size, SHOP_AWNING))
	end
	if specs then
		done[part] = true
		dress(part, specs)
		task.delay(1, styleName, part)
	end
end

local function isVehicle(model: Instance): boolean
	return model:IsA("Model") and model:GetAttribute("VehicleType") ~= nil
end

local function dressVehicle(model: Instance)
	task.spawn(function()
		local chassis = model:WaitForChild("Chassis", 15)
		local kind = model:GetAttribute("VehicleType")
		-- The tow truck already has its own meshes.
		if
			chassis
			and chassis:IsA("BasePart")
			and kind ~= "TowTruck"
			and model:WaitForChild("Cab", 10)
		then
			dress(chassis, pickup(chassis.Size.X, kind == "Flatbed"))
		end
	end)
end

Workspace.ChildAdded:Connect(function(child)
	task.defer(function()
		if isVehicle(child) then
			dressVehicle(child)
		end
	end)
end)
for _, child in Workspace:GetChildren() do
	if isVehicle(child) then
		dressVehicle(child)
	end
end

-- The convoy board stands on its own in Workspace; its wide tag also covered the goal banner.
local function dressConvoy(part: Instance)
	if not part:IsA("BasePart") or done[part] then
		return
	end
	done[part] = true
	dress(part, bothFaces(noticeBoard(part.Size)))
	local gui = part:FindFirstChildOfClass("BillboardGui")
	if gui then
		gui.Size = UDim2.fromOffset(230, 48)
		gui.MaxDistance = 38
		-- Raised so it floats above the shop signs behind the board instead of covering them.
		gui.StudsOffset = Vector3.new(0, 9, 0)
		styleGui(gui)
	end
end

-- Stands stream in and out, so look again now and then; it is a handful of names.
while true do
	for _, child in Workspace:GetChildren() do
		if string.sub(child.Name, 1, 5) == "Yard_" then
			dressYard(child)
		end
	end
	local convoy = Workspace:FindFirstChild("ConvoyBoard")
	if convoy then
		dressConvoy(convoy)
		-- A server-wide order means nothing before the first truck: one less sign over the first goal.
		local gui = convoy:FindFirstChildOfClass("BillboardGui")
		if gui then
			gui.Enabled = Players.LocalPlayer:GetAttribute("NewDriver") ~= true
		end
	end
	-- Your own name and title tag is for other players; over your own head it only crowds the town view.
	local character = Players.LocalPlayer.Character
	local ownHead = if character then character:FindFirstChild("Head") else nil
	local ownTag = if ownHead then ownHead:FindFirstChild("TitleTag") else nil
	if ownTag and ownTag:IsA("BillboardGui") then
		ownTag.Enabled = false
	end
	local field = Workspace:FindFirstChild("WestfieldStarterField")
	if field then
		for _, child in field:GetChildren() do
			dressStand(child)
		end
	end
	task.wait(2)
end
