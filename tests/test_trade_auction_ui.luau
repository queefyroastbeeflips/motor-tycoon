-- Offline checks for TradeAuctionHelper item -> IconSheet mapping, rarity borders, confirm/cancel flows, and formatting (G24).
local load = newServer({}, nil)
local TradeAuctionHelper = load("TradeAuctionHelper")
local IconSheet = load("IconSheet")
local SkinSwatches = load("SkinSwatches")

-- ---- item classification: icon sheet tiles + rarity borders ----
local vehicleCases = {
	{
		kind = "vehicle",
		id = "HeavyPickup",
		name = "Heavy-Duty Pickup",
		wantIcon = "Wheel",
		wantRarity = 1,
	},
	{ kind = "vehicle", id = "TowTruck", name = "Tow Truck", wantIcon = "Winch", wantRarity = 1 },
	{ kind = "vehicle", id = "Flatbed", name = "Flatbed Truck", wantIcon = "Bed", wantRarity = 2 },
	{ kind = "vehicle", id = "Forklift", name = "Forklift", wantIcon = "Frame", wantRarity = 2 },
}

for _, tc in vehicleCases do
	local got = TradeAuctionHelper.classifyItem(tc)
	check(
		got.iconKey == tc.wantIcon,
		tc.id .. " icon is " .. tc.wantIcon .. " (got " .. got.iconKey .. ")"
	)
	check(IconSheet.TILES[got.iconKey] ~= nil, tc.id .. " icon exists in IconSheet.TILES")
	check(got.rarity == tc.wantRarity, tc.id .. " rarity is " .. tostring(tc.wantRarity))
	check(
		got.borderColor == SkinSwatches.rarityColor(tc.wantRarity),
		tc.id .. " border matches SkinSwatches"
	)
end

local partCases = {
	{
		kind = "part",
		id = "p1",
		name = "Rare Pickup Engine (Mint)",
		wantIcon = "Engine",
		wantRarity = 3,
	},
	{
		kind = "part",
		id = "p2",
		name = "Uncommon Sedan Wheel Set (Worn)",
		wantIcon = "Wheel",
		wantRarity = 2,
	},
	{
		kind = "part",
		id = "p3",
		name = "Common Compact Cube (Good)",
		wantIcon = "Cube",
		wantRarity = 1,
	},
	{
		kind = "part",
		id = "p4",
		name = "Epic Classic Chrome Trim (Good)",
		wantIcon = "ChromeTrim",
		wantRarity = 4,
	},
	{
		kind = "part",
		id = "p5",
		name = "Legendary Classic Badge (Mint)",
		wantIcon = "VintageBadge",
		wantRarity = 5,
	},
	{
		kind = "part",
		id = "p6",
		name = "Mythic Industrial Motor (Mint)",
		wantIcon = "Electrical",
		wantRarity = 6,
	},
	{
		kind = "part",
		id = "p7",
		name = "Rare Heavy Guard",
		slot = "bumper",
		wantIcon = "Bumper",
		wantRarity = 3,
	},
}

for _, tc in partCases do
	local got = TradeAuctionHelper.classifyItem(tc)
	check(
		got.iconKey == tc.wantIcon,
		tc.id .. " icon is " .. tc.wantIcon .. " (got " .. got.iconKey .. ")"
	)
	check(IconSheet.TILES[got.iconKey] ~= nil, tc.id .. " icon exists in IconSheet.TILES")
	check(got.rarity == tc.wantRarity, tc.id .. " rarity is " .. tostring(tc.wantRarity))
	check(
		got.borderColor == SkinSwatches.rarityColor(tc.wantRarity),
		tc.id .. " border matches SkinSwatches"
	)
end

local itemAndSkinCases = {
	{
		kind = "item",
		id = "i1",
		name = "Chrome paint",
		wantIcon = "SpectralChrome",
		wantRarity = 4,
	},
	{
		kind = "item",
		id = "i2",
		name = "Candy Apple paint",
		wantIcon = "SpectralChrome",
		wantRarity = 2,
	},
	{
		kind = "item",
		id = "i3",
		name = "Sandstorm paint",
		wantIcon = "SpectralChrome",
		wantRarity = 1,
	},
	{
		kind = "item",
		id = "i4",
		name = "Collector Gold paint",
		wantIcon = "GoldWire",
		wantRarity = 0,
	},
	{
		kind = "skin",
		id = "e_chrome",
		name = "Chrome paint",
		wantIcon = "SpectralChrome",
		wantRarity = 4,
	},
	{
		kind = "skin",
		id = "rush_orange",
		name = "Rush Orange paint",
		wantIcon = "SpectralChrome",
		wantRarity = 0,
	},
}

for _, tc in itemAndSkinCases do
	local got = TradeAuctionHelper.classifyItem(tc)
	check(
		got.iconKey == tc.wantIcon,
		tc.id .. " icon is " .. tc.wantIcon .. " (got " .. got.iconKey .. ")"
	)
	check(IconSheet.TILES[got.iconKey] ~= nil, tc.id .. " icon exists in IconSheet.TILES")
	check(got.rarity == tc.wantRarity, tc.id .. " rarity is " .. tostring(tc.wantRarity))
	check(
		got.borderColor == SkinSwatches.rarityColor(tc.wantRarity),
		tc.id .. " border matches SkinSwatches"
	)
end

-- Uncommon must not be misclassified as Common, and nil input safely falls back.
check(
	TradeAuctionHelper.parseRarity("Uncommon Sedan Door (Good)") == 2,
	"Uncommon parsed as 2, not 1"
)
local fallback = TradeAuctionHelper.classifyItem(nil)
check(
	fallback.iconKey == "Bolts" and fallback.rarity == 0,
	"nil item falls back to Bolts / Standard"
)
check(
	fallback.borderColor == SkinSwatches.rarityColor(0),
	"fallback border matches Standard rarity"
)

-- ---- trade confirm & cancel states ----
local sNeedLock = TradeAuctionHelper.confirmState(false, false, false, false, 0)
check(
	not sNeedLock.ready and sNeedLock.tone == "need_lock" and sNeedLock.label == "Lock First",
	"need_lock state"
)

local sWaitPartner = TradeAuctionHelper.confirmState(true, false, false, false, 0)
check(
	not sWaitPartner.ready
		and sWaitPartner.tone == "wait_partner"
		and sWaitPartner.label == "Wait for Partner",
	"wait_partner state"
)

local sLockedWait = TradeAuctionHelper.confirmState(true, false, false, false, 1.2)
check(
	not sLockedWait.ready and sLockedWait.tone == "locked_wait" and sLockedWait.label == "Wait (2s)",
	"locked_wait countdown state"
)

local sCountdown = TradeAuctionHelper.confirmState(true, true, false, false, 2.2)
check(
	not sCountdown.ready and sCountdown.tone == "countdown" and sCountdown.label == "Confirm in 3s",
	"both-locked countdown state"
)

local sReady = TradeAuctionHelper.confirmState(true, true, false, false, 0)
check(sReady.ready and sReady.tone == "ready" and sReady.label == "Confirm Trade", "ready state")

local sConfirmed = TradeAuctionHelper.confirmState(true, true, true, false, 0)
check(
	not sConfirmed.ready and sConfirmed.label == "Confirmed (Wait)",
	"waiting for partner confirm"
)

local sCompleting = TradeAuctionHelper.confirmState(true, true, true, true, 0)
check(not sCompleting.ready and sCompleting.label == "Completing...", "both confirmed completing")

local cNoSession = TradeAuctionHelper.cancelPromptState(false, false)
check(not cNoSession.armed and cNoSession.label == "Close", "cancel with no session closes")
local cIdle = TradeAuctionHelper.cancelPromptState(false, true)
check(not cIdle.armed and cIdle.label == "Cancel", "unarmed active trade cancel")
local cArmed = TradeAuctionHelper.cancelPromptState(true, true)
check(cArmed.armed and cArmed.label == "End Trade?", "armed active trade cancel")

-- ---- auction row formatting, 2-step armed states, price & error formatting ----
local buyRow = { id = "b1", name = "Rare Pickup Engine (Mint)", price = 1250, seller = "Alex" }
local buyUnarmed = TradeAuctionHelper.formatAuctionRow("Buy", buyRow, nil, 0.1)
check(not buyUnarmed.armed and buyUnarmed.actionLabel == "Buy", "Buy row unarmed label")
check(string.find(buyUnarmed.subtitle, "$1,250", 1, true) ~= nil, "Buy row formats money")
local buyArmed = TradeAuctionHelper.formatAuctionRow("Buy", buyRow, "b1", 0.1)
check(
	buyArmed.armed and buyArmed.actionLabel == "Confirm Buy" and buyArmed.actionHint ~= nil,
	"Buy row armed confirmation"
)

local sellRow = { id = "s1", name = "Chrome paint", low = 500, high = 2000 }
local sellArmed = TradeAuctionHelper.formatAuctionRow("Sell", sellRow, "s1", 0.1)
check(sellArmed.armed and sellArmed.actionLabel == "Confirm Sell", "Sell row armed label")
check(
	string.find(sellArmed.subtitle, "$500", 1, true) ~= nil
		and string.find(sellArmed.subtitle, "$2,000", 1, true) ~= nil,
	"Sell row range"
)

local mineRow = { id = "m1", name = "Sandstorm paint", price = 900 }
local mineUnarmed = TradeAuctionHelper.formatAuctionRow("Mine", mineRow, nil, 0.15)
check(not mineUnarmed.armed and mineUnarmed.actionLabel == "Cancel", "Mine row unarmed Cancel")
check(string.find(mineUnarmed.subtitle, "15% fee", 1, true) ~= nil, "Mine row shows fee percentage")
local mineArmed = TradeAuctionHelper.formatAuctionRow("Mine", mineRow, "m1", 0.15)
check(
	mineArmed.armed and mineArmed.actionLabel == "Confirm Cancel",
	"Mine row 2-step Confirm Cancel"
)

local pOk = TradeAuctionHelper.validateSellPrice("$1,500", 500, 2000)
check(pOk.valid and pOk.price == 1500, "formatted price string accepted")
local pLow = TradeAuctionHelper.validateSellPrice("100", 500, 2000)
check(
	not pLow.valid and string.find(pLow.errorText or "", "$500", 1, true) ~= nil,
	"low price error includes minimum"
)
local pHigh = TradeAuctionHelper.validateSellPrice("9999", 500, 2000)
check(
	not pHigh.valid and string.find(pHigh.errorText or "", "$2,000", 1, true) ~= nil,
	"high price error includes maximum"
)
local pBad = TradeAuctionHelper.validateSellPrice("nope", 500, 2000)
check(not pBad.valid and pBad.errorText ~= nil, "non-numeric price rejected")

check(
	TradeAuctionHelper.formatErrorBanner("  Network timeout  ", "Fallback")
		== "Error: Network timeout",
	"error banner trims and prefixes"
)
check(
	TradeAuctionHelper.formatErrorBanner("Error: Already prefixed", "Fallback")
		== "Error: Already prefixed",
	"error banner does not double prefix"
)
check(
	TradeAuctionHelper.formatErrorBanner("", "Could not load.") == "Error: Could not load.",
	"empty error uses fallback"
)

for _, pair in
	{
		{ "trade", "yours" },
		{ "trade", "theirs" },
		{ "trade", "vehicle" },
		{ "auction", "Buy" },
		{ "auction", "Sell" },
		{ "auction", "Mine" },
	}
do
	local empty = TradeAuctionHelper.emptyStateText(pair[1], pair[2])
	check(
		#empty.title > 0 and #empty.detail > 0,
		"empty state text non-empty for " .. pair[1] .. "/" .. pair[2]
	)
end

-- ---- status card icon & row stroke helpers (G84) ----
local errIcon = TradeAuctionHelper.statusCardIcon("error")
local loadIcon = TradeAuctionHelper.statusCardIcon("loading")
local emptyIcon = TradeAuctionHelper.statusCardIcon("empty")
for _, pair in { { "error", errIcon }, { "loading", loadIcon }, { "empty", emptyIcon } } do
	check(
		IconSheet.hasTile(pair[2]) and IconSheet.hasTag(pair[2]),
		"statusCardIcon(" .. pair[1] .. ") maps to valid IconSheet tile & tag: " .. pair[2]
	)
end
check(errIcon ~= loadIcon and loadIcon ~= emptyIcon, "statusCardIcon tones are distinct")
check(TradeAuctionHelper.statusCardIcon("ERROR") == errIcon, "statusCardIcon is case-insensitive")
check(
	TradeAuctionHelper.statusCardIcon(nil) == emptyIcon,
	"statusCardIcon(nil) falls back to empty"
)
check(
	TradeAuctionHelper.statusCardIcon("unknown") == emptyIcon,
	"statusCardIcon(unknown) falls back to empty"
)

check(TradeAuctionHelper.rowStrokeWidth(true) == 2, "armed row stroke width is 2")
check(TradeAuctionHelper.rowStrokeWidth(false) == 1.5, "unarmed row stroke width is 1.5")
check(TradeAuctionHelper.rowStrokeWidth(nil) == 1.5, "nil armed row stroke width is 1.5")

-- ---- AuctionUi & TradeUi palette, IconSheet status card, UIStroke, and wireFeedback wiring (G84) ----
local CLIENT_SOURCES = (getfenv and getfenv(1).CLIENT_UI_SOURCES)
	or _G.CLIENT_UI_SOURCES
	or CLIENT_UI_SOURCES
check(typeof(CLIENT_SOURCES) == "table", "CLIENT_UI_SOURCES injected by run_tests")

local auctionSrc = CLIENT_SOURCES["AuctionUi.client.luau"]
local tradeSrc = CLIENT_SOURCES["TradeUi.client.luau"]
check(typeof(auctionSrc) == "string", "AuctionUi.client.luau present in CLIENT_UI_SOURCES")
check(typeof(tradeSrc) == "string", "TradeUi.client.luau present in CLIENT_UI_SOURCES")

for _, badRgb in
	{
		"Color3.fromRGB(110, 70, 150)",
		"Color3.fromRGB(64, 30, 34)",
		"Color3.fromRGB(66, 46, 24)",
		"Color3.fromRGB(64, 54, 24)",
		"Color3.fromRGB(165, 245, 190)",
		"Color3.fromRGB",
	}
do
	check(string.find(auctionSrc, badRgb, 1, true) == nil, "AuctionUi avoids raw RGB: " .. badRgb)
	check(string.find(tradeSrc, badRgb, 1, true) == nil, "TradeUi avoids raw RGB: " .. badRgb)
end

for _, token in
	{
		"UiKit.PALETTE.CARD",
		"UiKit.PALETTE.ERROR",
		"UiKit.PALETTE.WARN_TEXT",
		"UiKit.PALETTE.GOLD",
		"UiKit.PALETTE.ROW_ACTIVE",
	}
do
	check(string.find(auctionSrc, token, 1, true) ~= nil, "AuctionUi uses palette token " .. token)
end
for _, token in
	{
		"UiKit.PALETTE.CARD",
		"UiKit.PALETTE.ERROR",
		"UiKit.PALETTE.WARN_TEXT",
		"UiKit.PALETTE.SUCCESS_TEXT",
		"UiKit.PALETTE.ROW_ACTIVE",
	}
do
	check(string.find(tradeSrc, token, 1, true) ~= nil, "TradeUi uses palette token " .. token)
end

check(
	string.find(auctionSrc, "addStroke(openButton, UiKit.PALETTE.GOLD, 1.5, 0.35)", 1, true) ~= nil,
	"AuctionUi openButton has UiKit.PALETTE.GOLD UIStroke"
)
check(
	string.find(auctionSrc, 'UiKit.wireFeedback(openButton, "click")', 1, true) ~= nil,
	"AuctionUi openButton wires click feedback"
)
check(
	string.find(auctionSrc, 'UiKit.wireFeedback(close, "click")', 1, true) ~= nil
		and string.find(auctionSrc, 'UiKit.wireFeedback(collect, "click")', 1, true) ~= nil
		and string.find(auctionSrc, 'UiKit.wireFeedback(tabBtn, "click")', 1, true) ~= nil,
	"AuctionUi primary buttons wire click feedback"
)
check(
	string.find(tradeSrc, 'UiKit.wireFeedback(cancelButton, "click")', 1, true) ~= nil
		and string.find(tradeSrc, 'UiKit.wireFeedback(tabBtn, "click")', 1, true) ~= nil
		and string.find(tradeSrc, 'UiKit.wireFeedback(btn, "click")', 1, true) ~= nil,
	"TradeUi primary buttons wire click feedback"
)
check(
	string.find(auctionSrc, "TweenService", 1, true) == nil
		and string.find(tradeSrc, "TweenService", 1, true) == nil,
	"AuctionUi and TradeUi do not use TweenService"
)

for _, pair in { { "AuctionUi", auctionSrc }, { "TradeUi", tradeSrc } } do
	local name, src = pair[1], pair[2]
	check(
		string.find(src, "TradeAuctionHelper.statusCardIcon", 1, true) ~= nil,
		name .. " status cards resolve IconSheet tile via TradeAuctionHelper.statusCardIcon"
	)
	check(
		string.find(src, "TradeAuctionHelper.rowStrokeWidth", 1, true) ~= nil,
		name .. " rows use TradeAuctionHelper.rowStrokeWidth"
	)
	check(
		string.find(src, "IconSheet.createIconBadge", 1, true) ~= nil,
		name .. " renders IconSheet.createIconBadge on rows and status cards"
	)
	check(string.find(src, "UIStroke", 1, true) ~= nil, name .. " creates UIStroke borders")
end

-- ---- G97: Gamepad focus-trap, ModalBackdrop, B-dismiss, >= 44 px touch targets, >= 14 px text, & live palette ----
for _, pair in { { "AuctionUi", auctionSrc }, { "TradeUi", tradeSrc } } do
	local name, src = pair[1], pair[2]

	check(
		string.find(src, 'backdrop.Name = "ModalBackdrop"', 1, true) ~= nil
			and string.find(src, "backdrop.Active = true", 1, true) ~= nil
			and string.find(src, "backdrop.Selectable = false", 1, true) ~= nil
			and string.find(src, "backdrop.ZIndex = 4", 1, true) ~= nil
			and string.find(src, "frame.ZIndex = 5", 1, true) ~= nil
			and string.find(src, "backdrop.Visible = frame.Visible", 1, true) ~= nil,
		name .. " mounts non-selectable ModalBackdrop synced with frame.Visible behind panel"
	)

	check(
		string.find(src, "UiKit.closeOnB(frame)", 1, true) ~= nil
			and string.find(src, "UiKit.focusOnOpen(frame", 1, true) ~= nil
			and string.find(src, "UiKit.enforce(gui)", 1, true) ~= nil,
		name .. " wires UiKit.closeOnB, UiKit.focusOnOpen, and UiKit.enforce"
	)

	check(
		string.find(src, "NextSelectionUp =", 1, true) ~= nil
			and string.find(src, "NextSelectionDown =", 1, true) ~= nil
			and string.find(src, "NextSelectionLeft =", 1, true) ~= nil
			and string.find(src, "NextSelectionRight =", 1, true) ~= nil,
		name .. " wires all four D-pad NextSelection* directions for focus trapping"
	)

	check(
		string.find(src, "retryBtn", 1, true) ~= nil
			and string.find(src, "activeRetryBtn", 1, true) ~= nil,
		name .. " wires error retry button into gamepad focus trap and focusOnOpen"
	)

	check(
		string.find(src, "Selectable = false", 1, true) ~= nil
			and string.find(src, "ClipsDescendants = true", 1, true) ~= nil,
		name .. " marks scrolling containers/cards Selectable = false and clips descendants"
	)

	-- Every button(...) helper call's size argument (4th arg) must have height >= 44 px.
	local buttonCalls = 0
	local searchPos = 1
	while true do
		local bStart, bEnd = string.find(src, "button(", searchPos, true)
		if not bStart then
			break
		end
		local callBody = string.match(src, "^(%b())", bEnd)
		if callBody then
			local args: { string } = {}
			local depth = 0
			local argStart = 2
			for i = 2, #callBody - 1 do
				local ch = string.sub(callBody, i, i)
				if ch == "(" then
					depth += 1
				elseif ch == ")" then
					depth -= 1
				elseif ch == "," and depth == 0 then
					table.insert(args, string.sub(callBody, argStart, i - 1))
					argStart = i + 1
				end
			end
			table.insert(args, string.sub(callBody, argStart, #callBody - 1))
			local sizeArg = args[4]
			if sizeArg and string.find(sizeArg, "UDim2.", 1, true) ~= nil then
				buttonCalls += 1
				local hStr = string.match(sizeArg, "UDim2%.fromOffset%(%s*[^,]+,%s*(%d+)%s*%)")
					or string.match(sizeArg, "UDim2%.new%(%s*[^,]+,%s*[^,]+,%s*0,%s*(%d+)%s*%)")
				local h = if hStr then tonumber(hStr) else nil
				check(
					h ~= nil and h >= 44,
					string.format("%s button() sizeArg '%s' height >= 44 px", name, sizeArg)
				)
			end
		end
		searchPos = bEnd + 1
	end
	check(buttonCalls >= 3, name .. " audited >= 3 button() calls for >= 44 px height")

	-- No primary body/button UITextSizeConstraint MaxTextSize < 14 px (ignoring small pill/meta captions <= 12).
	for maxStr in string.gmatch(src, "MaxTextSize%s*=%s*(%d+)") do
		local n = tonumber(maxStr)
		check(
			n ~= nil and (n >= 14 or n <= 12),
			string.format(
				"%s MaxTextSize %s is >= 14 px for body/buttons (or <= 12 caption)",
				name,
				tostring(maxStr)
			)
		)
	end
	check(
		string.find(src, "MaxTextSize = 13", 1, true) == nil,
		name .. " removes sub-14 MaxTextSize = 13 caps from status banner / buttons / headings"
	)

	check(
		string.find(src, "UiKit.onPaletteChanged", 1, true) ~= nil
			and string.find(src, "local function applyPalette()", 1, true) ~= nil
			and string.find(src, "local P = UiKit.PALETTE", 1, true) == nil
			and string.find(src, "local WHITE = P.TEXT", 1, true) == nil
			and string.find(src, "local DARK = P.INK", 1, true) == nil,
		name .. " removes stale color caches and hooks UiKit.onPaletteChanged"
	)
end

-- TradeUi-specific focus-trap checks (tabs, cancel, yours/inventory cards, lock/confirm, invite accept/decline)
check(
	string.find(tradeSrc, "cancelButton.NextSelectionUp = cancelButton", 1, true) ~= nil
		and string.find(tradeSrc, "lockButton.NextSelectionRight = confirmButton", 1, true) ~= nil
		and string.find(tradeSrc, "confirmButton.NextSelectionLeft = lockButton", 1, true) ~= nil
		and string.find(tradeSrc, "accept.NextSelectionUp = accept", 1, true) ~= nil
		and string.find(tradeSrc, "decline.NextSelectionDown = decline", 1, true) ~= nil,
	"TradeUi traps D-pad navigation across cancel, lock/confirm, and invite buttons"
)
check(
	string.find(tradeSrc, "card.Selectable = false", 1, true) ~= nil
		and string.find(tradeSrc, "box.Selectable = false", 1, true) ~= nil,
	"TradeUi marks status cards and non-interactive offer rows Selectable = false"
)

-- AuctionUi-specific focus-trap checks (tabs, close, row box/go, retry, collect)
check(
	string.find(auctionSrc, "close.NextSelectionUp = close", 1, true) ~= nil
		and string.find(auctionSrc, "ctrl.box.NextSelectionRight = ctrl.go", 1, true) ~= nil
		and string.find(auctionSrc, "ctrl.go.NextSelectionLeft = ctrl.box", 1, true) ~= nil
		and string.find(auctionSrc, "retryBtn.NextSelectionUp = activeTab", 1, true) ~= nil
		and string.find(auctionSrc, "collect.NextSelectionDown = collect", 1, true) ~= nil,
	"AuctionUi traps D-pad navigation across close, tabs, sell price box, row action, retry, and collect"
)
check(
	string.find(auctionSrc, "box.Selectable = false", 1, true) ~= nil
		and string.find(auctionSrc, "holder.Selectable = false", 1, true) ~= nil,
	"AuctionUi marks status cards and row frames Selectable = false"
)

-- G141: Strings.t completeness & empty/error retry focus recovery across AuctionUi, TradeUi & TradeAuctionHelper
local allClientSources = (getfenv and getfenv(1).ALL_CLIENT_SOURCES)
	or _G.ALL_CLIENT_SOURCES
	or ALL_CLIENT_SOURCES
	or {}
local helperSrc = allClientSources["TradeAuctionHelper.luau"] or ""
check(
	string.find(helperSrc, 'Strings.t("TRADE_CONFIRM_BTN")', 1, true) ~= nil
		and string.find(helperSrc, 'Strings.t("AUCTION_EMPTY_BUY_TITLE")', 1, true) ~= nil
		and string.find(helperSrc, 'Strings.fmt("AUCTION_PRICE_MIN_FMT"', 1, true) ~= nil,
	"TradeAuctionHelper sources confirm, validation, and empty-state copy from Strings"
)
check(
	string.find(auctionSrc, 'Strings.t("AUCTION_LOAD_ERROR_TITLE")', 1, true) ~= nil
		and string.find(auctionSrc, 'Strings.t("AUCTION_FETCHING")', 1, true) ~= nil
		and string.find(auctionSrc, "priorFocus", 1, true) ~= nil
		and string.find(auctionSrc, "GuiService.SelectedObject = openButton", 1, true) ~= nil
		and string.find(auctionSrc, "if retryBtn then\n\t\t\tpick = retryBtn", 1, true) ~= nil,
	"AuctionUi localizes loading/error/empty copy and recovers gamepad focus on Retry and close"
)
check(
	string.find(tradeSrc, 'Strings.t("TRADE_INVALID_DATA")', 1, true) ~= nil
		and string.find(tradeSrc, 'Strings.t("TRADE_WAIT_SESSION")', 1, true) ~= nil
		and string.find(tradeSrc, 'Strings.t("TRADE_LOCK_TIMEOUT")', 1, true) ~= nil
		and string.find(tradeSrc, "priorFocus", 1, true) ~= nil
		and string.find(tradeSrc, "GuiService.SelectedObject = retryBtn", 1, true) ~= nil,
	"TradeUi localizes timeout/loading/error copy and recovers gamepad focus on Retry and close"
)

-- G159: PreferredTextSize live resize & ShopCardHelper.connectScrollIntoView audit
check(
	string.find(tradeSrc, 'GetPropertyChangedSignal("PreferredTextSize")', 1, true) ~= nil
		and string.find(tradeSrc, "applyTextScale", 1, true) ~= nil
		and string.find(tradeSrc, "ShopCardHelper.connectScrollIntoView", 1, true) ~= nil
		and string.find(tradeSrc, "UiKit.textScale()", 1, true) ~= nil,
	"TradeUi wires PreferredTextSize live resize, scroll-into-view, and card height scaling"
)
check(
	string.find(auctionSrc, 'GetPropertyChangedSignal("PreferredTextSize")', 1, true) ~= nil
		and string.find(auctionSrc, "applyTextScale", 1, true) ~= nil
		and string.find(auctionSrc, "ShopCardHelper.connectScrollIntoView(list", 1, true) ~= nil
		and string.find(auctionSrc, "UiKit.textScale()", 1, true) ~= nil,
	"AuctionUi wires PreferredTextSize live resize, list connectScrollIntoView, and row height scaling"
)

-- G181: Enforce >= 14 px MIN_BODY_TEXT floor and zero MIN_READABLE_TEXT / initPal across AuctionUi & TradeUi.
for _, entry in { { "AuctionUi", auctionSrc }, { "TradeUi", tradeSrc } } do
	local name, src = entry[1], entry[2]
	check(
		string.find(src, "MIN_READABLE_TEXT", 1, true) == nil
			and string.find(src, "initPal", 1, true) == nil
			and string.find(src, "MIN_BODY_TEXT", 1, true) ~= nil,
		"G181: " .. name .. " removes MIN_READABLE_TEXT & initPal and uses MIN_BODY_TEXT"
	)
	for minStr in string.gmatch(src, "MinTextSize%s*=%s*(%d+)") do
		local n = tonumber(minStr)
		check(
			n ~= nil and n >= 14,
			"G181: " .. name .. " literal MinTextSize >= 14 (got " .. minStr .. ")"
		)
	end
	for maxStr in string.gmatch(src, "MaxTextSize%s*=%s*(%d+)") do
		local n = tonumber(maxStr)
		check(
			n ~= nil and n >= 14,
			"G181: " .. name .. " literal MaxTextSize >= 14 (got " .. maxStr .. ")"
		)
	end
	check(
		string.find(src, "pad.PaddingBottom = UDim.new(0, 12)", 1, true) ~= nil
			and string.find(src, "priorFocus", 1, true) ~= nil,
		"G204: " .. name .. " restores priorFocus and ensures 12 px scroll bottom headroom"
	)
	check(
		string.find(src, "math.round(140 * scale)", 1, true) ~= nil
			and string.find(src, "TextTruncate.AtEnd", 1, true) ~= nil
			and string.find(src, "isObjectVisible", 1, true) ~= nil,
		"G237: "
			.. name
			.. " scales Retry at 1.4x, truncates long text cleanly, and guards focus restore visibility"
	)
end
