--!strict
-- Pure visual/state formatting helpers for TradeUi and AuctionUi (G24).
-- Keeps item -> IconSheet tile & SkinSwatches rarity border classification and confirm/price/error logic testable offline.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = Shared:WaitForChild("Config")
local Vehicles = require(Config:WaitForChild("Vehicles"))
local VehicleSkins = require(Config:WaitForChild("VehicleSkins"))

local IconSheet = require(script.Parent:WaitForChild("IconSheet"))
local SkinSwatches = require(script.Parent:WaitForChild("SkinSwatches"))
local UiKit = require(script.Parent:WaitForChild("UiKit"))

local TradeAuctionHelper = {}

export type ItemEntry = {
	kind: string?,
	id: string?,
	name: string?,
	slot: string?,
	rarity: number?,
}

export type ItemVisual = {
	iconKey: string,
	rarity: number,
	rarityLabel: string,
	borderColor: Color3,
	kindTag: string,
}

export type ConfirmState = {
	ready: boolean,
	label: string,
	sublabel: string,
	tone: string,
}

export type CancelPromptState = {
	label: string,
	hint: string,
	armed: boolean,
}

export type AuctionRowMeta = {
	subtitle: string,
	actionLabel: string,
	actionHint: string?,
	armed: boolean,
}

export type PriceCheck = {
	valid: boolean,
	price: number?,
	errorText: string?,
}

export type EmptyText = {
	title: string,
	detail: string,
}

local RARITY_WORDS: { { word: string, level: number } } = {
	{ word = "mythic", level = 6 },
	{ word = "legendary", level = 5 },
	{ word = "epic", level = 4 },
	{ word = "rare", level = 3 },
	{ word = "uncommon", level = 2 },
	{ word = "common", level = 1 },
}

local PART_KEYWORDS: { { pattern: string, slot: string?, tile: string? } } = {
	{ pattern = "engine", slot = "engine" },
	{ pattern = "wheel", slot = "tires" },
	{ pattern = "tire", slot = "tires" },
	{ pattern = "bed", slot = "bed" },
	{ pattern = "bumper", slot = "bumper" },
	{ pattern = "rack", slot = "rack" },
	{ pattern = "hood", tile = "Hood" },
	{ pattern = "door", tile = "Door" },
	{ pattern = "trunk", tile = "Door" },
	{ pattern = "glass", tile = "Glass" },
	{ pattern = "seat", tile = "Seats" },
	{ pattern = "interior", tile = "Seats" },
	{ pattern = "frame", tile = "Frame" },
	{ pattern = "cube", tile = "Cube" },
	{ pattern = "chrome", tile = "ChromeTrim" },
	{ pattern = "trim", tile = "ChromeTrim" },
	{ pattern = "badge", tile = "VintageBadge" },
	{ pattern = "coil", tile = "CopperWire" },
	{ pattern = "wire", tile = "CopperWire" },
	{ pattern = "motor", tile = "Electrical" },
	{ pattern = "electric", tile = "Electrical" },
	{ pattern = "plate", tile = "SteelSheet" },
	{ pattern = "panel", tile = "SteelSheet" },
	{ pattern = "roof", tile = "SteelSheet" },
	{ pattern = "sheet", tile = "SteelSheet" },
	{ pattern = "scrap", tile = "MixedScrap" },
}

local function stripPaintSuffix(name: string): string
	local trimmed = string.gsub(name, "%s+$", "")
	local lower = string.lower(trimmed)
	if string.sub(lower, -6) == " paint" then
		return string.sub(trimmed, 1, #trimmed - 6)
	end
	return trimmed
end

function TradeAuctionHelper.parseRarity(name: string?): number
	if typeof(name) ~= "string" or name == "" then
		return 0
	end
	local lower = string.lower(name)
	for _, entry in RARITY_WORDS do
		if string.find(lower, "%f[%a]" .. entry.word .. "%f[%A]") then
			return entry.level
		end
	end
	local matched = SkinSwatches.matchPaint(stripPaintSuffix(name), VehicleSkins)
	if matched and typeof(matched.rarity) == "number" then
		return math.clamp(math.floor(matched.rarity + 0.5), 0, 6)
	end
	return 0
end

local function partIconKey(id: string, name: string, slot: string?): string
	if typeof(slot) == "string" and slot ~= "" then
		return IconSheet.keyForPart(slot)
	end
	local combined = string.lower(id .. " " .. name)
	for _, rule in PART_KEYWORDS do
		if string.find(combined, rule.pattern, 1, true) then
			if rule.slot then
				return IconSheet.keyForPart(rule.slot)
			elseif rule.tile then
				return rule.tile
			end
		end
	end
	return IconSheet.keyForPart("gear")
end

local function itemOrSkinIconKey(id: string, name: string, kind: string): string
	local combined = string.lower(id .. " " .. name)
	if string.find(combined, "gold", 1, true) or string.find(combined, "hubcap", 1, true) then
		return "GoldWire"
	end
	if kind == "skin" or string.find(combined, "paint", 1, true) then
		return "SpectralChrome"
	end
	local matched = SkinSwatches.matchPaint(stripPaintSuffix(name), VehicleSkins)
		or (if id ~= "" and VehicleSkins.byId then VehicleSkins.byId(id) else nil)
	if matched then
		return "SpectralChrome"
	end
	return IconSheet.keyForShopItem(id, "Item")
end

local function resolveRarity(kind: string, id: string, name: string, explicit: number?): number
	if typeof(explicit) == "number" then
		return math.clamp(math.floor(explicit + 0.5), 0, 6)
	end
	if kind == "part" then
		return TradeAuctionHelper.parseRarity(name)
	end
	if kind == "item" or kind == "skin" then
		local byId = if id ~= "" and VehicleSkins.byId then VehicleSkins.byId(id) else nil
		if byId and typeof(byId.rarity) == "number" then
			return math.clamp(math.floor(byId.rarity + 0.5), 0, 6)
		end
		return TradeAuctionHelper.parseRarity(name)
	end
	if kind == "vehicle" then
		local def = if id ~= "" then (Vehicles :: any)[id] else nil
		if typeof(def) == "table" and typeof(def.unlockTier) == "number" then
			return math.clamp(math.floor(def.unlockTier + 0.5), 0, 6)
		end
		return 0
	end
	return 0
end

function TradeAuctionHelper.classifyItem(item: ItemEntry?): ItemVisual
	if typeof(item) ~= "table" then
		local rarity = 0
		return {
			iconKey = "Bolts",
			rarity = rarity,
			rarityLabel = SkinSwatches.rarityLabel(rarity),
			borderColor = SkinSwatches.rarityColor(rarity),
			kindTag = "Item",
		}
	end
	local kind = string.lower(if typeof(item.kind) == "string" then item.kind else "item")
	local id = if typeof(item.id) == "string" then item.id else ""
	local name = if typeof(item.name) == "string" then item.name else ""

	local iconKey: string
	local kindTag: string
	if kind == "vehicle" then
		iconKey = IconSheet.keyForShopItem(id, "Vehicle")
		kindTag = "Vehicle"
	elseif kind == "part" then
		iconKey = partIconKey(id, name, item.slot)
		kindTag = "Part"
	elseif kind == "skin" then
		iconKey = itemOrSkinIconKey(id, name, "skin")
		kindTag = "Skin"
	else
		iconKey = itemOrSkinIconKey(id, name, "item")
		kindTag = if string.find(string.lower(name), "paint", 1, true) then "Paint" else "Item"
	end

	local rarity = resolveRarity(kind, id, name, item.rarity)
	return {
		iconKey = iconKey,
		rarity = rarity,
		rarityLabel = SkinSwatches.rarityLabel(rarity),
		borderColor = SkinSwatches.rarityColor(rarity),
		kindTag = kindTag,
	}
end

function TradeAuctionHelper.confirmState(
	youLocked: boolean,
	themLocked: boolean,
	youConfirmed: boolean,
	themConfirmed: boolean?,
	waitSeconds: number
): ConfirmState
	local clampedWait = math.max(0, waitSeconds)
	if youConfirmed then
		return {
			ready = false,
			label = if themConfirmed then "Completing..." else "Confirmed (Wait)",
			sublabel = if themConfirmed
				then "Finalizing trade..."
				else "Waiting for partner to confirm",
			tone = "waiting",
		}
	end
	if clampedWait > 0 then
		local secs = math.ceil(clampedWait)
		if youLocked and themLocked then
			return {
				ready = false,
				label = string.format("Confirm in %ds", secs),
				sublabel = string.format("Review offers - ready in %ds", secs),
				tone = "countdown",
			}
		end
		return {
			ready = false,
			label = string.format("Wait (%ds)", secs),
			sublabel = string.format("Safety delay: %ds - both players must lock", secs),
			tone = "locked_wait",
		}
	end
	if not youLocked then
		return {
			ready = false,
			label = "Lock First",
			sublabel = "Step 1: Lock your offer to unlock Confirm",
			tone = "need_lock",
		}
	end
	if not themLocked then
		return {
			ready = false,
			label = "Wait for Partner",
			sublabel = "Waiting for partner to lock their offer",
			tone = "wait_partner",
		}
	end
	return {
		ready = true,
		label = "Confirm Trade",
		sublabel = "Both locked - press Confirm Trade to finish",
		tone = "ready",
	}
end

function TradeAuctionHelper.cancelPromptState(
	armed: boolean,
	hasSession: boolean
): CancelPromptState
	if not hasSession then
		return {
			label = "Close",
			hint = "Close trade window",
			armed = false,
		}
	end
	if armed then
		return {
			label = "End Trade?",
			hint = "Tap End Trade? again to cancel this trade.",
			armed = true,
		}
	end
	return {
		label = "Cancel",
		hint = "Cancel trade",
		armed = false,
	}
end

function TradeAuctionHelper.validateSellPrice(
	rawText: string,
	low: number,
	high: number
): PriceCheck
	local cleaned = string.gsub(rawText or "", "[$,%s]", "")
	local parsed = tonumber(cleaned)
	if not parsed or parsed ~= parsed or parsed == math.huge or parsed == -math.huge then
		return {
			valid = false,
			price = nil,
			errorText = "Enter a valid number for the listing price.",
		}
	end
	local rounded = math.floor(parsed + 0.5)
	if rounded < low then
		return {
			valid = false,
			price = nil,
			errorText = string.format("Minimum price is %s.", UiKit.money(low)),
		}
	end
	if rounded > high then
		return {
			valid = false,
			price = nil,
			errorText = string.format("Maximum price is %s.", UiKit.money(high)),
		}
	end
	return {
		valid = true,
		price = rounded,
		errorText = nil,
	}
end

function TradeAuctionHelper.formatAuctionRow(
	tab: string,
	row: any,
	armedId: string?,
	fee: number?
): AuctionRowMeta
	local id = if typeof(row) == "table" and typeof(row.id) == "string" then row.id else ""
	local name = if typeof(row) == "table" and typeof(row.name) == "string"
		then row.name
		else "Item"
	local isArmed = armedId ~= nil and id ~= "" and armedId == id

	if tab == "Buy" then
		local priceText = UiKit.money(if typeof(row) == "table" then (row.price or 0) else 0)
		local sellerText = if typeof(row) == "table" and row.seller ~= nil
			then tostring(row.seller)
			else "Seller"
		return {
			subtitle = string.format("%s  \u{00B7}  %s", priceText, sellerText),
			actionLabel = if isArmed then "Confirm Buy" else "Buy",
			actionHint = if isArmed
				then string.format(
					"Tap Confirm Buy to buy %s for %s from %s.",
					name,
					priceText,
					sellerText
				)
				else nil,
			armed = isArmed,
		}
	elseif tab == "Sell" then
		local lowText = UiKit.money(if typeof(row) == "table" then (row.low or 0) else 0)
		local highText = UiKit.money(if typeof(row) == "table" then (row.high or 0) else 0)
		return {
			subtitle = string.format("Range: %s - %s", lowText, highText),
			actionLabel = if isArmed then "Confirm Sell" else "Sell",
			actionHint = if isArmed
				then string.format("Tap Confirm Sell to list %s.", name)
				else nil,
			armed = isArmed,
		}
	end

	local priceText = UiKit.money(if typeof(row) == "table" then (row.price or 0) else 0)
	local feePct = math.floor(((fee or 0.1) * 100) + 0.5)
	return {
		subtitle = string.format("Listed %s (%d%% fee)", priceText, feePct),
		actionLabel = if isArmed then "Confirm Cancel" else "Cancel",
		actionHint = if isArmed
			then string.format("Tap Confirm Cancel to take %s off the market.", name)
			else nil,
		armed = isArmed,
	}
end

function TradeAuctionHelper.formatErrorBanner(rawError: string?, fallback: string?): string
	local text = if typeof(rawError) == "string" then rawError else ""
	text = string.gsub(text, "^%s+", "")
	text = string.gsub(text, "%s+$", "")
	if text == "" then
		text = fallback or "Something went wrong. Please try again."
	end
	if string.sub(string.lower(text), 1, 6) == "error:" then
		return text
	end
	return "Error: " .. text
end

function TradeAuctionHelper.emptyStateText(screen: string, tab: string?): EmptyText
	if screen == "trade" then
		if tab == "yours" then
			return {
				title = "No items offered",
				detail = "Select an item below to add it to your offer.",
			}
		elseif tab == "theirs" then
			return {
				title = "No partner offer yet",
				detail = "Waiting for the other player to add items.",
			}
		end
		local label = if tab == "vehicle"
			then "vehicles"
			elseif tab == "skin" then "skins"
			elseif tab == "part" then "parts"
			elseif tab == "item" then "paints or items"
			else "tradable items"
		return {
			title = "No " .. label .. " to trade",
			detail = "Items on cooldown or equipped may be hidden.",
		}
	end

	if tab == "Buy" then
		return {
			title = "No listings available",
			detail = "Nothing is for sale in this server right now.",
		}
	elseif tab == "Sell" then
		return {
			title = "Nothing eligible to sell",
			detail = "Find wreck parts or crate paints to list them here.",
		}
	end
	return {
		title = "No active listings",
		detail = "Items you list in the Sell tab appear here.",
	}
end

local STATUS_CARD_ICONS: { [string]: string } = {
	error = "Electrical",
	loading = "Gear",
	empty = "Bundle",
}

function TradeAuctionHelper.statusCardIcon(tone: string?): string
	if typeof(tone) == "string" then
		local key = STATUS_CARD_ICONS[string.lower(tone)]
		if key then
			return key
		end
	end
	return STATUS_CARD_ICONS.empty
end

function TradeAuctionHelper.rowStrokeWidth(armed: boolean?): number
	return if armed == true then 2 else 1.5
end

return TradeAuctionHelper
