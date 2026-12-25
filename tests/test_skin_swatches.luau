-- Offline tests for SkinSwatches rarity borders, finishes, plate presets, decals, and Paint.COLORS alignment (G21/G34).
local load = newServer({}, nil)
local SkinSwatches = load("SkinSwatches")
local VehicleSkins = load("VehicleSkins")
local Paint = load("Paint")
local UiKit = load("UiKit")

check(#SkinSwatches.PLATES == 5, "5 region/special number plate presets present")
for _, plate in SkinSwatches.PLATES do
	check(#plate.code > 0 and #plate.tag > 0, "plate preset valid: " .. plate.id)
end

check(#VehicleSkins.SKINS >= 12, "at least 12 VehicleSkins body paint swatches present")
check(#Paint.COLORS >= 12, "at least 12 Paint.COLORS entries present")
check(
	typeof(VehicleSkins.FOUNDER_ID) == "string" and #VehicleSkins.FOUNDER_ID > 0,
	"VehicleSkins.FOUNDER_ID defined"
)

local seenSkinIds: { [string]: boolean } = {}
for _, skin in VehicleSkins.SKINS do
	check(not seenSkinIds[skin.id], "unique skin id: " .. skin.id)
	seenSkinIds[skin.id] = true
	check(VehicleSkins.byId(skin.id) == skin, "VehicleSkins.byId round-trips: " .. skin.id)
	check(
		SkinSwatches.matchPaint(skin.name, VehicleSkins) == skin,
		"matchPaint resolves VehicleSkins entry: " .. skin.name
	)
	local col = SkinSwatches.rarityColor(skin.rarity)
	local lbl = SkinSwatches.rarityLabel(skin.rarity)
	local fin = SkinSwatches.finishLabel(skin.finish)
	check(col ~= nil, "skin rarity color exists: " .. skin.id)
	check(#lbl > 0, "skin rarity label non-empty: " .. skin.id)
	check(#fin > 0, "skin finish label non-empty: " .. skin.id)
end

for _, paint in Paint.COLORS do
	local matched = SkinSwatches.matchPaint(paint.name, VehicleSkins)
	check(matched ~= nil, "Paint swatch maps to VehicleSkins finish: " .. paint.name)
end
check(SkinSwatches.matchPaint("NoSuchPaintColor", VehicleSkins) == nil, "unknown paint returns nil")
check(SkinSwatches.matchPaint("Fire Red", nil) == nil, "nil VehicleSkins handled safely")

-- 8 decals matching assets/ui/skins/decal_*.png
check(#SkinSwatches.DECALS == 8, "8 decals present in SkinSwatches.DECALS")
local seenDecals: { [string]: boolean } = {}
for _, decal in SkinSwatches.DECALS do
	check(not seenDecals[decal.id], "unique decal id: " .. decal.id)
	seenDecals[decal.id] = true
	check(#decal.name > 0 and #decal.tag > 0, "decal metadata non-empty: " .. decal.id)
	check(decal.accent ~= nil, "decal accent color present: " .. decal.id)
	check(
		string.match(decal.file, "^assets/ui/skins/decal_[%w_]+%.png$") ~= nil,
		"decal file matches assets/ui/skins/decal_*.png: " .. decal.file
	)
	check(
		decal.file == "assets/ui/skins/" .. decal.id .. ".png",
		"decal file matches decal id: " .. decal.id
	)
	check(SkinSwatches.decalById(decal.id) == decal, "decalById finds: " .. decal.id)
end
check(SkinSwatches.decalById("decal_flames_side") ~= nil, "decal_flames_side present")
check(SkinSwatches.decalById("decal_number_roundel") ~= nil, "decal_number_roundel present")
check(SkinSwatches.decalById(nil) == nil, "decalById(nil) returns nil")

-- Contract safety under raw harness globals (nil parent & nil callback)
local rawRow = SkinSwatches.createDecalPickerRow(nil, nil, nil)
check(rawRow ~= nil, "createDecalPickerRow handles nil parent and nil callback safely")

-- Contract verification with recording UI mock
local origNew = Instance.new
local origFromOffset = UDim2.fromOffset

local function makeSpyEnv()
	local created: { any } = {}
	local function newObj(className: string)
		local attrs: { [string]: any } = {}
		local children: { any } = {}
		local listeners: { () -> () } = {}
		local obj: any = {
			ClassName = className,
			ZIndex = 1,
			_children = children,
			_attrs = attrs,
			_listeners = listeners,
			Activated = {
				Connect = function(_, fn: () -> ())
					table.insert(listeners, fn)
					return { Disconnect = function() end }
				end,
			},
			SetAttribute = function(_, k: string, v: any)
				attrs[k] = v
			end,
			GetAttribute = function(_, k: string)
				return attrs[k]
			end,
		}
		local mt = {
			__newindex = function(t, k, v)
				rawset(t, k, v)
				if k == "Parent" and type(v) == "table" and type(v._children) == "table" then
					table.insert(v._children, t)
				end
			end,
		}
		setmetatable(obj, mt)
		table.insert(created, obj)
		return obj
	end
	return created, newObj
end

local created, newObj = makeSpyEnv()
Instance.new = newObj :: any
UDim2.fromOffset = function(x: number, y: number)
	return { X = { Offset = x }, Y = { Offset = y } } :: any
end

local ok, err = pcall(function()
	local fakeParent = newObj("Frame")
	local pickedList: { string } = {}
	local row: any = SkinSwatches.createDecalPickerRow(
		fakeParent,
		"decal_flames_side",
		function(decal)
			table.insert(pickedList, decal.id)
		end
	)

	check(row.Name == "DecalPickerRow", "picker row named DecalPickerRow")
	check(row.Parent == fakeParent, "picker row parented to parent")
	check(row.BackgroundColor3 == UiKit.PALETTE.INK, "picker row uses UiKit.PALETTE.INK background")

	local grid: any = nil
	local buttons: { any } = {}
	for _, child in row._children do
		if child.ClassName == "UIGridLayout" then
			grid = child
		elseif child.ClassName == "TextButton" then
			table.insert(buttons, child)
		end
	end
	check(grid ~= nil, "UIGridLayout present in DecalPickerRow")
	check(grid.CellSize.X.Offset >= 44 and grid.CellSize.Y.Offset >= 44, "grid cell >= 44x44 px")
	check(#buttons == 8, "8 decal buttons created in DecalPickerRow")

	local strokesById: { [string]: any } = {}
	local btnsById: { [string]: any } = {}
	for _, btn in buttons do
		local id = btn:GetAttribute("DecalId")
		local file = btn:GetAttribute("DecalFile")
		check(type(id) == "string" and type(file) == "string", "button stores DecalId & DecalFile")
		check(
			btn.Size.X.Offset >= 44 and btn.Size.Y.Offset >= 44,
			"button size >= 44x44 px: " .. id
		)
		check(btn.BackgroundColor3 == UiKit.PALETTE.CARD, "button uses UiKit.PALETTE.CARD: " .. id)
		local stroke: any = nil
		for _, sub in btn._children do
			if sub.ClassName == "UIStroke" then
				stroke = sub
			end
		end
		check(stroke ~= nil, "UIStroke selection ring present: " .. id)
		strokesById[id] = stroke
		btnsById[id] = btn
	end

	check(
		strokesById["decal_flames_side"].Color == UiKit.PALETTE.GOLD,
		"initial selected decal has gold selection ring"
	)
	check(
		strokesById["decal_number_roundel"].Color == UiKit.PALETTE.MUTED,
		"unselected decal has muted ring"
	)

	-- Simulate tap on decal_number_roundel
	for _, fn in btnsById["decal_number_roundel"]._listeners do
		fn()
	end
	check(
		#pickedList == 1 and pickedList[1] == "decal_number_roundel",
		"onSelect invoked with clicked decal"
	)
	check(
		strokesById["decal_number_roundel"].Color == UiKit.PALETTE.GOLD,
		"clicked decal gets gold selection ring"
	)
	check(
		strokesById["decal_flames_side"].Color == UiKit.PALETTE.MUTED,
		"previously selected decal reverts to muted ring"
	)

	-- Nil callback safety when clicking
	local row2: any = SkinSwatches.createDecalPickerRow(fakeParent, "unknown_decal", nil)
	for _, child in row2._children do
		if child.ClassName == "TextButton" then
			for _, fn in child._listeners do
				fn()
			end
			break
		end
	end
end)

Instance.new = origNew
UDim2.fromOffset = origFromOffset
if not ok then
	error(err)
end
check(#created > 0, "spy captured UI instances")

-- G86: Colorblind-safe rarity colors remain distinct from red/green & use UiKit.PALETTE tokens in decorateSwatch
local cbUncommon = SkinSwatches.rarityColor(2, true)
local cbMythic = SkinSwatches.rarityColor(6, true)
check(
	cbUncommon == SkinSwatches.COLORBLIND_RARITY_COLORS[2],
	"colorblind Uncommon uses teal-cyan swatch"
)
check(
	cbMythic == SkinSwatches.COLORBLIND_RARITY_COLORS[6],
	"colorblind Mythic uses vermilion swatch"
)
check(
	cbUncommon ~= SkinSwatches.RARITY_COLORS[2],
	"colorblind Uncommon separates from standard green"
)
check(
	SkinSwatches.rarityColor(3, false) == SkinSwatches.RARITY_COLORS[3],
	"standard palette rarityColor(3, false) stays unchanged"
)

-- G163: 4:1 luminance contrast across rarity borders, colorblind borders, and plate presets
local darkCardBg = UiKit.PALETTE_RGB.CARD
local darkInkBg = UiKit.PALETTE_RGB.INK
for rarity = 0, 6 do
	local stdCol = SkinSwatches.RARITY_RGB[rarity]
	local cbCol = SkinSwatches.COLORBLIND_RARITY_RGB[rarity]
	check(
		SkinSwatches.meetsContrast(stdCol, darkCardBg, 4.0)
			and SkinSwatches.meetsContrast(stdCol, darkInkBg, 4.0),
		string.format("standard rarity %d border meets >= 4.0:1 luminance contrast", rarity)
	)
	check(
		SkinSwatches.meetsContrast(cbCol, darkCardBg, 4.0)
			and SkinSwatches.meetsContrast(cbCol, darkInkBg, 4.0),
		string.format("colorblind rarity %d border meets >= 4.0:1 luminance contrast", rarity)
	)
end
for _, plate in SkinSwatches.PLATES do
	check(
		SkinSwatches.meetsContrast(plate.fgRgb, plate.bgRgb, 4.0),
		"plate " .. plate.id .. " foreground/background meets >= 4.0:1 luminance contrast"
	)
end
local cbU = SkinSwatches.COLORBLIND_RARITY_RGB[2]
local cbM = SkinSwatches.COLORBLIND_RARITY_RGB[6]
local dr, dg, db = cbU[1] - cbM[1], cbU[2] - cbM[2], cbU[3] - cbM[3]
check(
	math.sqrt(dr * dr + dg * dg + db * db) >= 90,
	"colorblind Uncommon vs Mythic swatch border maintains strong separation"
)
