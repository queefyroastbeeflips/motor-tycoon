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
end
