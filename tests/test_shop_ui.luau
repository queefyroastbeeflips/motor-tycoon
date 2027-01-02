-- Offline contract tests for ShopCardHelper, Shop card states, 2-step confirm, and zero new remotes (G28).
local load = newServer({}, nil)
local ShopCardHelper = load("ShopCardHelper")
local Shops = load("Shops")
local SkinSwatches = load("SkinSwatches")
local Strings = load("Strings")
local UiKit = load("UiKit")
local Pricing = load("Pricing")
local Progression = load("Progression")
local Remotes = load("Remotes")

local P = UiKit.PALETTE

-- 1. Rarity classification across the full shop catalog and representative tiers.
for shopId, shop in Shops do
	for _, item in shop.items do
		local rarity = ShopCardHelper.rarityFor(item)
		check(
			rarity.tier >= 1 and rarity.tier <= 6,
			shopId .. "/" .. item.itemId .. " rarity tier in 1..6"
		)
		check(
			rarity.label == SkinSwatches.rarityLabel(rarity.tier),
			item.itemId .. " rarity label matches SkinSwatches"
		)
		check(
			rarity.color == SkinSwatches.rarityColor(rarity.tier),
			item.itemId .. " rarity color matches SkinSwatches"
		)
	end
end

local rCommon = ShopCardHelper.rarityFor({
	itemId = "CuttingTorch",
	kind = "Tool",
	price = 150,
	stock = "Standard",
})
check(rCommon.tier == 1 and rCommon.label == "Common", "CuttingTorch is Common (tier 1)")

local rUncommon = ShopCardHelper.rarityFor({
	itemId = "PlasmaCutter",
	kind = "Tool",
	price = 2500,
	stock = "Restricted",
	unlockTier = 1,
})
check(rUncommon.tier == 2 and rUncommon.label == "Uncommon", "PlasmaCutter is Uncommon (tier 2)")

local rRare = ShopCardHelper.rarityFor({
	itemId = "MudCrawler",
	kind = "Vehicle",
	price = 9500,
	stock = "Restricted",
	unlockTier = 2,
})
check(rRare.tier == 3 and rRare.label == "Rare", "MudCrawler is Rare (tier 3)")

local rRareStock =
	ShopCardHelper.rarityFor({ itemId = "PromoItem", kind = "Tool", price = 100, stock = "Rare" })
check(rRareStock.tier >= 3 and rRareStock.label == "Rare", "stock='Rare' is at least Rare (tier 3)")

local rEpic = ShopCardHelper.rarityFor({
	itemId = "DemolitionRig",
	kind = "Tool",
	price = 300000,
	stock = "Restricted",
	unlockTier = 3,
})
check(rEpic.tier == 4 and rEpic.label == "Epic", "DemolitionRig is Epic (tier 4)")

local rLegendary = ShopCardHelper.rarityFor({
	itemId = "IndustrialShredder",
	kind = "Tool",
	price = 600000,
	stock = "Restricted",
	unlockTier = 4,
})
check(
	rLegendary.tier == 5 and rLegendary.label == "Legendary",
	"IndustrialShredder is Legendary (tier 5)"
)

local rMythic = ShopCardHelper.rarityFor({
	itemId = "WreckingCrane",
	kind = "Tool",
	price = 2000000,
	stock = "Restricted",
	unlockTier = 5,
})
check(rMythic.tier == 6 and rMythic.label == "Mythic", "WreckingCrane is Mythic (tier 6)")

-- 2. Consistent price formatting.
check(ShopCardHelper.formatPrice(0) == "$0", "formatPrice(0) -> $0")
check(ShopCardHelper.formatPrice(350) == "$350", "formatPrice(350) -> $350")
check(ShopCardHelper.formatPrice(1500) == "$1,500", "formatPrice(1500) -> $1,500")
check(ShopCardHelper.formatPrice(40000) == "$40,000", "formatPrice(40000) -> $40,000")
check(ShopCardHelper.formatPrice(2000000) == "$2,000,000", "formatPrice(2000000) -> $2,000,000")
check(ShopCardHelper.formatPrice(0 / 0) == "$0", "formatPrice(NaN) safely falls back to $0")

-- 3. Card states: buyable, short funds, locked, owned once, repeatable machine.
local torchItem = { itemId = "CuttingTorch", kind = "Tool", price = 150, stock = "Standard" }
local availableState = ShopCardHelper.computeCardState(torchItem, {
	tier = 0,
	money = 500,
	ownedOnce = false,
	ownedCount = 0,
	pricing = Pricing,
	progression = Progression,
})
check(availableState.status == "available", "affordable unlocked tool is available")
check(
	not availableState.owned and not availableState.locked,
	"available card neither owned nor locked"
)
check(availableState.short == 0 and availableState.shortText == nil, "available card has 0 short")
check(
	availableState.price == 150 and availableState.priceText == "$150",
	"available price formatted"
)
check(availableState.ownedText == Strings.t("SHOP_OWNED_ZERO"), "unowned tool shows Owned: 0")
check(
	availableState.canPurchase and availableState.canPin,
	"available item can be bought and pinned"
)
local availBtn = ShopCardHelper.buttonState(availableState, false)
check(
	availBtn.mode == "buy"
		and availBtn.text == Strings.t("BUY")
		and availBtn.backgroundColor == P.GREEN
		and availBtn.interactive
		and not availBtn.armed,
	"available unarmed button shows green Buy"
)

local pickupItem = {
	itemId = "HeavyPickup",
	kind = "Vehicle",
	price = 4000,
	stock = "Restricted",
	unlockTier = 1,
}
local shortState = ShopCardHelper.computeCardState(pickupItem, {
	tier = 1,
	money = 2500,
	ownedOnce = false,
	ownedCount = 0,
})
check(shortState.status == "short", "underfunded unlocked vehicle is short")
check(shortState.short == 1500 and shortState.shortText == "$1,500 short", "short amount formatted")
check(shortState.canPurchase and shortState.canPin, "short item stays pressable and pinnable")
local shortBtn = ShopCardHelper.buttonState(shortState, false)
check(
	shortBtn.mode == "short"
		and shortBtn.text == "$1,500 short"
		and shortBtn.backgroundColor == ShopCardHelper.SHORT_BTN_BG
		and shortBtn.borderColor == P.AMBER
		and shortBtn.interactive
		and not shortBtn.armed,
	"short button displays shortfall and amber hint"
)

local crawlerItem = {
	itemId = "MudCrawler",
	kind = "Vehicle",
	price = 9500,
	stock = "Restricted",
	unlockTier = 2,
}
local lockedState = ShopCardHelper.computeCardState(crawlerItem, {
	tier = 1,
	money = 50000,
	ownedOnce = false,
	ownedCount = 0,
})
check(
	lockedState.status == "locked" and lockedState.locked,
	"tier 1 player sees tier 2 item locked"
)
check(lockedState.needTier == 2, "needTier preserved")
check(
	lockedState.unlockRequirement ~= nil
		and string.find(lockedState.unlockRequirement :: string, "Tier 2", 1, true) ~= nil
		and string.find(lockedState.unlockRequirement :: string, "$60,000", 1, true) ~= nil,
	"locked card includes tier & earnings requirement"
)
check(not lockedState.canPurchase and lockedState.canPin, "locked item cannot purchase but can pin")
local lockedBtn = ShopCardHelper.buttonState(lockedState, false)
check(
	lockedBtn.mode == "locked"
		and lockedBtn.text == Strings.t("LOCKED")
		and lockedBtn.backgroundColor == P.DISABLED
		and not lockedBtn.interactive
		and not lockedBtn.autoButtonColor,
	"locked button disabled with Locked label"
)

local plasmaItem = {
	itemId = "PlasmaCutter",
	kind = "Tool",
	price = 2500,
	stock = "Restricted",
	unlockTier = 1,
}
local ownedState = ShopCardHelper.computeCardState(plasmaItem, {
	tier = 1,
	money = 10000,
	ownedOnce = true,
	ownedCount = 1,
})
check(ownedState.status == "owned" and ownedState.owned, "owned tool enters owned state")
check(ownedState.ownedText == Strings.t("SHOP_OWNED_ONCE"), "owned once shows Owned: 1/1")
check(not ownedState.canPurchase and not ownedState.canPin, "owned once cannot purchase or pin")
local ownedBtn = ShopCardHelper.buttonState(ownedState, false)
check(
	ownedBtn.mode == "owned"
		and ownedBtn.text == Strings.t("OWNED")
		and ownedBtn.backgroundColor == P.DISABLED
		and not ownedBtn.interactive
		and not ownedBtn.autoButtonColor,
	"owned once button disabled with Owned label"
)

local conveyorItem =
	{ itemId = "SortingConveyor", kind = "Machine", price = 400, stock = "Standard" }
local machineState = ShopCardHelper.computeCardState(conveyorItem, {
	tier = 0,
	money = 1000,
	ownedOnce = true, -- ignored for repeatable machines
	ownedCount = 2,
})
check(not machineState.owned and machineState.status == "available", "machine stays repeatable")
check(
	machineState.ownedCount == 2 and machineState.ownedText == "Owned: 2",
	"machine shows owned count"
)
check(
	machineState.price == Pricing.price("Machine", 400, 2)
		and machineState.price == 600
		and machineState.priceText == "$600",
	"machine scales price by ownedCount"
)
local machineShort = ShopCardHelper.computeCardState(conveyorItem, {
	tier = 0,
	money = 500,
	ownedCount = 2,
})
check(
	machineShort.status == "short"
		and machineShort.short == 100
		and machineShort.shortText == "$100 short",
	"machine short calculation uses scaled price"
)

-- 4. 2-step confirm state machine: arm, isArmed, disarm, buttonState, tapBuy.
local confirm = ShopCardHelper.newConfirmState()
check(
	not ShopCardHelper.isArmed(confirm, "MillersHardware", "CuttingTorch"),
	"fresh confirm state is disarmed"
)
check(
	not ShopCardHelper.arm(confirm, "WestfieldMotors", "MudCrawler", lockedState),
	"locked card refuses to arm"
)
check(
	not ShopCardHelper.arm(confirm, "MillersHardware", "PlasmaCutter", ownedState),
	"owned card refuses to arm"
)
check(
	not ShopCardHelper.arm(confirm, "WestfieldMotors", "HeavyPickup", shortState),
	"short-funds card refuses to arm"
)
check(
	not ShopCardHelper.isArmed(confirm, "WestfieldMotors", "HeavyPickup"),
	"failed arm leaves confirm disarmed"
)

-- First tap on affordable unlocked item -> arms Confirm? with P.AMBER border/highlight, NO purchase yet.
local tap1 = ShopCardHelper.tapBuy(confirm, "MillersHardware", "CuttingTorch", availableState)
check(tap1.action == "armed", "first tap arms instead of purchasing")
check(
	ShopCardHelper.isArmed(confirm, "MillersHardware", "CuttingTorch"),
	"isArmed true for armed item"
)
check(
	tap1.buttonState.mode == "confirm"
		and tap1.buttonState.text == "Confirm?"
		and tap1.buttonState.borderColor == P.GOLD
		and tap1.buttonState.backgroundColor == P.AMBER
		and tap1.buttonState.armed,
	"armed buttonState uses Confirm?, P.AMBER fill, and P.GOLD border"
)

-- Tapping a different affordable item switches arm to the second item without purchasing either.
local handCartItem = { itemId = "HandCart", kind = "Tool", price = 120, stock = "Standard" }
local handCartState = ShopCardHelper.computeCardState(handCartItem, { tier = 0, money = 500 })
local tapSwitch = ShopCardHelper.tapBuy(confirm, "MillersHardware", "HandCart", handCartState)
check(tapSwitch.action == "armed", "tapping another item arms the new item")
check(
	not ShopCardHelper.isArmed(confirm, "MillersHardware", "CuttingTorch")
		and ShopCardHelper.isArmed(confirm, "MillersHardware", "HandCart"),
	"previous item disarms when switching target"
)

-- Second tap on armed item -> fires purchase and resets confirm state.
local tap2 = ShopCardHelper.tapBuy(confirm, "MillersHardware", "HandCart", handCartState)
check(tap2.action == "purchase", "second tap triggers purchase")
check(
	not ShopCardHelper.isArmed(confirm, "MillersHardware", "HandCart"),
	"confirm state resets after purchase"
)
check(
	tap2.buttonState.mode == "buy" and tap2.buttonState.text == Strings.t("BUY"),
	"buttonState reverts to Buy after confirm"
)

-- Disarm cleanly resets on shop switch / re-render / close.
ShopCardHelper.arm(confirm, "MillersHardware", "CuttingTorch", availableState)
check(ShopCardHelper.isArmed(confirm, "MillersHardware", "CuttingTorch"), "armed before reset")
ShopCardHelper.disarm(confirm)
check(
	not ShopCardHelper.isArmed(confirm, "MillersHardware", "CuttingTorch"),
	"disarm clears pending confirmation"
)

-- Tapping locked/owned yields action = "none"; tapping short disarms and yields "purchase" for server validation.
ShopCardHelper.arm(confirm, "MillersHardware", "CuttingTorch", availableState)
local tapLocked = ShopCardHelper.tapBuy(confirm, "WestfieldMotors", "MudCrawler", lockedState)
check(tapLocked.action == "none", "locked tap does not trigger purchase")
local tapOwned = ShopCardHelper.tapBuy(confirm, "MillersHardware", "PlasmaCutter", ownedState)
check(tapOwned.action == "none", "owned tap does not trigger purchase")
local tapShort = ShopCardHelper.tapBuy(confirm, "WestfieldMotors", "HeavyPickup", shortState)
check(
	tapShort.action == "purchase"
		and not ShopCardHelper.isArmed(confirm, "MillersHardware", "CuttingTorch"),
	"short tap disarms and delegates authoritative check to server"
)

-- G55: RecoveryBuggy and HeavyWrecker shop entries compute clean rarity, price, and tier-locked states.
local shopsCfg = load("Shops")
local westfieldItems: { [string]: any } = {}
for _, entry in shopsCfg.WestfieldMotors.items do
	westfieldItems[entry.itemId] = entry
end
check(westfieldItems.RecoveryBuggy ~= nil, "WestfieldMotors lists RecoveryBuggy")
check(westfieldItems.HeavyWrecker ~= nil, "WestfieldMotors lists HeavyWrecker")
local buggyAvail = ShopCardHelper.computeCardState(westfieldItems.RecoveryBuggy, {
	tier = 2,
	money = 10000,
	ownedOnce = false,
})
check(
	buggyAvail.status == "available" and buggyAvail.priceText == "$7,500",
	"RecoveryBuggy card formats $7,500 at tier 2"
)
local wreckerLocked = ShopCardHelper.computeCardState(westfieldItems.HeavyWrecker, {
	tier = 2,
	money = 50000,
	ownedOnce = false,
})
check(
	wreckerLocked.locked and wreckerLocked.needTier == 3 and wreckerLocked.priceText == "$22,000",
	"HeavyWrecker card locks below tier 3 with $22,000 price"
)

-- 5. Zero new remotes & init.client.luau wiring checks.
local knownRemotes: { [string]: boolean } = {}
for _, name in Remotes.NAMES do
	knownRemotes[name] = true
end
check(#Remotes.NAMES == 52, "Remotes.NAMES count (52, TrialAction added in C156)")
check(
	knownRemotes.Purchase == true and knownRemotes.PinGoal == true and knownRemotes.OpenShop == true,
	"shop remotes intact"
)

local CLIENT_SOURCES = (getfenv and getfenv(1).CLIENT_UI_SOURCES)
	or _G.CLIENT_UI_SOURCES
	or CLIENT_UI_SOURCES
if type(CLIENT_SOURCES) == "table" and type(CLIENT_SOURCES["init.client.luau"]) == "string" then
	local initSrc = CLIENT_SOURCES["init.client.luau"]
	check(
		string.find(initSrc, "ShopCardHelper", 1, true) ~= nil,
		"init.client.luau wires ShopCardHelper"
	)
	check(
		string.find(initSrc, "ShopCardHelper.tapBuy", 1, true) ~= nil,
		"init.client.luau uses 2-step ShopCardHelper.tapBuy"
	)
	check(
		string.find(initSrc, "ShopCardHelper.disarm", 1, true) ~= nil,
		"init.client.luau disarms confirm on close/switch/render"
	)
	check(
		string.find(initSrc, "RarityBadge", 1, true) ~= nil,
		"init.client.luau renders RarityBadge on shop cards"
	)
	for remoteName in string.gmatch(initSrc, 'Remotes%.get%(%s*"([^"]+)"%s*%)') do
		check(
			knownRemotes[remoteName] == true,
			"init.client.luau only uses existing remote: " .. remoteName
		)
	end
	check(
		string.find(initSrc, "ShopFilterBar", 1, true) ~= nil,
		"init.client.luau mounts ShopFilterBar"
	)
	check(
		string.find(initSrc, "EmptyShopCard", 1, true) ~= nil,
		"init.client.luau renders EmptyShopCard on empty filtered views"
	)
end

-- 6. Shop filter tabs, matching rules, and empty-state summaries (G62).
local wmFilters = ShopCardHelper.availableFilters(shopsCfg.WestfieldMotors.items)
check(#wmFilters == 3, "WestfieldMotors filter bar has All, Vehicles, Affordable")
check(
	wmFilters[1].key == "all" and wmFilters[2].key == "Vehicle" and wmFilters[3].key == "affordable",
	"WestfieldMotors available filter order"
)
local mhFilters = ShopCardHelper.availableFilters(shopsCfg.MillersHardware.items)
check(
	#mhFilters >= 3 and mhFilters[1].key == "all" and mhFilters[#mhFilters].key == "affordable",
	"MillersHardware includes present category tabs plus All and Affordable"
)

check(
	ShopCardHelper.matchesFilter(westfieldItems.RecoveryBuggy, buggyAvail, "all") == true
		and ShopCardHelper.matchesFilter(westfieldItems.RecoveryBuggy, buggyAvail, "Vehicle") == true
		and ShopCardHelper.matchesFilter(westfieldItems.RecoveryBuggy, buggyAvail, "Tool") == false
		and ShopCardHelper.matchesFilter(westfieldItems.RecoveryBuggy, buggyAvail, "affordable")
			== true,
	"available vehicle matches all, Vehicle, and affordable"
)
check(
	ShopCardHelper.matchesFilter(westfieldItems.HeavyWrecker, wreckerLocked, "affordable") == false
		and ShopCardHelper.matchesFilter(westfieldItems.HeavyWrecker, wreckerLocked, "Vehicle")
			== true,
	"locked vehicle matches Vehicle category but not affordable filter"
)

local sumFilteredEmpty = ShopCardHelper.summarizeVisible(10, 0, "affordable")
check(
	sumFilteredEmpty.countText == "0/10 shown"
		and sumFilteredEmpty.emptyText == Strings.t("SHOP_FILTER_EMPTY"),
	"filtered zero result shows SHOP_FILTER_EMPTY"
)
local sumShopEmpty = ShopCardHelper.summarizeVisible(0, 0, "all")
check(sumShopEmpty.emptyText == Strings.t("SHOP_EMPTY"), "empty shop shows SHOP_EMPTY")
local sumNonEmpty = ShopCardHelper.summarizeVisible(10, 4, "Vehicle")
check(
	sumNonEmpty.countText == "4/10 shown" and sumNonEmpty.emptyText == nil,
	"non-empty summary clears emptyText"
)

-- 7. Mobile 360x640 metrics, >= 44 px filter/reset targets, >= 14 px text, card descriptions, and live palette (G96).
check(ShopCardHelper.MIN_TOUCH_TARGET >= 44, "ShopCardHelper.MIN_TOUCH_TARGET >= 44 px")
check(ShopCardHelper.MIN_TEXT_SIZE >= 14, "ShopCardHelper.MIN_TEXT_SIZE >= 14 px")

for _, vp in { { 360, 640, true }, { 640, 360, false }, { 1920, 1080, false } } do
	local m = ShopCardHelper.mobileMetrics(vp[1], vp[2])
	check(
		m.compact == vp[3],
		string.format("mobileMetrics(%dx%d).compact == %s", vp[1], vp[2], tostring(vp[3]))
	)
	check(
		m.touchTarget >= 44
			and m.filterBarHeight >= 44
			and m.filterChipHeight >= 44
			and m.resetButtonWidth >= 44
			and m.resetButtonHeight >= 44
			and m.pinButtonSize >= 44
			and m.buyButtonWidth >= 44
			and m.buyButtonHeight >= 44,
		string.format("mobileMetrics(%dx%d) keeps all touch targets >= 44 px", vp[1], vp[2])
	)
	check(
		m.minTextSize >= 14,
		string.format("mobileMetrics(%dx%d) minTextSize >= 14 px", vp[1], vp[2])
	)
	local fit = UiKit.fitRect(vp[1], vp[2], m.panelMaxW, m.panelMaxH)
	check(
		fit.fitsSafeArea == true,
		string.format("mobileMetrics(%dx%d) panel fits safe area", vp[1], vp[2])
	)
end

for _, def in ShopCardHelper.FILTERS do
	check(
		ShopCardHelper.filterChipWidth(def.key, true) >= 44
			and ShopCardHelper.filterChipWidth(def.key, false) >= 44,
		"filterChipWidth >= 44 px for " .. def.key
	)
end

check(
	sumFilteredEmpty.canReset == true
		and sumFilteredEmpty.resetText == Strings.t("SHOP_FILTER_RESET"),
	"filtered empty summary exposes Show All reset action"
)
check(
	sumShopEmpty.canReset == false and sumShopEmpty.resetText == nil,
	"unfiltered empty shop omits redundant reset action"
)
check(
	sumNonEmpty.canReset == false and sumNonEmpty.resetText == nil,
	"non-empty summary omits reset action"
)
local sumNan = ShopCardHelper.summarizeVisible(0 / 0, 0 / 0, "all")
check(
	sumNan.total == 0 and sumNan.shown == 0 and sumNan.emptyText == Strings.t("SHOP_EMPTY"),
	"summarizeVisible guards NaN counts safely"
)

check(
	availableState.detailText == "$150  \u{00B7}  Owned: 0"
		and availableState.statusNote == Strings.t("BUY"),
	"available card exposes consistent detailText and statusNote"
)
check(
	lockedState.statusNote == lockedState.unlockRequirement
		and shortState.statusNote == shortState.shortText
		and ownedState.statusNote == Strings.t("OWNED"),
	"locked/short/owned cards expose consistent statusNote"
)
local descWithBlurb = ShopCardHelper.describeCard(availableState, "  Cuts wrecks faster  ")
local descBlankBlurb = ShopCardHelper.describeCard(lockedState, "   ")
check(
	descWithBlurb.detailText == availableState.detailText
		and descWithBlurb.blurbText == "Cuts wrecks faster"
		and descBlankBlurb.requirementText == lockedState.unlockRequirement
		and descBlankBlurb.blurbText == nil,
	"describeCard normalizes detailText, requirementText, and trimmed blurbText"
)

UiKit.setColorblindSafe(true)
local cbOwned =
	ShopCardHelper.computeCardState(plasmaItem, { tier = 1, money = 10000, ownedOnce = true })
local cbShort =
	ShopCardHelper.computeCardState(pickupItem, { tier = 1, money = 2500, ownedOnce = false })
local cbAvailBtn = ShopCardHelper.buttonState(availableState, false)
check(
	cbOwned.detailColor == UiKit.COLORBLIND_PALETTE.SUCCESS_TEXT
		and cbShort.detailColor == UiKit.COLORBLIND_PALETTE.WARN_TEXT
		and cbAvailBtn.backgroundColor == UiKit.COLORBLIND_PALETTE.GREEN
		and ShopCardHelper.ROW_OWNED_BG == UiKit.COLORBLIND_PALETTE.ROW_ACTIVE
		and ShopCardHelper.ROW_LOCKED_BG == UiKit.COLORBLIND_PALETTE.CARD
		and ShopCardHelper.SHORT_BTN_BG == UiKit.COLORBLIND_PALETTE.TRACK
		and ShopCardHelper.BADGE_BG == UiKit.COLORBLIND_PALETTE.INK,
	"ShopCardHelper reflects live colorblind palette tokens"
)
local cbShortBtn = ShopCardHelper.buttonState(cbShort, false)
check(
	UiKit.meetsTextContrast(cbShortBtn.textColor, cbShortBtn.backgroundColor),
	"G209: ShopCardHelper short button meets >= 4.5:1 text contrast on colorblind palette"
)
UiKit.setColorblindSafe(false)

-- G209: Standard palette token alignment and button text contrast
check(
	ShopCardHelper.ROW_OWNED_BG == UiKit.STANDARD_PALETTE.ROW_ACTIVE
		and ShopCardHelper.ROW_LOCKED_BG == UiKit.STANDARD_PALETTE.CARD
		and ShopCardHelper.SHORT_BTN_BG == UiKit.STANDARD_PALETTE.TRACK
		and ShopCardHelper.BADGE_BG == UiKit.STANDARD_PALETTE.INK,
	"G209: ShopCardHelper card/badge surfaces track live UiKit palette tokens"
)
local stdShortBtn = ShopCardHelper.buttonState(shortState, false)
check(
	UiKit.meetsTextContrast(stdShortBtn.textColor, stdShortBtn.backgroundColor),
	"G209: ShopCardHelper short button meets >= 4.5:1 text contrast on standard palette"
)

if type(CLIENT_SOURCES) == "table" and type(CLIENT_SOURCES["ShopCardHelper.luau"]) == "string" then
	check(
		string.find(CLIENT_SOURCES["ShopCardHelper.luau"], "local P = UiKit.PALETTE", 1, true)
			== nil,
		"ShopCardHelper eliminates top-level local P = UiKit.PALETTE alias"
	)
end

if type(CLIENT_SOURCES) == "table" and type(CLIENT_SOURCES["init.client.luau"]) == "string" then
	local initSrc = CLIENT_SOURCES["init.client.luau"]
	check(
		string.find(initSrc, "filterBar.Size = UDim2.new(1, -16, 0, 44)", 1, true) ~= nil,
		"init.client.luau ShopFilterBar is >= 44 px tall"
	)
	check(
		string.find(initSrc, "resetBtn.Size = UDim2.fromOffset(120, 44)", 1, true) ~= nil
			and string.find(initSrc, "rLimit.MaxTextSize = 14", 1, true) ~= nil,
		"init.client.luau ResetFilter button is >= 44 px tall with >= 14 px text"
	)
	check(
		string.find(initSrc, "ecLimit.MaxTextSize = 15", 1, true) ~= nil,
		"init.client.luau EmptyShopCard message MaxTextSize >= 14 px"
	)
	check(
		string.find(initSrc, "pin.Size = UDim2.fromOffset(44, 44)", 1, true) ~= nil
			and string.find(initSrc, "closeButton.Size = UDim2.fromOffset(44, 44)", 1, true)
				~= nil,
		"init.client.luau Pin and Close buttons are >= 44x44 px"
	)
	check(
		string.find(initSrc, "UiKit.wireFeedback(closeButton", 1, true) ~= nil
			and string.find(initSrc, "closeButton.NextSelectionDown", 1, true) ~= nil
			and string.find(initSrc, "resetEmptyBtn.NextSelectionUp", 1, true) ~= nil,
		"init.client.luau Shop closeButton wires SFX and NextSelection* across filters and reset"
	)
	check(
		string.find(initSrc, "ShopCardHelper.connectScrollIntoView(filterBar, true", 1, true) ~= nil
			and string.find(initSrc, "ShopCardHelper.connectScrollIntoView(list, false", 1, true) ~= nil
			and string.find(
				initSrc,
				"ShopCardHelper.connectScrollIntoView(yardList, false",
				1,
				true
			) ~= nil
			and string.find(
				initSrc,
				"ShopCardHelper.connectScrollIntoView(codexTabRow, true",
				1,
				true
			) ~= nil
			and string.find(
					initSrc,
					"ShopCardHelper.connectScrollIntoView(codexScroll, false",
					1,
					true
				)
				~= nil,
		"G145: init.client.luau wires connectScrollIntoView on Shop, Yard, and Codex scrolling frames"
	)
	check(
		string.find(initSrc, 'GetPropertyChangedSignal("PreferredTextSize")', 1, true) ~= nil
			and string.find(initSrc, "applyPanelTextScale", 1, true) ~= nil,
		"G145: init.client.luau listens live to PreferredTextSize across Shop, Yard, Codex, and Paint panels"
	)

	-- G168: ShopUi & ContractsUi (EmptyContractsCard, RumorRow, MIN_BODY_TEXT, CurrentCamera rebind).
	local shopStart = string.find(initSrc, "local function renderShop(", 1, true)
	local shopEnd = string.find(initSrc, "local function openShop(", 1, true)
	local contractsStart = string.find(initSrc, "local function renderContracts(", 1, true)
	local contractsEnd = string.find(initSrc, 'Remotes.get("ContractState")', 1, true)
	check(
		shopStart ~= nil and shopEnd ~= nil and contractsStart ~= nil and contractsEnd ~= nil,
		"G168: renderShop and renderContracts blocks located in init.client.luau"
	)
	if shopStart and shopEnd and contractsStart and contractsEnd then
		local shopBody = string.sub(initSrc, shopStart, shopEnd)
		local contractsBody = string.sub(initSrc, contractsStart, contractsEnd)
		check(
			string.find(shopBody, "UiKit.MIN_BODY_TEXT", 1, true) ~= nil
				and string.find(shopBody, "MIN_READABLE_TEXT", 1, true) == nil,
			"G168: renderShop enforces UiKit.MIN_BODY_TEXT floor with zero 11 px MIN_READABLE_TEXT"
		)
		check(
			string.find(contractsBody, "UiKit.MIN_BODY_TEXT", 1, true) ~= nil
				and string.find(contractsBody, "MIN_READABLE_TEXT", 1, true) == nil,
			"G168: renderContracts enforces UiKit.MIN_BODY_TEXT floor with zero 11 px MIN_READABLE_TEXT"
		)
		check(
			string.find(contractsBody, "EmptyContractsLabel", 1, true) ~= nil
				and string.find(
					contractsBody,
					"emptyCard.AutomaticSize = Enum.AutomaticSize.Y",
					1,
					true
				) ~= nil
				and string.find(contractsBody, "ecLabel.TextWrapped = true", 1, true) ~= nil,
			"G168: EmptyContractsCard expands dynamically with AutomaticSize.Y and wraps text at 1.4x"
		)
		check(
			string.find(shopBody, "rumorRow.AutomaticSize = Enum.AutomaticSize.Y", 1, true) ~= nil
				and string.find(shopBody, "rumorText.TextColor3 = rumorPal.MUTED", 1, true) ~= nil
				and string.find(shopBody, "pinLimit.MinTextSize = UiKit.MIN_BODY_TEXT", 1, true)
					~= nil,
			"G168: ShopUi RumorRow auto-sizes with palette MUTED and Pin enforces MIN_BODY_TEXT"
		)
	end
	check(
		string.find(initSrc, 'Workspace:GetPropertyChangedSignal("CurrentCamera")', 1, true) ~= nil
			and string.find(initSrc, "setMax(contractTitle, 24)", 1, true) ~= nil
			and string.find(
					initSrc,
					"if contractFrame.Visible then\n\t\t\trenderContracts()",
					1,
					true
				)
				~= nil,
		"G168: init.client.luau rebinds CurrentCamera for layoutBottom and rescales ContractsUi on PreferredTextSize"
	)
	check(
		(
			string.sub(initSrc, 1, 10) == "--!strict\n"
			or string.sub(initSrc, 1, 11) == "--!strict\r\n"
		)
			and string.find(initSrc, "chromeAccentColor", 1, true) ~= nil
			and string.find(initSrc, "wireFocusRing", 1, true) ~= nil
			and string.find(initSrc, "applyYardPalette()", 1, true) ~= nil
			and string.find(initSrc, "applyContractPalette()", 1, true) ~= nil
			and string.find(initSrc, "applyCodexPalette()", 1, true) ~= nil
			and string.find(initSrc, "cols = if compact then 2 else 3", 1, true) ~= nil,
		"G236: init.client enforces --!strict, wires focus rings/chrome contrast guards, and adapts Codex grid columns on compact screens"
	)
end

-- G145: PreferredTextSize scaling & scrollIntoViewOffset helpers.
local largeMetrics = ShopCardHelper.mobileMetrics(360, 640, 1.4)
check(
	largeMetrics.textScale == 1.4
		and largeMetrics.minTextSize >= 20
		and largeMetrics.filterBarHeight >= 60
		and largeMetrics.buyButtonHeight >= 60
		and largeMetrics.rowHeight > 76
		and largeMetrics.compactRowHeight > 102,
	"G145: mobileMetrics scales text, bars, and row heights at PreferredTextSize Largest (1.4x)"
)
check(
	ShopCardHelper.scaledRowHeight(true, true, true, 1.4)
			> ShopCardHelper.scaledRowHeight(true, true, true, 1.0)
		and ShopCardHelper.scaledRowHeight(true, false, false, 1.0)
			> ShopCardHelper.scaledRowHeight(false, false, false, 1.0),
	"G145: scaledRowHeight scales with textScale and keeps compact rows taller than desktop"
)
check(
	ShopCardHelper.scrollIntoViewOffset(100, 240, 120, 48, 8) == 100
		and ShopCardHelper.scrollIntoViewOffset(100, 240, 40, 48, 8) == 32
		and ShopCardHelper.scrollIntoViewOffset(100, 240, 380, 48, 8) == 196
		and ShopCardHelper.scrollIntoViewOffset(100, 240, 0 / 0, 48, 8) == 100,
	"G145: scrollIntoViewOffset keeps visible items steady, scrolls off-screen edges cleanly, and guards NaN"
)
