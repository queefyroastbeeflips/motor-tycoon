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
			FindFirstChildOfClass = function(_, targetClass: string)
				for _, ch in children do
					if ch.ClassName == targetClass then
						return ch
					end
				end
				return nil
			end,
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
		local textLim: any = nil
		for _, sub in btn._children do
			if sub.ClassName == "UIStroke" then
				stroke = sub
			elseif sub.ClassName == "UITextSizeConstraint" then
				textLim = sub
			end
		end
		check(stroke ~= nil, "UIStroke selection ring present: " .. id)
		check(
			textLim ~= nil
				and textLim.MinTextSize >= UiKit.MIN_BODY_TEXT
				and textLim.MaxTextSize >= UiKit.MIN_BODY_TEXT,
			"decal button text constraint >= 14 px MIN_BODY_TEXT: " .. id
		)
		check(
			btn.TextWrapped == true and btn.TextTruncate == Enum.TextTruncate.AtEnd,
			"decal button wraps and truncates cleanly: " .. id
		)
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

	-- G175: decorateSwatch FinishTag >= 14 px constraint + live palette sync on row & swatch
	local swatchBtn: any = newObj("TextButton")
	SkinSwatches.decorateSwatch(swatchBtn, "metallic", 2, nil, nil, false)
	local swStroke = swatchBtn:FindFirstChildOfClass("UIStroke")
	local finishTag: any = nil
	for _, ch in swatchBtn._children do
		if ch.Name == "FinishTag" then
			finishTag = ch
		end
	end
	check(
		swStroke ~= nil and swStroke.Color == SkinSwatches.RARITY_COLORS[2],
		"decorateSwatch applies rarity stroke"
	)
	check(finishTag ~= nil and finishTag.Text == "METALLIC", "decorateSwatch adds FinishTag")
	check(
		finishTag.Size.X.Offset >= 48 and finishTag.Size.Y.Offset >= 18,
		"FinishTag sized for >= 14 px text"
	)
	local finishLim: any = nil
	for _, ch in finishTag._children do
		if ch.ClassName == "UITextSizeConstraint" then
			finishLim = ch
		end
	end
	check(
		finishLim ~= nil and finishLim.MinTextSize >= UiKit.MIN_BODY_TEXT,
		"FinishTag enforces >= 14 px UiKit.MIN_BODY_TEXT"
	)

	UiKit.setColorblindSafe(true)
	check(
		row.BackgroundColor3 == UiKit.COLORBLIND_PALETTE.INK
			and btnsById["decal_number_roundel"].BackgroundColor3 == UiKit.COLORBLIND_PALETTE.CARD
			and strokesById["decal_number_roundel"].Color == UiKit.COLORBLIND_PALETTE.GOLD
			and strokesById["decal_flames_side"].Color == UiKit.COLORBLIND_PALETTE.MUTED,
		"G175: DecalPickerRow syncs live to COLORBLIND_PALETTE"
	)
	check(
		swStroke.Color == SkinSwatches.COLORBLIND_RARITY_COLORS[2]
			and finishTag.BackgroundColor3 == UiKit.COLORBLIND_PALETTE.TRACK
			and finishTag.TextColor3 == UiKit.COLORBLIND_PALETTE.TEXT,
		"G175: decorateSwatch syncs live to COLORBLIND_PALETTE"
	)
	UiKit.setColorblindSafe(false)
	check(
		row.BackgroundColor3 == UiKit.STANDARD_PALETTE.INK
			and swStroke.Color == SkinSwatches.RARITY_COLORS[2],
		"G175: DecalPickerRow & decorateSwatch restore STANDARD_PALETTE"
	)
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

-- G175: Static source audit & runtime PreferredTextSize (1.4x) scaling
local allClientSources = (getfenv and getfenv(1).ALL_CLIENT_SOURCES)
	or _G.ALL_CLIENT_SOURCES
	or ALL_CLIENT_SOURCES
check(typeof(allClientSources) == "table", "ALL_CLIENT_SOURCES injected by run_tests")
local skinSrc = allClientSources["SkinSwatches.luau"] or ""
check(
	string.find(skinSrc, "MIN_READABLE_TEXT", 1, true) == nil
		and string.find(skinSrc, "UiKit.MIN_BODY_TEXT", 1, true) ~= nil,
	"G175: SkinSwatches removes 11 px MIN_READABLE_TEXT and enforces 14 px UiKit.MIN_BODY_TEXT"
)
check(
	string.find(skinSrc, "local P = UiKit.PALETTE", 1, true) == nil
		and string.find(skinSrc, "UiKit.onPaletteChanged", 1, true) ~= nil
		and string.find(skinSrc, "PreferredTextSize", 1, true) ~= nil,
	"G175: SkinSwatches removes stale P cache and binds UiKit.onPaletteChanged + PreferredTextSize"
)

do
	local prefListeners: { () -> () } = {}
	local mockGuiService: any = {
		PreferredTextSize = "Medium",
		GetPropertyChangedSignal = function(_, prop: string)
			return {
				Connect = function(_, fn: () -> ())
					if prop == "PreferredTextSize" then
						table.insert(prefListeners, fn)
					end
					return { Disconnect = function() end }
				end,
			}
		end,
	}
	local scaledLoad = newServer({}, { GuiService = mockGuiService })
	local ScaledUiKit = scaledLoad("UiKit")
	local ScaledSwatches = scaledLoad("SkinSwatches")

	local _, spyNew = makeSpyEnv()
	Instance.new = spyNew :: any
	UDim2.fromOffset = function(x: number, y: number)
		return { X = { Offset = x }, Y = { Offset = y } } :: any
	end
	local scaleOk, scaleErr = pcall(function()
		local scaledRow: any = ScaledSwatches.createDecalPickerRow(nil, "decal_flames_side", nil)
		local scaledBtn: any = spyNew("TextButton")
		ScaledSwatches.decorateSwatch(scaledBtn, "gloss", 3, nil, nil, false)

		mockGuiService.PreferredTextSize = "Largest"
		for _, fn in prefListeners do
			fn()
		end

		local scaledGrid: any = nil
		local firstDecalBtn: any = nil
		for _, ch in scaledRow._children do
			if ch.ClassName == "UIGridLayout" then
				scaledGrid = ch
			elseif ch.ClassName == "TextButton" and not firstDecalBtn then
				firstDecalBtn = ch
			end
		end
		local decalLim: any = nil
		for _, ch in firstDecalBtn._children do
			if ch.ClassName == "UITextSizeConstraint" then
				decalLim = ch
			end
		end
		local tag: any = nil
		for _, ch in scaledBtn._children do
			if ch.Name == "FinishTag" then
				tag = ch
			end
		end
		local tagLim: any = nil
		for _, ch in tag._children do
			if ch.ClassName == "UITextSizeConstraint" then
				tagLim = ch
			end
		end
		check(
			ScaledUiKit.textScale() == 1.4
				and scaledGrid.CellSize.X.Offset >= 62
				and firstDecalBtn.Size.X.Offset >= 62
				and decalLim.MinTextSize == 14
				and decalLim.MaxTextSize == 20,
			"G175: DecalPickerRow scales cell size (>= 62 px) and text constraint (20 px) at 1.4x"
		)
		check(
			tag.Size.X.Offset >= 73
				and tag.Size.Y.Offset >= 24
				and tagLim.MinTextSize == 14
				and tagLim.MaxTextSize == 20,
			"G175/G200: decorateSwatch FinishTag scales badge (>=73x24) and text constraint (20 px) at 1.4x"
		)
	end)
	Instance.new = origNew
	UDim2.fromOffset = origFromOffset
	if not scaleOk then
		error(scaleErr)
	end
end

-- G200: SkinSwatches.readableTextOn chooses >= 4.5:1 contrast across light, yellow, mid, and dark swatches
for _, sampleRgb in
	{
		{ 240, 240, 240 },
		{ 245, 205, 48 },
		{ 215, 108, 36 },
		{ 70, 150, 220 },
		{ 24, 28, 36 },
	}
do
	local fg, ratio = SkinSwatches.readableTextOn(sampleRgb)
	check(
		fg ~= nil and ratio >= 4.5,
		string.format(
			"G200: readableTextOn(%d,%d,%d) ratio %.2f >= 4.5",
			sampleRgb[1],
			sampleRgb[2],
			sampleRgb[3],
			ratio
		)
	)
end

-- G231: All rarity tiers & mid-tone swatches meet >= 4.5:1 text / >= 3.0:1 chrome contrast across Standard & Colorblind Safe palettes
for _, cb in { false, true } do
	UiKit.setColorblindSafe(cb)
	local palRgb = if cb then UiKit.COLORBLIND_RGB else UiKit.PALETTE_RGB
	local rarityMap = if cb then SkinSwatches.COLORBLIND_RARITY_RGB else SkinSwatches.RARITY_RGB
	for rarity = 0, 6 do
		local col = SkinSwatches.rarityColor(rarity, cb)
		local rgb = rarityMap[rarity]
		check(
			col ~= nil
				and rgb ~= nil
				and UiKit.contrastRatioRgb(rgb, palRgb.INK) >= 4.5
				and UiKit.contrastRatioRgb(rgb, palRgb.CARD) >= 4.5
				and UiKit.contrastRatioRgb(rgb, palRgb.ROW) >= 3.0,
			string.format(
				"G231: rarityColor(%d, cb=%s) meets >= 4.5 INK/CARD & >= 3.0 ROW contrast",
				rarity,
				tostring(cb)
			)
		)
	end
end
UiKit.setColorblindSafe(false)
for _, midRgb in { { 120, 125, 130 }, { 45, 140, 75 }, { 195, 120, 48 } } do
	local fg, ratio = SkinSwatches.readableTextOn(midRgb)
	check(
		fg ~= nil and ratio >= 4.5,
		string.format(
			"G231: mid-tone readableTextOn(%d,%d,%d) picks >= 4.5:1 foreground (%.2f)",
			midRgb[1],
			midRgb[2],
			midRgb[3],
			ratio
		)
	)
end
