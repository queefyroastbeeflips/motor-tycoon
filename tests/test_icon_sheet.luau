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
