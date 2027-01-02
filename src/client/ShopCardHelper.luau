--!strict
-- Pure shop card presentation & 2-step confirm state machine (G28).
-- Maps shop items to rarity tiers, formatted prices, locked/owned/short states, and safe confirm taps.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = Shared:WaitForChild("Config")
local Pricing = require(Config:WaitForChild("Pricing"))
local Progression = require(Config:WaitForChild("Progression"))
local Shops = require(Config:WaitForChild("Shops"))

local IconSheet = require(script.Parent:WaitForChild("IconSheet"))
local SkinSwatches = require(script.Parent:WaitForChild("SkinSwatches"))
local Strings = require(script.Parent:WaitForChild("Strings"))
local UiKit = require(script.Parent:WaitForChild("UiKit"))

local ShopCardHelper = {}

ShopCardHelper.MIN_TOUCH_TARGET = 44
ShopCardHelper.MIN_TEXT_SIZE = UiKit.MIN_BODY_TEXT
ShopCardHelper.CONFIRM_LABEL = Strings.t("SHOP_CONFIRM")
ShopCardHelper.ROW_OWNED_BG = UiKit.PALETTE.ROW_ACTIVE
ShopCardHelper.ROW_LOCKED_BG = UiKit.PALETTE.CARD
ShopCardHelper.SHORT_BTN_BG = UiKit.PALETTE.TRACK
ShopCardHelper.BADGE_BG = UiKit.PALETTE.INK

local function syncPaletteTokens()
	local pal = UiKit.PALETTE
	ShopCardHelper.ROW_OWNED_BG = pal.ROW_ACTIVE
	ShopCardHelper.ROW_LOCKED_BG = pal.CARD
	ShopCardHelper.SHORT_BTN_BG = pal.TRACK
	ShopCardHelper.BADGE_BG = pal.INK
end

syncPaletteTokens()
UiKit.onPaletteChanged(syncPaletteTokens)

export type RarityInfo = {
	tier: number,
	label: string,
	color: Color3,
}

export type ShopItemLike = {
	itemId: string,
	kind: string,
	price: number,
	stock: string?,
	unlockTier: number?,
}

export type ShopItemInput = Shops.ShopItem | ShopItemLike

export type ShopContext = {
	tier: number?,
	money: number?,
	ownedOnce: boolean?,
	ownedCount: number?,
	pricing: typeof(Pricing)?,
	progression: { any }?,
}

export type CardStatus = "owned" | "locked" | "short" | "available"
export type FilterKey = "all" | "Vehicle" | "Tool" | "Machine" | "affordable"

export type FilterDef = {
	key: FilterKey,
	labelKey: string,
}

export type FilterSummary = {
	total: number,
	shown: number,
	filterKey: FilterKey,
	countText: string,
	emptyText: string?,
	canReset: boolean,
	resetText: string?,
}

export type CardDescription = {
	detailText: string,
	requirementText: string?,
	blurbText: string?,
	statusNote: string,
}

export type MobileLayoutMetrics = {
	compact: boolean,
	textScale: number,
	touchTarget: number,
	minTextSize: number,
	panelMaxW: number,
	panelMaxH: number,
	filterBarHeight: number,
	filterChipHeight: number,
	resetButtonWidth: number,
	resetButtonHeight: number,
	pinButtonSize: number,
	buyButtonWidth: number,
	buyButtonHeight: number,
	emptyCardHeight: number,
	rowHeight: number,
	compactRowHeight: number,
}

export type ShopCardState = {
	itemId: string,
	kind: string,
	status: CardStatus,
	owned: boolean,
	ownedCount: number,
	ownedText: string,
	detailText: string,
	statusNote: string,
	locked: boolean,
	needTier: number,
	unlockRequirement: string?,
	price: number,
	priceText: string,
	short: number,
	shortText: string?,
	canPurchase: boolean,
	canPin: boolean,
	rarity: RarityInfo,
	rowBackgroundColor: Color3,
	strokeColor: Color3,
	strokeTransparency: number,
	iconAccent: Color3,
	detailColor: Color3,
	layoutOffset: number,
}

export type ConfirmState = {
	shopId: string?,
	itemId: string?,
}

export type BuyButtonMode = "owned" | "locked" | "short" | "buy" | "confirm"

export type BuyButtonState = {
	mode: BuyButtonMode,
	text: string,
	backgroundColor: Color3,
	textColor: Color3,
	borderColor: Color3?,
	borderThickness: number,
	autoButtonColor: boolean,
	interactive: boolean,
	armed: boolean,
}

export type TapResult = {
	action: "none" | "armed" | "purchase",
	buttonState: BuyButtonState,
}

local function isFiniteNumber(value: unknown): boolean
	return typeof(value) == "number"
		and value == value
		and value ~= math.huge
		and value ~= -math.huge
end

-- Formats prices consistently via UiKit.money (e.g. 1500 -> "$1,500").
function ShopCardHelper.formatPrice(amount: number): string
	local safe = if isFiniteNumber(amount) then amount else 0
	return UiKit.money(safe)
end

-- Assigns a rarity tier (1..6), label, and SkinSwatches color from tier, price, stock, and kind.
function ShopCardHelper.rarityFor(item: ShopItemInput): RarityInfo
	local unlockTier = if typeof(item) == "table" and isFiniteNumber(item.unlockTier)
		then math.max(0, math.floor(item.unlockTier :: number))
		else 0
	local price = if typeof(item) == "table" and isFiniteNumber(item.price)
		then math.max(0, item.price)
		else 0
	local stock = if typeof(item) == "table" and typeof(item.stock) == "string"
		then item.stock
		else "Standard"
	local kind = if typeof(item) == "table" and typeof(item.kind) == "string"
		then item.kind
		else "Tool"

	local tier = 1
	if unlockTier >= 5 or price >= 1500000 then
		tier = 6
	elseif unlockTier >= 4 or price >= 500000 then
		tier = 5
	elseif unlockTier >= 3 or price >= 250000 then
		tier = 4
	elseif stock == "Rare" or unlockTier >= 2 or price >= 10000 then
		tier = 3
	elseif unlockTier >= 1 or price >= 1000 or (kind == "Vehicle" and price >= 3000) then
		tier = 2
	end

	return {
		tier = tier,
		label = SkinSwatches.rarityLabel(tier),
		color = SkinSwatches.rarityColor(tier),
	}
end

-- Computes the full display and purchase state for one shop catalog item.
function ShopCardHelper.computeCardState(item: ShopItemInput, ctx: ShopContext?): ShopCardState
	local context: ShopContext = if typeof(ctx) == "table" then ctx else {}
	local kind = item.kind
	local isMachine = kind == "Machine"
	local rawOwnedCount = if isFiniteNumber(context.ownedCount)
		then math.max(0, math.floor(context.ownedCount :: number))
		else 0
	local owned = not isMachine and context.ownedOnce == true
	local ownedCount = if isMachine then rawOwnedCount else (if owned then 1 else 0)

	local playerTier = if isFiniteNumber(context.tier) then context.tier :: number else 0
	local needTier = if item.stock == "Restricted" and isFiniteNumber(item.unlockTier)
		then math.max(0, math.floor(item.unlockTier :: number))
		else 0
	local locked = not owned and playerTier < needTier

	local basePrice = if isFiniteNumber(item.price) then math.max(0, item.price) else 0
	local pricingMod = context.pricing or Pricing
	local price = pricingMod.price(kind, basePrice, if isMachine then ownedCount else 0)
	local priceText = ShopCardHelper.formatPrice(price)

	local short = 0
	if not owned and not locked and isFiniteNumber(context.money) then
		short = math.max(0, price - math.floor(context.money :: number))
	end
	local shortText = if short > 0
		then Strings.fmt("SHOP_SHORT_FMT", ShopCardHelper.formatPrice(short))
		else nil

	local progressionList = context.progression or Progression
	local unlockRequirement = if locked
		then IconSheet.unlockRequirement(needTier, progressionList, ShopCardHelper.formatPrice)
		else nil

	local ownedText = if isMachine
		then Strings.fmt("SHOP_OWNED_COUNT_FMT", ownedCount)
		elseif owned then Strings.t("SHOP_OWNED_ONCE")
		else Strings.t("SHOP_OWNED_ZERO")

	local status: CardStatus = if owned
		then "owned"
		elseif locked then "locked"
		elseif short > 0 then "short"
		else "available"

	local rarity = ShopCardHelper.rarityFor(item)

	local pal = UiKit.PALETTE
	local rowBg = if owned
		then ShopCardHelper.ROW_OWNED_BG
		elseif locked then ShopCardHelper.ROW_LOCKED_BG
		else pal.ROW
	local strokeColor = if owned
		then (if UiKit.meetsChromeContrast(pal.GREEN, rowBg) then pal.GREEN else pal.SUCCESS_TEXT)
		elseif locked then (if UiKit.meetsChromeContrast(pal.AMBER, rowBg)
			then pal.AMBER
			else pal.WARN_TEXT)
		else (if UiKit.meetsChromeContrast(rarity.color, rowBg) then rarity.color else pal.GOLD)
	local strokeTransparency = if owned then 0.35 elseif locked then 0.45 else 0.25
	local iconAccent = if owned
		then (if UiKit.meetsTextContrast(pal.GREEN, pal.INK) then pal.GREEN else pal.SUCCESS_TEXT)
		elseif locked then (if UiKit.meetsTextContrast(pal.AMBER, pal.TRACK)
			then pal.AMBER
			else pal.WARN_TEXT)
		else (if UiKit.meetsChromeContrast(rarity.color, pal.INK)
			then rarity.color
			else pal.GOLD)
	local detailColor = if owned
		then pal.SUCCESS_TEXT
		elseif locked then pal.MUTED
		elseif short > 0 then pal.WARN_TEXT
		else pal.GOLD
	local layoutOffset = if owned then 1000 elseif locked then 500 else 0
	local detailText = string.format("%s  \u{00B7}  %s", priceText, ownedText)
	local statusNote = if owned
		then Strings.t("OWNED")
		elseif locked then (unlockRequirement or Strings.t("LOCKED"))
		elseif shortText ~= nil then shortText
		else Strings.t("BUY")

	return {
		itemId = item.itemId,
		kind = kind,
		status = status,
		owned = owned,
		ownedCount = ownedCount,
		ownedText = ownedText,
		detailText = detailText,
		statusNote = statusNote,
		locked = locked,
		needTier = needTier,
		unlockRequirement = unlockRequirement,
		price = price,
		priceText = priceText,
		short = short,
		shortText = shortText,
		canPurchase = status == "available" or status == "short",
		canPin = not owned,
		rarity = rarity,
		rowBackgroundColor = rowBg,
		strokeColor = strokeColor,
		strokeTransparency = strokeTransparency,
		iconAccent = iconAccent,
		detailColor = detailColor,
		layoutOffset = layoutOffset,
	}
end

-- Creates a fresh 2-step Buy confirmation state container.
function ShopCardHelper.newConfirmState(): ConfirmState
	return {
		shopId = nil,
		itemId = nil,
	}
end

-- Clears any armed 2-step confirmation target.
function ShopCardHelper.disarm(confirm: ConfirmState?)
	if typeof(confirm) ~= "table" then
		return
	end
	confirm.shopId = nil
	confirm.itemId = nil
end

-- Returns true only when the given (shopId, itemId) pair is currently armed.
function ShopCardHelper.isArmed(confirm: ConfirmState?, shopId: string?, itemId: string?): boolean
	if typeof(confirm) ~= "table" or typeof(shopId) ~= "string" or typeof(itemId) ~= "string" then
		return false
	end
	return confirm.shopId == shopId and confirm.itemId == itemId
end

-- Arms (shopId, itemId) for 2-step confirm when cardState is affordable & unlocked.
function ShopCardHelper.arm(
	confirm: ConfirmState,
	shopId: string,
	itemId: string,
	cardState: ShopCardState?
): boolean
	if typeof(confirm) ~= "table" or typeof(shopId) ~= "string" or typeof(itemId) ~= "string" then
		return false
	end
	if cardState ~= nil and cardState.status ~= "available" then
		return false
	end
	confirm.shopId = shopId
	confirm.itemId = itemId
	return true
end

-- Computes the Buy button visual & interaction state for a card and arm flag.
function ShopCardHelper.buttonState(cardState: ShopCardState, armed: boolean?): BuyButtonState
	if cardState.status == "owned" then
		return {
			mode = "owned",
			text = Strings.t("OWNED"),
			backgroundColor = UiKit.PALETTE.DISABLED,
			textColor = UiKit.PALETTE.TEXT,
			borderColor = nil,
			borderThickness = 0,
			autoButtonColor = false,
			interactive = false,
			armed = false,
		}
	elseif cardState.status == "locked" then
		return {
			mode = "locked",
			text = Strings.t("LOCKED"),
			backgroundColor = UiKit.PALETTE.DISABLED,
			textColor = UiKit.PALETTE.TEXT,
			borderColor = nil,
			borderThickness = 0,
			autoButtonColor = false,
			interactive = false,
			armed = false,
		}
	elseif cardState.status == "short" then
		return {
			mode = "short",
			text = cardState.shortText
				or Strings.fmt("SHOP_SHORT_FMT", ShopCardHelper.formatPrice(cardState.short)),
			backgroundColor = ShopCardHelper.SHORT_BTN_BG,
			textColor = UiKit.PALETTE.TEXT,
			borderColor = UiKit.PALETTE.AMBER,
			borderThickness = 1,
			autoButtonColor = true,
			interactive = true,
			armed = false,
		}
	elseif armed == true then
		local confirmText = Strings.t("SHOP_CONFIRM")
		if confirmText == "SHOP_CONFIRM" then
			confirmText = ShopCardHelper.CONFIRM_LABEL
		end
		local confirmBg = UiKit.PALETTE.AMBER
		local confirmFg = if UiKit.meetsTextContrast(UiKit.PALETTE.ON_GOLD, confirmBg)
			then UiKit.PALETTE.ON_GOLD
			else UiKit.PALETTE.TEXT
		return {
			mode = "confirm",
			text = confirmText,
			backgroundColor = confirmBg,
			textColor = confirmFg,
			borderColor = UiKit.PALETTE.GOLD,
			borderThickness = 2,
			autoButtonColor = true,
			interactive = true,
			armed = true,
		}
	end

	return {
		mode = "buy",
		text = Strings.t("BUY"),
		backgroundColor = UiKit.PALETTE.GREEN,
		textColor = UiKit.PALETTE.TEXT,
		borderColor = nil,
		borderThickness = 0,
		autoButtonColor = true,
		interactive = true,
		armed = false,
	}
end

-- Advances the 2-step confirm Buy state machine on a button tap.
function ShopCardHelper.tapBuy(
	confirm: ConfirmState,
	shopId: string,
	itemId: string,
	cardState: ShopCardState
): TapResult
	if cardState.status == "owned" or cardState.status == "locked" then
		return {
			action = "none",
			buttonState = ShopCardHelper.buttonState(cardState, false),
		}
	end
	if cardState.status == "short" then
		ShopCardHelper.disarm(confirm)
		return {
			action = "purchase",
			buttonState = ShopCardHelper.buttonState(cardState, false),
		}
	end
	if ShopCardHelper.isArmed(confirm, shopId, itemId) then
		ShopCardHelper.disarm(confirm)
		return {
			action = "purchase",
			buttonState = ShopCardHelper.buttonState(cardState, false),
		}
	end
	ShopCardHelper.arm(confirm, shopId, itemId, cardState)
	return {
		action = "armed",
		buttonState = ShopCardHelper.buttonState(cardState, true),
	}
end

ShopCardHelper.FILTERS = {
	{ key = "all", labelKey = "SHOP_FILTER_ALL" },
	{ key = "Vehicle", labelKey = "SHOP_FILTER_VEHICLES" },
	{ key = "Tool", labelKey = "SHOP_FILTER_TOOLS" },
	{ key = "Machine", labelKey = "SHOP_FILTER_MACHINES" },
	{ key = "affordable", labelKey = "SHOP_FILTER_AFFORD" },
} :: { FilterDef }

-- Returns the ordered subset of filter tabs relevant to the given shop item list.
function ShopCardHelper.availableFilters(items: { ShopItemInput }): { FilterDef }
	local presentKinds: { [string]: boolean } = {}
	for _, item in items do
		if typeof(item) == "table" and typeof(item.kind) == "string" then
			presentKinds[item.kind] = true
		end
	end
	local out: { FilterDef } = {}
	for _, def in ShopCardHelper.FILTERS do
		if def.key == "all" or def.key == "affordable" or presentKinds[def.key] == true then
			table.insert(out, def)
		end
	end
	return out
end

-- Returns true when a shop item and its computed cardState match the active filter.
function ShopCardHelper.matchesFilter(
	item: ShopItemInput,
	cardState: ShopCardState,
	filterKey: FilterKey?
): boolean
	if filterKey == nil or filterKey == "all" then
		return true
	end
	if filterKey == "affordable" then
		return cardState.status == "available"
	end
	return item.kind == filterKey
end

-- Summarizes visible vs total catalog items and supplies an empty-state message and reset CTA when 0 match.
function ShopCardHelper.summarizeVisible(
	totalCount: number,
	shownCount: number,
	filterKey: FilterKey?
): FilterSummary
	local activeFilter: FilterKey = if filterKey then filterKey else "all"
	local safeTotal = if isFiniteNumber(totalCount) then math.max(0, math.floor(totalCount)) else 0
	local safeShown = if isFiniteNumber(shownCount) then math.max(0, math.floor(shownCount)) else 0
	local emptyText: string? = nil
	if safeShown == 0 then
		emptyText = if safeTotal == 0 or activeFilter == "all"
			then Strings.t("SHOP_EMPTY")
			else Strings.t("SHOP_FILTER_EMPTY")
	end
	local canReset = safeShown == 0 and safeTotal > 0 and activeFilter ~= "all"
	return {
		total = safeTotal,
		shown = safeShown,
		filterKey = activeFilter,
		countText = Strings.fmt("SHOP_COUNT_FMT", safeShown, safeTotal),
		emptyText = emptyText,
		canReset = canReset,
		resetText = if canReset then Strings.t("SHOP_FILTER_RESET") else nil,
	}
end

-- Normalizes card description lines (price/owned detail, unlock requirement, and trimmed tool blurb).
function ShopCardHelper.describeCard(cardState: ShopCardState, blurb: string?): CardDescription
	local cleanBlurb: string? = nil
	if typeof(blurb) == "string" then
		local trimmed = string.gsub(blurb, "^%s+", "")
		trimmed = string.gsub(trimmed, "%s+$", "")
		if trimmed ~= "" then
			cleanBlurb = trimmed
		end
	end
	return {
		detailText = cardState.detailText,
		requirementText = cardState.unlockRequirement,
		blurbText = cleanBlurb,
		statusNote = cardState.statusNote,
	}
end

-- Returns touch-safe (>= 44 px) chip width for a given shop filter tab across phone and desktop widths.
function ShopCardHelper.filterChipWidth(filterKey: FilterKey, compact: boolean?): number
	local isCompact = compact == true
	local width = if filterKey == "all"
		then (if isCompact then 58 else 64)
		elseif filterKey == "affordable" then (if isCompact then 108 else 116)
		else (if isCompact then 90 else 98)
	return math.max(ShopCardHelper.MIN_TOUCH_TARGET, width)
end

-- Computes responsive 360x640 / 640x360 / desktop metrics with >= 44 px touch targets and PreferredTextSize scaling.
function ShopCardHelper.mobileMetrics(
	viewportW: number?,
	viewportH: number?,
	textScaleOverride: number?
): MobileLayoutMetrics
	local safeW = if isFiniteNumber(viewportW) and (viewportW :: number) > 100
		then viewportW :: number
		else 1280
	local safeH = if isFiniteNumber(viewportH) and (viewportH :: number) > 100
		then viewportH :: number
		else 720
	local compact = IconSheet.isCompactCard(safeW)
	local rawScale = if isFiniteNumber(textScaleOverride)
		then textScaleOverride :: number
		else UiKit.textScale()
	local scale = math.clamp(rawScale, 1, 1.6)
	local touch = math.max(44, ShopCardHelper.MIN_TOUCH_TARGET)
	local minText = math.floor(math.max(14, ShopCardHelper.MIN_TEXT_SIZE) * scale + 0.5)
	local scaledBar = math.max(touch, math.floor(44 * scale + 0.5))

	local baseBuyW = if compact then 96 else 102
	local scaledBuyW = math.max(baseBuyW, math.floor(baseBuyW * math.min(scale, 1.3) + 0.5))
	local baseResetW = if compact then 132 else 140
	local scaledResetW = math.max(baseResetW, math.floor(baseResetW * math.min(scale, 1.3) + 0.5))
	local scaledPin = math.max(touch, math.floor(40 * scale + 0.5))

	return {
		compact = compact,
		textScale = scale,
		touchTarget = touch,
		minTextSize = minText,
		panelMaxW = if safeW < 420 then 340 else 460,
		panelMaxH = if safeH < 420 then 280 elseif compact then 380 else 420,
		filterBarHeight = scaledBar,
		filterChipHeight = scaledBar,
		resetButtonWidth = scaledResetW,
		resetButtonHeight = scaledBar,
		pinButtonSize = scaledPin,
		buyButtonWidth = scaledBuyW,
		buyButtonHeight = scaledBar,
		emptyCardHeight = math.floor((if compact then 124 else 116) * scale + 0.5),
		rowHeight = math.floor(76 * scale + 0.5),
		compactRowHeight = math.floor(102 * scale + 0.5),
	}
end

-- Returns a PreferredTextSize-scaled row height for Shop cards so larger font scales never clip subtitles.
function ShopCardHelper.scaledRowHeight(
	compact: boolean,
	hasBlurb: boolean,
	hasUnlock: boolean,
	textScaleOverride: number?
): number
	local base = if compact
		then (if hasBlurb and hasUnlock then 142 elseif hasBlurb or hasUnlock then 122 else 102)
		else (if hasBlurb and hasUnlock then 112 elseif hasBlurb or hasUnlock then 94 else 76)
	local rawScale = if isFiniteNumber(textScaleOverride)
		then textScaleOverride :: number
		else UiKit.textScale()
	local scale = math.clamp(rawScale, 1, 1.6)
	return math.floor(base * scale + 0.5)
end

-- Computes a new single-axis CanvasPosition offset so a focused item inside a ScrollingFrame is visible.
function ShopCardHelper.scrollIntoViewOffset(
	canvasPos: number,
	viewportSize: number,
	itemStart: number,
	itemSize: number,
	padding: number?
): number
	local cur = if isFiniteNumber(canvasPos) then math.max(0, canvasPos) else 0
	local win = if isFiniteNumber(viewportSize) then math.max(0, viewportSize) else 0
	if win <= 0 or not isFiniteNumber(itemStart) or not isFiniteNumber(itemSize) then
		return cur
	end
	local pad = math.clamp(if isFiniteNumber(padding) then padding :: number else 8, 0, win * 0.25)
	local startPos = math.max(0, itemStart)
	local sizePos = math.max(0, itemSize)
	if startPos < cur + pad then
		return math.max(0, startPos - pad)
	end
	local itemEnd = startPos + sizePos
	local viewEnd = cur + win - pad
	if itemEnd > viewEnd then
		return math.max(0, itemEnd + pad - win)
	end
	return cur
end

-- Keeps a ScrollingFrame scrolled to whichever focusable descendant receives gamepad/keyboard SelectionGained.
function ShopCardHelper.connectScrollIntoView(
	scrollFrame: ScrollingFrame,
	horizontal: boolean?,
	padding: number?
)
	local hooked: { [Instance]: boolean } = {}
	local function wire(inst: Instance)
		if hooked[inst] or not inst:IsA("GuiObject") then
			return
		end
		local guiObj = inst :: GuiObject
		local okSig, sig = pcall(function()
			return (guiObj :: any).SelectionGained
		end)
		if not okSig or typeof(sig) ~= "RBXScriptSignal" then
			return
		end
		hooked[inst] = true
		sig:Connect(function()
			local canvas = scrollFrame.CanvasPosition
			local winSize = scrollFrame.AbsoluteWindowSize
			if horizontal then
				local relX = guiObj.AbsolutePosition.X - scrollFrame.AbsolutePosition.X + canvas.X
				local nextX = ShopCardHelper.scrollIntoViewOffset(
					canvas.X,
					winSize.X,
					relX,
					guiObj.AbsoluteSize.X,
					padding
				)
				if math.abs(nextX - canvas.X) > 0.5 then
					scrollFrame.CanvasPosition = Vector2.new(nextX, canvas.Y)
				end
			else
				local relY = guiObj.AbsolutePosition.Y - scrollFrame.AbsolutePosition.Y + canvas.Y
				local nextY = ShopCardHelper.scrollIntoViewOffset(
					canvas.Y,
					winSize.Y,
					relY,
					guiObj.AbsoluteSize.Y,
					padding
				)
				if math.abs(nextY - canvas.Y) > 0.5 then
					scrollFrame.CanvasPosition = Vector2.new(canvas.X, nextY)
				end
			end
		end)
	end
	for _, d in scrollFrame:GetDescendants() do
		wire(d)
	end
	scrollFrame.DescendantAdded:Connect(wire)
end

return ShopCardHelper
