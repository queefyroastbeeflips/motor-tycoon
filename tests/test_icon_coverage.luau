-- Offline icon key coverage checks across Badges, Pass, Shops, and Regions (G37).
local load = newServer({}, nil)
local IconSheet = load("IconSheet")
local Badges = load("Badges")
local BadgeHelper = load("BadgeHelper")
local Pass = load("Pass")
local SeasonPass = load("SeasonPass")
local PassHelper = load("PassHelper")
local CosmeticTrack = load("CosmeticTrack")
local Shops = load("Shops")
local Regions = load("Regions")
local Parts = load("Parts")
local Tools = load("Tools")
local Machines = load("Machines")
local Vehicles = load("Vehicles")

local SHEET_W = IconSheet.COLS * IconSheet.TILE_SIZE
local SHEET_H = 5 * IconSheet.TILE_SIZE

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
		context .. " rect fits 7x5 atlas: " .. tostring(tile)
	)
end

-- 1. Every atlas tile in IconSheet.TILES must have a documented fallback glyph.
local tileCount = 0
for tileKey in IconSheet.TILES do
	tileCount += 1
	checkTileValid(tileKey, "IconSheet.TILES." .. tileKey)
end
check(tileCount == 33, "expected 33 atlas tiles in IconSheet.TILES")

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

if typeof(Badges.FEATURE_IDS) == "table" then
	local featureCount = 0
	for featureKey in Badges.FEATURE_IDS do
		featureCount += 1
		check(
			IconSheet.hasBadge(featureKey),
			"Badges.FEATURE_IDS." .. featureKey .. " has IconSheet mapping"
		)
		local tile = IconSheet.keyForBadge(featureKey)
		checkTileValid(tile, "FeatureBadge:" .. featureKey)
		local badgeTag = IconSheet.tagForBadge(featureKey)
		check(
			typeof(badgeTag) == "string" and #badgeTag > 0,
			"FeatureBadge:" .. featureKey .. " has non-empty fallback code"
		)
	end
	check(featureCount == 5, "covered all 5 Season 1 Badges.FEATURE_IDS entries")
end

-- 2b. BadgeHelper metadata & assetFile parity across all Badges.IDS + Badges.FEATURE_IDS (G92).
local fullBadgeOk, badgeMissing = BadgeHelper.hasFullCoverage()
check(
	fullBadgeOk and badgeMissing == nil,
	"BadgeHelper covers all Badges.IDS + FEATURE_IDS: " .. tostring(badgeMissing)
)
for _, meta in BadgeHelper.list() do
	check(IconSheet.hasBadge(meta.key), "BadgeHelper key mapped in IconSheet: " .. meta.key)
	check(
		IconSheet.tagForBadge(meta.key) == meta.tag,
		"BadgeHelper tag matches IconSheet.tagForBadge for " .. meta.key
	)
	check(
		meta.assetFile == ("assets/ui/badges/badge_" .. meta.key .. ".png"),
		"BadgeHelper assetFile matches convention for " .. meta.key
	)
end
for _, s1Spec in
	{
		{ key = "rescuer", tile = "Winch", tag = "RES" },
		{ key = "good_neighbour", tile = "Door", tag = "NBR" },
		{ key = "story_start", tile = "MixedScrap", tag = "QST" },
		{ key = "skilled", tile = "Gear", tag = "SKL" },
		{ key = "crew_boss", tile = "Frame", tag = "CRW" },
	}
do
	check(
		IconSheet.keyForBadge(s1Spec.key) == s1Spec.tile
			and IconSheet.tagForBadge(s1Spec.key) == s1Spec.tag
			and BadgeHelper.get(s1Spec.key) ~= nil,
		"Season 1 badge " .. s1Spec.key .. " matches expected tile, tag, and BadgeHelper entry"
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
check(not IconSheet.hasPart("__missing_part"), "unmapped part fails hasPart")
check(not IconSheet.hasTool("__missing_tool"), "unmapped tool fails hasTool")
check(not IconSheet.hasMachine("__missing_machine"), "unmapped machine fails hasMachine")
check(not IconSheet.hasVehicle("__missing_vehicle"), "unmapped vehicle fails hasVehicle")
check(
	not IconSheet.hasInventoryKind("__missing_kind"),
	"unmapped inventory kind fails hasInventoryKind"
)

-- 7. Parts: every slot and part ID in Config/Parts must resolve cleanly (G47).
local partSlotCount = 0
for _, slot in Parts.SLOTS do
	partSlotCount += 1
	local ctx = "PartSlot:" .. slot
	check(IconSheet.hasPart(slot), ctx .. " has IconSheet part mapping")
	local tile = IconSheet.keyForPart(slot)
	checkTileValid(tile, ctx)
	local glyph = IconSheet.fallbackGlyph(slot)
	check(typeof(glyph) == "string" and #glyph > 0, ctx .. " has non-empty fallbackGlyph")
end
check(partSlotCount == 5, "covered all 5 Config/Parts.SLOTS")

local partCount = 0
for _, part in Parts.LIST do
	partCount += 1
	local ctx = "Part:" .. part.id
	check(IconSheet.hasPart(part.id), ctx .. " has IconSheet part mapping")
	local tile = IconSheet.keyForPart(part.id)
	checkTileValid(tile, ctx)
	check(
		IconSheet.keyForInventory("part", part.id) == tile,
		ctx .. " keyForInventory('part', id) matches keyForPart"
	)
	local glyph = IconSheet.fallbackGlyph(part.id)
	check(typeof(glyph) == "string" and #glyph > 0, ctx .. " has non-empty fallbackGlyph")
end
check(partCount >= 18, "covered all Config/Parts.LIST entries")

-- 8. Tools, Machines, and Vehicles: every entry in Config/{Tools,Machines,Vehicles} must be mapped.
local toolCount = 0
for toolId in Tools do
	toolCount += 1
	local ctx = "Tool:" .. toolId
	check(IconSheet.hasTool(toolId), ctx .. " has IconSheet tool mapping")
	local tile = IconSheet.keyForTool(toolId)
	checkTileValid(tile, ctx)
	check(
		IconSheet.keyForInventory("tool", toolId) == tile,
		ctx .. " keyForInventory('tool', id) matches keyForTool"
	)
	local glyph = IconSheet.fallbackGlyph(toolId)
	check(typeof(glyph) == "string" and #glyph > 0, ctx .. " has non-empty fallbackGlyph")
end
check(toolCount >= 11, "covered all Config/Tools entries")

local machineCount = 0
for machineId in Machines do
	machineCount += 1
	local ctx = "Machine:" .. machineId
	check(IconSheet.hasMachine(machineId), ctx .. " has IconSheet machine mapping")
	local tile = IconSheet.keyForMachine(machineId)
	checkTileValid(tile, ctx)
	check(
		IconSheet.keyForInventory("machine", machineId) == tile,
		ctx .. " keyForInventory('machine', id) matches keyForMachine"
	)
	local glyph = IconSheet.fallbackGlyph(machineId)
	check(typeof(glyph) == "string" and #glyph > 0, ctx .. " has non-empty fallbackGlyph")
end
check(machineCount >= 6, "covered all Config/Machines entries")

local vehicleCount = 0
for vehicleId in Vehicles do
	vehicleCount += 1
	local ctx = "Vehicle:" .. vehicleId
	check(IconSheet.hasVehicle(vehicleId), ctx .. " has IconSheet vehicle mapping")
	local tile = IconSheet.keyForVehicle(vehicleId)
	checkTileValid(tile, ctx)
	check(
		IconSheet.keyForInventory("vehicle", vehicleId) == tile,
		ctx .. " keyForInventory('vehicle', id) matches keyForVehicle"
	)
	local glyph = IconSheet.fallbackGlyph(vehicleId)
	check(typeof(glyph) == "string" and #glyph > 0, ctx .. " has non-empty fallbackGlyph")
end
check(vehicleCount >= 8, "covered all Config/Vehicles entries (incl. StarterPickup)")

for _, bespokeVehicleId in
	{ "RecoveryBuggy", "HeavyWrecker", "RollbackWrecker", "DumpTruck", "DuneBuggy" }
do
	check(
		IconSheet.keyForVehicle(bespokeVehicleId) == bespokeVehicleId,
		bespokeVehicleId .. " maps to its distinct bespoke tile"
	)
	check(
		IconSheet.keyForShopItem(bespokeVehicleId, "Vehicle") == bespokeVehicleId,
		bespokeVehicleId .. " shop item maps to its distinct bespoke tile"
	)
end

-- 9. Generic inventory item kinds & fallbackGlyph safety tests.
local INVENTORY_KINDS = {
	"vehicle",
	"part",
	"tool",
	"machine",
	"crate",
	"bolt",
	"cash",
	"plate",
	"skin",
	"decal",
	"bundle",
	"wreck",
}
for _, kind in INVENTORY_KINDS do
	local ctx = "InventoryKind:" .. kind
	check(IconSheet.hasInventoryKind(kind), ctx .. " mapped in IconSheet")
	local tile = IconSheet.keyForInventory(kind)
	checkTileValid(tile, ctx)
	local glyph = IconSheet.fallbackGlyph(kind)
	check(typeof(glyph) == "string" and #glyph > 0, ctx .. " has non-empty fallbackGlyph")
end

check(
	IconSheet.keyForInventory("Vehicle", "TowTruck") == "Winch",
	"keyForInventory normalizes kind case and resolves vehicle id"
)
check(
	IconSheet.keyForInventory("part", "WinchBumper") == "Winch",
	"keyForInventory resolves specific part id"
)
check(
	IconSheet.keyForInventory("bundle", "CopperBundle") == "CopperBundle",
	"keyForInventory resolves exact tile id for bundle"
)
check(
	IconSheet.keyForInventory("__unknown_kind") == "Bolts",
	"unknown inventory kind falls back to Bolts"
)

-- Explicit fallbackGlyph checks for mapped and unknown/missing keys.
for tileKey in IconSheet.TILES do
	check(
		IconSheet.fallbackGlyph(tileKey) == IconSheet.tagFor(tileKey),
		"fallbackGlyph matches tagFor for tile " .. tileKey
	)
end
check(IconSheet.fallbackGlyph("WinchBumper") == "WIN", "fallbackGlyph(WinchBumper) -> WIN")
check(IconSheet.fallbackGlyph("LightBar") == "DET", "fallbackGlyph(LightBar) -> DET")
check(IconSheet.fallbackGlyph("CuttingTorch") == "CUT", "fallbackGlyph(CuttingTorch) -> CUT")
check(IconSheet.fallbackGlyph("MetalPress") == "PRS", "fallbackGlyph(MetalPress) -> PRS")
check(IconSheet.fallbackGlyph("StarterPickup") == "TIR", "fallbackGlyph(StarterPickup) -> TIR")
check(IconSheet.fallbackGlyph("cash") == "CSH", "fallbackGlyph(cash) -> CSH")
check(IconSheet.fallbackGlyph("wreck") == "SCR", "fallbackGlyph(wreck) -> SCR")

for _, badKey in { "__unknown_key", "NotARealTile", "", nil :: any } do
	local g = IconSheet.fallbackGlyph(badKey)
	check(
		typeof(g) == "string" and #g >= 2 and #g <= 6,
		"fallbackGlyph returns safe non-empty short glyph for unknown/missing key: "
			.. tostring(badKey)
	)
end

-- 10. Season 1 SeasonPass rewards & CosmeticTrack rungs resolve via IconSheet helpers (G92).
local seasonRows =
	PassHelper.rows(SeasonPass, SeasonPass.xpToReach(SeasonPass.MAX_LEVEL), 2, true, "")
check(#seasonRows == SeasonPass.MAX_LEVEL, "PassHelper produces 40 Season 1 rows")
local freeSeasonRewards = 0
local premiumSeasonRewards = 0
for _, row in seasonRows do
	check(
		IconSheet.hasSeasonReward(row.level, false, row.free.bolts, row.free.coins),
		"SeasonPass free L" .. tostring(row.level) .. " has SeasonReward icon"
	)
	local freeTile = IconSheet.keyForSeasonReward(row.level, false, row.free.bolts, row.free.coins)
	checkTileValid(freeTile, "SeasonPass.L" .. tostring(row.level) .. ".free")
	freeSeasonRewards += 1

	local hasPrem = IconSheet.hasSeasonReward(row.level, true, row.premium.bolts, row.premium.coins)
	if row.premium.text ~= "-" then
		check(hasPrem, "SeasonPass premium L" .. tostring(row.level) .. " has SeasonReward icon")
		local premTile =
			IconSheet.keyForSeasonReward(row.level, true, row.premium.bolts, row.premium.coins)
		checkTileValid(premTile, "SeasonPass.L" .. tostring(row.level) .. ".premium")
		premiumSeasonRewards += 1
	else
		check(not hasPrem, "Empty SeasonPass premium cell reports hasSeasonReward == false")
	end
end
check(freeSeasonRewards == 40, "covered all 40 Season 1 free pass rewards")
check(premiumSeasonRewards >= 12, "covered all non-empty Season 1 premium pass rewards")
check(
	IconSheet.keyForSeasonReward(1, false, 0, SeasonPass.coinReward(1, 1)) == "Coins",
	"Season 1 coin level resolves to Coins"
)
check(
	IconSheet.keyForSeasonReward(
		4,
		false,
		SeasonPass.boltReward(4, false),
		SeasonPass.coinReward(4, 1)
	) == "Bolts",
	"Season 1 free bolt level resolves to Bolts"
)
check(
	IconSheet.keyForSeasonReward(4, true, SeasonPass.boltReward(4, true), 0) == "Bolts",
	"Season 1 premium bolt level resolves to Bolts"
)
check(
	IconSheet.keyForSeasonReward(5, false, 0, 0) == "VintageBadge",
	"Season 1 free milestone keepsake resolves to VintageBadge"
)
check(
	IconSheet.keyForSeasonReward(5, true, 0, 0) == "SpectralChrome",
	"Season 1 premium milestone keepsake resolves to SpectralChrome"
)
check(
	IconSheet.keyForSeasonReward(40, false, 0, 0) == "Winch"
		and IconSheet.keyForSeasonReward(40, true, 0, 0) == "Winch",
	"Season 1 level 40 capstone keepsake resolves to Winch"
)

local rungCount = 0
for _, rung in CosmeticTrack.RUNGS do
	rungCount += 1
	local ctx = "CosmeticTrack:" .. rung.id .. "/" .. rung.discovery
	check(IconSheet.hasCosmeticRung(rung.id), ctx .. " id mapped in IconSheet")
	check(IconSheet.hasCosmeticRung(rung.discovery), ctx .. " discovery mapped in IconSheet")
	local idTile = IconSheet.keyForCosmeticRung(rung.id)
	local discTile = IconSheet.keyForCosmeticRung(rung.discovery)
	check(idTile == discTile, ctx .. " id and discovery map to matching tile")
	checkTileValid(discTile, ctx)
	local glyph = IconSheet.fallbackGlyph(rung.discovery)
	check(glyph == IconSheet.tagFor(discTile), ctx .. " fallbackGlyph matches tile tag")
end
check(rungCount == 3, "covered all 3 CosmeticTrack.RUNGS")
check(
	not IconSheet.hasCosmeticRung("__missing_rung"),
	"unknown CosmeticTrack rung fails hasCosmeticRung"
)
