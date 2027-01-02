-- Offline checks for IconSheet atlas coords, shop/part mappings, unlock strings, and responsive breakpoints (G10).
local load = newServer({}, nil)
local IconSheet = load("IconSheet")
local Shops = load("Shops")
local Parts = load("Parts")
local Progression = load("Progression")
local UiKit = load("UiKit")

for _, slot in Parts.SLOTS do
	local key = IconSheet.keyForPart(slot)
	check(
		IconSheet.TILES[key] ~= nil,
		"part slot " .. slot .. " has an icon tile: " .. tostring(key)
	)
	local x, y, tile = IconSheet.rectFor(key)
	check(
		x >= 0
			and x < 1792
			and y >= 0
			and y < 1280
			and tile == 256
			and x % 256 == 0
			and y % 256 == 0,
		"part slot " .. slot .. " rect inside 7x5 sheet"
	)
end

for shopId, shop in Shops do
	for _, item in shop.items do
		local key = IconSheet.keyForShopItem(item.itemId, item.kind)
		check(IconSheet.TILES[key] ~= nil, shopId .. "/" .. item.itemId .. " maps to icon tile")
		local x, y, tile = IconSheet.rectFor(key)
		check(
			x >= 0 and x < 1792 and y >= 0 and y < 1280 and tile == 256,
			item.itemId .. " rect valid"
		)
		if item.stock == "Restricted" and (item.unlockTier or 0) > 0 then
			local req = IconSheet.unlockRequirement(item.unlockTier, Progression, UiKit.money)
			check(
				string.find(req, "Tier " .. tostring(item.unlockTier), 1, true) ~= nil
					and string.find(req, "earned", 1, true) ~= nil,
				item.itemId .. " unlock requirement includes tier and earnings: " .. req
			)
		end
	end
end

for _, part in Parts.LIST do
	if part.unlockTier > 0 then
		local req = IconSheet.unlockRequirement(part.unlockTier, Progression, UiKit.money)
		check(
			string.find(req, "Tier " .. tostring(part.unlockTier), 1, true) ~= nil,
			part.id .. " unlock requirement includes tier"
		)
	end
end

check(IconSheet.isCompactCard(360) == true, "360x640 uses compact two-band card layout")
check(IconSheet.isCompactCard(640) == false, "640x360 uses horizontal card layout")
check(IconSheet.isCompactCard(1920) == false, "1920x1080 uses horizontal card layout")

for _, vehicleId in { "RecoveryBuggy", "HeavyWrecker", "RollbackWrecker", "DumpTruck", "DuneBuggy" } do
	check(
		IconSheet.keyForVehicle(vehicleId) == vehicleId,
		vehicleId .. " resolves to its bespoke icon tile"
	)
	local vx, vy, vtile = IconSheet.rectFor(vehicleId)
	check(
		vx >= 0 and vx < 1792 and vy == 1024 and vtile == 256 and vx % 256 == 0,
		vehicleId .. " rect sits on row 4 of 7x5 sheet"
	)
end

-- G122: Verify all 33 tiles occupy unique grid coordinates without overlaps or gaps in slots 0..32
local seenSlots: { [string]: string } = {}
local slotCount = 0
for tileKey, coord in IconSheet.TILES do
	slotCount += 1
	local slotId = tostring(coord.col) .. "," .. tostring(coord.row)
	check(
		coord.col >= 0 and coord.col < 7 and coord.row >= 0 and coord.row < 5,
		tileKey .. " coordinate inside 7x5 sheet"
	)
	check(
		seenSlots[slotId] == nil,
		"unique tile slot " .. slotId .. " for " .. tileKey .. " vs " .. tostring(seenSlots[slotId])
	)
	seenSlots[slotId] = tileKey
end
check(slotCount == 33, "IconSheet.TILES contains exactly 33 entries")
for idx = 0, 32 do
	local slotId = tostring(idx % 7) .. "," .. tostring(math.floor(idx / 7))
	check(seenSlots[slotId] ~= nil, "contiguous 7x5 slot occupied at (" .. slotId .. ")")
end

-- Fallback vs SHEET_ID badge toggle check
do
	local created: { [string]: any } = {}
	local savedNew = (Instance :: any).new
	local savedV2New = (Vector2 :: any).new;
	(Instance :: any).new = function(_cls: string)
		local obj: any = {}
		return setmetatable(obj, {
			__newindex = function(t, k, v)
				rawset(t, k, v)
				if k == "Name" and type(v) == "string" then
					created[v] = t
				end
			end,
			__index = function()
				return nil
			end,
		})
	end
	(Vector2 :: any).new = function(vx: number?, vy: number?)
		return { X = vx or 0, Y = vy or 0 }
	end

	local parent = Instance.new("Frame")
	IconSheet.createIconBadge(parent, "Coins", 44, UDim2.fromOffset(0, 0), Color3.new(1, 1, 1))
	local imgOff = created.SheetIcon
	local tagOff = created.FallbackTag
	check(
		imgOff ~= nil
			and tagOff ~= nil
			and imgOff.Visible == false
			and tagOff.Visible == true
			and tagOff.Text == "CSH",
		"createIconBadge shows fallback glyph when SHEET_ID is empty"
	)

	created = {}
	local savedId = IconSheet.SHEET_ID
	IconSheet.SHEET_ID = "rbxassetid://123456789"
	IconSheet.createIconBadge(parent, "Coins", 44, UDim2.fromOffset(0, 0), Color3.new(1, 1, 1))
	local imgOn = created.SheetIcon
	local tagOn = created.FallbackTag
	IconSheet.SHEET_ID = savedId;
	(Instance :: any).new = savedNew;
	(Vector2 :: any).new = savedV2New
	check(
		imgOn ~= nil
			and tagOn ~= nil
			and imgOn.Visible == true
			and tagOn.Visible == false
			and imgOn.ImageRectOffset.X == 768
			and imgOn.ImageRectOffset.Y == 256,
		"createIconBadge shows aligned SheetIcon when SHEET_ID is set"
	)

	-- G144: verify every tile has a short crisp fallback glyph and locked badge state preserves legible dim transparency.
	for tileKey, _ in IconSheet.TILES do
		local glyph = IconSheet.fallbackGlyph(tileKey)
		check(
			type(glyph) == "string" and #glyph >= 2 and #glyph <= 3,
			tileKey .. " fallback glyph is 2-3 chars: " .. tostring(glyph)
		)
	end

	created = {}
	savedNew = (Instance :: any).new
	savedV2New = (Vector2 :: any).new;
	(Instance :: any).new = function(_cls: string)
		local obj: any = {}
		return setmetatable(obj, {
			__newindex = function(t, k, v)
				rawset(t, k, v)
				if k == "Name" and type(v) == "string" then
					created[v] = t
				end
			end,
			__index = function()
				return nil
			end,
		})
	end
	(Vector2 :: any).new = function(vx: number?, vy: number?)
		return { X = vx or 0, Y = vy or 0 }
	end
	IconSheet.createIconBadge(
		parent,
		"Coins",
		44,
		UDim2.fromOffset(0, 0),
		Color3.new(1, 1, 1),
		true
	)
	local lockedImg = created.SheetIcon
	local lockedTag = created.FallbackTag;
	(Instance :: any).new = savedNew;
	(Vector2 :: any).new = savedV2New
	check(
		lockedImg ~= nil
			and lockedImg.ImageTransparency == 0.45
			and lockedTag ~= nil
			and lockedTag.Text == "LCK\nCSH"
			and lockedTag.TextTransparency == 0.35,
		"createIconBadge locked state sets legible dimmed transparency and LCK prefix"
	)

	-- G169: verify every tile resolves cleanly via createIconBadge and all 33 BadgeHelper entries map to valid sheet rects.
	savedNew = (Instance :: any).new
	savedV2New = (Vector2 :: any).new
	savedId = IconSheet.SHEET_ID;
	(Instance :: any).new = function(_cls: string)
		local obj: any = {}
		return setmetatable(obj, {
			__newindex = function(t, k, v)
				rawset(t, k, v)
				if k == "Name" and type(v) == "string" then
					created[v] = t
				end
			end,
			__index = function()
				return nil
			end,
		})
	end
	(Vector2 :: any).new = function(vx: number?, vy: number?)
		return { X = vx or 0, Y = vy or 0 }
	end
	IconSheet.SHEET_ID = "rbxassetid://999888777"
	for tileKey in IconSheet.TILES do
		created = {}
		IconSheet.createIconBadge(parent, tileKey, 44, UDim2.fromOffset(0, 0), Color3.new(1, 1, 1))
		local ex, ey, esz = IconSheet.rectFor(tileKey)
		local sheetIcon = created.SheetIcon
		check(
			sheetIcon ~= nil
				and sheetIcon.ImageRectOffset.X == ex
				and sheetIcon.ImageRectOffset.Y == ey
				and sheetIcon.ImageRectSize.X == esz
				and sheetIcon.ImageRectSize.Y == esz
				and sheetIcon.ScaleType == Enum.ScaleType.Fit,
			"createIconBadge aligns ImageRectOffset/Size and Fit scale for " .. tileKey
		)
	end
	IconSheet.SHEET_ID = savedId;
	(Instance :: any).new = savedNew;
	(Vector2 :: any).new = savedV2New
end

-- G169: BadgeHelper 33-badge parity + WCAG >= 4.0:1 relative luminance across badge/icon/minimap art palettes.
do
	local BadgeHelper = load("BadgeHelper")
	local list = BadgeHelper.list()
	check(#list == 33, "BadgeHelper.list() returns all 33 badges matching make_badges.py")
	for _, meta in list do
		check(IconSheet.hasBadge(meta.key), "IconSheet maps badge " .. meta.key)
		local tile = IconSheet.keyForBadge(meta.key)
		local bx, by, bsz = IconSheet.rectFor(tile)
		check(
			bx >= 0 and bx < 1792 and by >= 0 and by < 1280 and bsz == 256,
			"badge " .. meta.key .. " tile rect valid"
		)
	end

	local BADGE_SLATE = { 46, 52, 66 }
	local ICON_BADGE_BG = { 32, 37, 48 }
	local ICON_LOCKED_BG = { 28, 31, 40 }
	local MINIMAP_DARK = { 24, 28, 36 }
	local MINIMAP_SHEET = { 32, 36, 46 }

	local BADGE_ACCENTS: { [string]: { number } } = {
		ORANGE = { 255, 140, 40 },
		GOLD = { 255, 205, 60 },
		STEEL = { 150, 160, 175 },
		LIGHT = { 236, 240, 247 },
		GREEN = { 76, 224, 150 },
		BLUE = { 77, 166, 255 },
		PURPLE = { 196, 128, 255 },
		RED = { 255, 96, 96 },
		COPPER = { 220, 128, 64 },
		CYAN = { 90, 235, 245 },
	}
	for name, rgb in BADGE_ACCENTS do
		local ratio = UiKit.contrastRatioRgb(rgb, BADGE_SLATE)
		check(
			ratio >= 4.0,
			string.format("G169 badge accent %s on SLATE ratio %.2f >= 4.0", name, ratio)
		)
	end
	check(
		UiKit.contrastRatioRgb({ 120, 62, 22 }, { 255, 205, 60 }) >= 4.0,
		"G169 badge coin BRONZE detail on GOLD >= 4.0:1"
	)

	local ICON_ACCENTS: { [string]: { number } } = {
		ORANGE = { 255, 140, 40 },
		STEEL = { 150, 160, 175 },
		LIGHT = { 235, 238, 242 },
		BLUE = { 70, 150, 220 },
		COPPER = { 220, 128, 64 },
		GOLD = { 250, 200, 50 },
		GLASS = { 150, 210, 240 },
		RIM = { 236, 240, 247 },
		SPECTRAL = { 120, 235, 250 },
	}
	for name, rgb in ICON_ACCENTS do
		local ratioCard = UiKit.contrastRatioRgb(rgb, ICON_BADGE_BG)
		local ratioSheet = UiKit.contrastRatioRgb(rgb, { 44, 48, 60 })
		check(
			ratioCard >= 4.0 and ratioSheet >= 4.0,
			string.format("G169 icon accent %s meets >= 4.0:1 on badge & sheet bg", name)
		)
	end

	local MINIMAP_ACCENTS: { [string]: { number } } = {
		LIGHT = { 242, 245, 250 },
		BLUE = { 90, 170, 255 },
		GREEN = { 72, 224, 165 },
		GOLD = { 255, 205, 60 },
		STEEL = { 170, 175, 185 },
		ORANGE = { 255, 140, 40 },
	}
	for name, rgb in MINIMAP_ACCENTS do
		local ratioDark = UiKit.contrastRatioRgb(rgb, MINIMAP_DARK)
		local ratioSheet = UiKit.contrastRatioRgb(rgb, MINIMAP_SHEET)
		check(
			ratioDark >= 4.0 and ratioSheet >= 4.0,
			string.format("G169 minimap accent %s meets >= 4.0:1 on dark & sheet bg", name)
		)
	end
	check(
		UiKit.contrastRatioRgb({ 255, 205, 60 }, { 60, 68, 86 }) >= 4.0,
		"G169 minimap unknown ? GOLD on disc >= 4.0:1"
	)

	for _, pal in { UiKit.PALETTE_RGB, UiKit.COLORBLIND_RGB } do
		for _, tok in { "TEXT", "GOLD", "SUCCESS_TEXT", "INFO_TEXT", "WARN_TEXT" } do
			check(
				UiKit.contrastRatioRgb(pal[tok], ICON_BADGE_BG) >= 4.0
					and UiKit.contrastRatioRgb(pal[tok], ICON_LOCKED_BG) >= 4.0,
				"G169 IconBadge surface contrast >= 4.0:1 for " .. tok
			)
		end
	end

	-- G209: IconSheet & BadgeHelper eliminate raw Color3.fromRGB tokens in favor of live UiKit contrast tokens
	local CLIENT_SOURCES = (getfenv and getfenv(1).CLIENT_UI_SOURCES)
		or _G.CLIENT_UI_SOURCES
		or CLIENT_UI_SOURCES
	if type(CLIENT_SOURCES) == "table" then
		for _, modName in { "IconSheet.luau", "BadgeHelper.luau", "ShopCardHelper.luau" } do
			local modSrc = CLIENT_SOURCES[modName] or ""
			check(
				string.find(modSrc, "Color3.fromRGB", 1, true) == nil,
				"G209: " .. modName .. " has zero raw Color3.fromRGB tokens"
			)
		end
	end
	for _, cb in { false, true } do
		UiKit.setColorblindSafe(cb)
		local expectedInk = UiKit.activePalette(cb).INK
		local expectedTrack = UiKit.activePalette(cb).TRACK
		check(
			IconSheet.badgeBackgroundColor(false) == expectedInk
				and IconSheet.badgeBackgroundColor(true) == expectedTrack,
			"G209: IconSheet.badgeBackgroundColor tracks live palette cb=" .. tostring(cb)
		)
		for _, earned in { false, true } do
			local vis = BadgeHelper.visualFor(earned)
			check(
				UiKit.contrastRatioRgb(vis.titleRgb, vis.cardRgb) >= 4.5,
				"G209: BadgeHelper title contrast >= 4.5:1 cb="
					.. tostring(cb)
					.. " earned="
					.. tostring(earned)
			)
		end
	end
	UiKit.setColorblindSafe(false)
end
