-- Offline icon key coverage checks across Badges, Pass, Shops, and Regions (G37).
local load = newServer({}, nil)
local IconSheet = load("IconSheet")
local Badges = load("Badges")
local Pass = load("Pass")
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
	for featureKey in Badges.FEATURE_IDS do
		check(
			IconSheet.hasBadge(featureKey),
			"Badges.FEATURE_IDS." .. featureKey .. " has IconSheet mapping"
		)
		local tile = IconSheet.keyForBadge(featureKey)
		checkTileValid(tile, "FeatureBadge:" .. featureKey)
	end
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
