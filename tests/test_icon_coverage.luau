-- Offline icon key coverage checks across Badges, Pass, Shops, and Regions (G37).
local load = newServer({}, nil)
local IconSheet = load("IconSheet")
local Badges = load("Badges")
local Pass = load("Pass")
local Shops = load("Shops")
local Regions = load("Regions")

local SHEET_W = IconSheet.COLS * IconSheet.TILE_SIZE
local SHEET_H = 4 * IconSheet.TILE_SIZE

local function checkTileValid(tile: string, context: string)
	check(
		IconSheet.hasTile(tile),
		context .. " tile missing from IconSheet.TILES: " .. tostring(tile)
	)
	check(IconSheet.hasTag(tile), context .. " tile missing fallback tag: " .. tostring(tile))
	local tag = IconSheet.tagFor(tile)
	check(typeof(tag) == "string" and #tag > 0, context .. " has non-empty fallback tag")
	local x, y, size = IconSheet.rectFor(tile)
	check(
		x >= 0
			and x < SHEET_W
			and y >= 0
			and y < SHEET_H
			and size == IconSheet.TILE_SIZE
			and x % IconSheet.TILE_SIZE == 0
			and y % IconSheet.TILE_SIZE == 0,
		context .. " rect fits 7x4 atlas: " .. tostring(tile)
	)
end

-- 1. Every atlas tile in IconSheet.TILES must have a documented fallback glyph.
local tileCount = 0
for tileKey in IconSheet.TILES do
	tileCount += 1
	checkTileValid(tileKey, "IconSheet.TILES." .. tileKey)
end
check(tileCount == 28, "expected 28 atlas tiles in IconSheet.TILES")

-- 2. Badges: every key in Config/Badges.IDS must have an IconSheet mapping and fallback code.
local badgeCount = 0
for badgeKey in Badges.IDS do
	badgeCount += 1
	check(
		IconSheet.hasBadge(badgeKey),
		"Badges.IDS." .. badgeKey .. " missing IconSheet badge mapping"
	)
	local tile = IconSheet.keyForBadge(badgeKey)
	checkTileValid(tile, "Badge:" .. badgeKey)
	local badgeTag = IconSheet.tagForBadge(badgeKey)
	check(
		typeof(badgeTag) == "string" and #badgeTag > 0,
		"Badge:" .. badgeKey .. " has non-empty fallback code"
	)
end
check(badgeCount >= 28, "covered all Config/Badges.IDS entries")

for objectiveId, badgeKey in Badges.OBJECTIVE do
	check(
		IconSheet.hasBadge(badgeKey),
		"Badges.OBJECTIVE." .. objectiveId .. " -> " .. badgeKey .. " has IconSheet mapping"
	)
end
for wreckId, badgeKey in Badges.WRECK do
	check(
		IconSheet.hasBadge(badgeKey),
		"Badges.WRECK." .. wreckId .. " -> " .. badgeKey .. " has IconSheet mapping"
	)
end

-- 3. Season Pass: every tier reward (free + premium) must resolve via tile or documented kind fallback.
local passChecks = 0
for lvl, tier in Pass.LEVELS do
	for _, entry in
		{ { track = "free", reward = tier.free }, { track = "premium", reward = tier.premium } }
	do
		local reward = entry.reward
		local label = "Pass.L" .. tostring(lvl) .. "." .. entry.track
		check(
			IconSheet.hasPassReward(reward.iconKey, reward.kind),
			label .. " iconKey missing from IconSheet: " .. tostring(reward.iconKey)
		)
		check(
			IconSheet.hasPassKind(reward.kind),
			label .. " kind missing fallback mapping: " .. tostring(reward.kind)
		)
		local tile = IconSheet.keyForPassReward(reward.iconKey, reward.kind)
		checkTileValid(tile, label)
		local kindTile = IconSheet.keyForPassReward(nil, reward.kind)
		checkTileValid(kindTile, label .. ".kindFallback")
		passChecks += 1
	end
end
check(passChecks == Pass.MAX_LEVEL * 2, "checked all 40 free + 40 premium Pass tiers")

-- 4. Shops: every item in Config/Shops must have an explicit IconSheet mapping and valid tile/tag.
local shopItemCount = 0
for shopId, shop in Shops do
	for _, item in shop.items do
		shopItemCount += 1
		local ctx = "Shop:" .. shopId .. "/" .. item.itemId
		check(IconSheet.hasShopItem(item.itemId), ctx .. " missing explicit IconSheet mapping")
		local tile = IconSheet.keyForShopItem(item.itemId, item.kind)
		checkTileValid(tile, ctx)
	end
end
check(shopItemCount >= 24, "covered all Config/Shops items")

-- Verify documented kind fallbacks for Shop items.
check(
	IconSheet.keyForShopItem("__UnknownVehicle", "Vehicle") == "Wheel",
	"Vehicle fallback uses Wheel"
)
check(IconSheet.keyForShopItem("__UnknownTool", "Tool") == "Torch", "Tool fallback uses Torch")
check(
	IconSheet.keyForShopItem("__UnknownMachine", "Machine") == "Gear",
	"Machine fallback uses Gear"
)
check(IconSheet.keyForShopItem("__UnknownOther", "Other") == "Bolts", "Other fallback uses Bolts")

-- 5. Regions: every region in Config/Regions.list (non-secret + secret fallback) must be covered.
local nonSecretCount = 0
local secretCount = 0
for _, region in Regions.list do
	local isSecret = region.secret == true
	if isSecret then
		secretCount += 1
	else
		nonSecretCount += 1
	end
	local ctx = "Region:" .. region.id
	check(IconSheet.hasRegion(region.id, isSecret), ctx .. " missing IconSheet region mapping")
	local tile = IconSheet.keyForRegion(region.id, isSecret)
	checkTileValid(tile, ctx)
	local regionTag = IconSheet.tagForRegion(region.id, isSecret)
	check(typeof(regionTag) == "string" and #regionTag > 0, ctx .. " has non-empty fallback code")
	if isSecret then
		check(tile == "SpectralChrome", ctx .. " uses documented secret fallback tile")
		check(regionTag == "???", ctx .. " uses documented secret fallback code")
		check(
			IconSheet.keyForRegion(region.id) == "SpectralChrome",
			ctx .. " resolves secret fallback even without flag"
		)
	end
end
check(nonSecretCount >= 7, "covered all non-secret regions")
check(secretCount >= 1, "covered secret region(s) via secret fallback")
check(
	IconSheet.hasRegion("__AnySecretRegion", true)
		and IconSheet.keyForRegion("__AnySecretRegion", true) == "SpectralChrome"
		and IconSheet.tagForRegion("__AnySecretRegion", true) == "???",
	"secret region fallback works for any secret=true region"
)

-- 6. Negative checks: unmapped keys must report missing so coverage gaps cannot silently pass.
check(not IconSheet.hasBadge("__missing_badge"), "unmapped badge fails hasBadge")
check(
	not IconSheet.hasPassReward("__MissingTile", "coins"),
	"unknown Pass iconKey fails hasPassReward"
)
check(not IconSheet.hasShopItem("__MissingShopItem"), "unmapped shop item fails hasShopItem")
check(
	not IconSheet.hasRegion("__MissingRegion", false),
	"unmapped non-secret region fails hasRegion"
)
