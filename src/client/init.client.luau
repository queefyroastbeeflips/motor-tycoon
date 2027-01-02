--!strict
-- Client entry point: toast notifications and the shop menu.
-- All state-changing actions go to the server through remotes; the server validates everything.
-- Buttons are large (touch friendly). Input stays on ProximityPrompts: keyboard keys, matching gamepad buttons
-- (set in server Util/RateLimit) and tap on mobile.

local ContextActionService = game:GetService("ContextActionService")
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ProximityPromptService = game:GetService("ProximityPromptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Remotes = require(Shared:WaitForChild("Remotes"))
local Config = Shared:WaitForChild("Config")
local Shops = require(Config:WaitForChild("Shops"))
local IncomeRate = require(Config:WaitForChild("IncomeRate"))
local Machines = require(Config:WaitForChild("Machines"))
local Vehicles = require(Config:WaitForChild("Vehicles"))
local Tools = require(Config:WaitForChild("Tools"))
local Progression = require(Config:WaitForChild("Progression"))
local Yard = require(Config:WaitForChild("Yard"))
local Build = require(Config:WaitForChild("Build"))
local Pricing = require(Config:WaitForChild("Pricing"))
local Objectives = require(Config:WaitForChild("Objectives"))

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

local gui = Instance.new("ScreenGui")
gui.Name = "MotorTycoonUI"
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling -- a panel draws over the HUD, children over their panel
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = false
gui.Parent = playerGui

-- Every panel: dark ink with a thin gold edge, as on the welcome card.
local UiKit = require(script:WaitForChild("UiKit"))
local Motion = require(script:WaitForChild("Motion"))
local IconSheet = require(script:WaitForChild("IconSheet"))
local Strings = require(script:WaitForChild("Strings"))
local HudPolish = require(script:WaitForChild("HudPolish"))
local F = UiKit.FONTS
local formatMoney = UiKit.money
local function panelLook(panel: Frame): UIStroke
	local pal = UiKit.PALETTE
	panel.BackgroundColor3 = pal.INK
	local edge = Instance.new("UIStroke")
	edge.Color = pal.GOLD
	edge.Transparency = 0.45
	edge.Thickness = 1.5
	edge.Parent = panel
	return edge
end

local function chromeAccentColor(preferred: Color3, bg: Color3, fallback: Color3?): Color3
	if UiKit.meetsChromeContrast(preferred, bg) then
		return preferred
	end
	local pal = UiKit.PALETTE
	for _, candidate in { fallback, pal.GOLD, pal.TEXT, pal.ON_GOLD, pal.INK } do
		if candidate and UiKit.meetsChromeContrast(candidate, bg) then
			return candidate
		end
	end
	return pal.TEXT
end

local function wireFocusRing(button: GuiButton, stroke: UIStroke, restSync: (() -> ())?)
	local function applyFocused(focused: boolean)
		if focused then
			local pal = UiKit.PALETTE
			stroke.Enabled = true
			stroke.Thickness = 3
			stroke.Transparency = 0
			stroke.Color = chromeAccentColor(pal.GOLD, button.BackgroundColor3, pal.TEXT)
		elseif restSync then
			restSync()
		end
	end
	button.SelectionGained:Connect(function()
		applyFocused(true)
	end)
	button.SelectionLost:Connect(function()
		applyFocused(false)
	end)
	applyFocused(GuiService.SelectedObject == button)
end

-- Queued toast stack (G18: FIFO bounded queue, non-overlapping slots) ---------------------------
do
	local toastQueue: { HudPolish.ToastItem } = {}
	local activeToasts: { TextLabel } = {}
	local activeTexts: { string } = {}

	local function toneFor(kind: string): (Color3, number)
		local pal = UiKit.PALETTE
		if kind == "error" then
			return pal.ERROR, 0.1
		elseif kind == "cash" or kind == "success" then
			return pal.GREEN, 0.1
		end
		return pal.TEXT, 0.5
	end

	local function maxVisibleToasts(): number
		local obj = gui:FindFirstChild("ObjectiveLine")
		if obj and obj:IsA("GuiObject") and obj.Visible and obj.AnchorPoint.Y < 0.5 then
			return math.min(1, HudPolish.MAX_VISIBLE_TOASTS)
		end
		return HudPolish.MAX_VISIBLE_TOASTS
	end

	local function restackActive()
		for i, card in activeToasts do
			local targetPos = UDim2.new(0.5, 0, 0, HudPolish.toastSlotTop(i))
			Motion.tween(
				card,
				TweenInfo.new(0.16, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
				{ Position = targetPos },
				{ player = player }
			)
		end
	end

	local pumpToasts: () -> ()

	local function showToastItem(item: HudPolish.ToastItem)
		local slot = #activeToasts + 1
		local restY = HudPolish.toastSlotTop(slot)
		local card = Instance.new("TextLabel")
		card.Name = "ToastCard"
		card.AnchorPoint = Vector2.new(0.5, 0)
		card.Size = UDim2.new(0.6, 0, 0, HudPolish.TOAST_HEIGHT)
		local pal = UiKit.PALETTE
		card.BackgroundColor3 = pal.INK
		card.TextColor3 = pal.TEXT
		card.TextScaled = true
		card.Font = F.BODY
		card.Text = item.text
		card.ZIndex = 10
		card.Parent = gui

		local corner = Instance.new("UICorner")
		corner.CornerRadius = UDim.new(0, 8)
		corner.Parent = card

		local tone, strokeAlpha = toneFor(item.kind)
		local edge = Instance.new("UIStroke")
		edge.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
		edge.Color = tone
		edge.Transparency = strokeAlpha
		edge.Thickness = 1.5
		edge.Parent = card

		local air = Instance.new("UIPadding")
		air.PaddingTop = UDim.new(0, 6)
		air.PaddingBottom = UDim.new(0, 6)
		air.PaddingLeft = UDim.new(0, 12)
		air.PaddingRight = UDim.new(0, 12)
		air.Parent = card

		local limit = Instance.new("UITextSizeConstraint")
		limit.MaxTextSize = 20
		limit.MinTextSize = UiKit.MIN_BODY_TEXT
		limit.Parent = card

		table.insert(activeToasts, card)
		table.insert(activeTexts, item.text)
		if Motion.isReduced(player) then
			card.Position = UDim2.new(0.5, 0, 0, restY)
			card.BackgroundTransparency = 0.08
			card.TextTransparency = 0
		else
			card.Position = UDim2.new(0.5, 0, 0, restY - 14)
			card.BackgroundTransparency = 1
			card.TextTransparency = 1
			Motion.tween(
				card,
				TweenInfo.new(0.18, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
				{
					Position = UDim2.new(0.5, 0, 0, restY),
					BackgroundTransparency = 0.08,
					TextTransparency = 0,
				},
				{ player = player }
			)
		end

		local holdSeconds = HudPolish.TOAST_LIFE_SECONDS
		task.delay(holdSeconds, function()
			local function finish()
				local idx = table.find(activeToasts, card)
				if idx then
					table.remove(activeToasts, idx)
					table.remove(activeTexts, idx)
				end
				if card.Parent then
					card:Destroy()
				end
				restackActive()
				pumpToasts()
			end

			Motion.tween(
				card,
				TweenInfo.new(0.22, Enum.EasingStyle.Quad, Enum.EasingDirection.In),
				{
					BackgroundTransparency = 1,
					TextTransparency = 1,
				},
				{ player = player, onComplete = finish }
			)
		end)
	end

	pumpToasts = function()
		while HudPolish.canShowToast(#activeToasts) and #activeToasts < maxVisibleToasts() do
			local nextItem = HudPolish.popToast(toastQueue)
			if not nextItem then
				break
			end
			showToastItem(nextItem)
		end
	end

	Remotes.get("Notify").OnClientEvent:Connect(function(text: unknown)
		if typeof(text) ~= "string" then
			return
		end
		local kind = UiKit.notifyFeedback(text)
		HudPolish.enqueueToast(toastQueue, text, kind, nil, activeTexts)
		pumpToasts()
	end)
end

-- Shop menu -------------------------------------------------------------------------------------
local ShopCardHelper = require(script:WaitForChild("ShopCardHelper"))
local shopFrame = Instance.new("Frame")
shopFrame.AnchorPoint = Vector2.new(0.5, 0.5)
shopFrame.Position = UDim2.fromScale(0.5, 0.5)
shopFrame.Size = UDim2.fromOffset(460, 380)
shopFrame.BackgroundColor3 = UiKit.PALETTE.INK
shopFrame.Visible = false
shopFrame.Parent = gui
local shopStroke = panelLook(shopFrame)
local shopCorner = Instance.new("UICorner")
shopCorner.CornerRadius = UDim.new(0, 10)
shopCorner.Parent = shopFrame

local shopScale = Instance.new("UIScale")
shopScale.Name = "ShopScale"
shopScale.Scale = 1
shopScale.Parent = shopFrame

local title = Instance.new("TextLabel")
title.Size = UDim2.new(1, -152, 0, 44)
title.Position = UDim2.fromOffset(12, 4)
title.BackgroundTransparency = 1
title.TextXAlignment = Enum.TextXAlignment.Left
title.TextWrapped = true
title.TextTruncate = Enum.TextTruncate.AtEnd
title.TextColor3 = UiKit.PALETTE.GOLD
title.TextScaled = true
title.Font = Enum.Font.GothamBlack
title.Parent = shopFrame
local titleLimit = Instance.new("UITextSizeConstraint")
titleLimit.MaxTextSize = 24
titleLimit.MinTextSize = UiKit.MIN_BODY_TEXT
titleLimit.Parent = title

local shopCount = Instance.new("TextLabel")
shopCount.Name = "ShopCount"
shopCount.Size = UDim2.fromOffset(88, 28)
shopCount.Position = UDim2.new(1, -144, 0, 11)
shopCount.BackgroundColor3 = UiKit.PALETTE.CARD
shopCount.TextColor3 = UiKit.PALETTE.MUTED
shopCount.Font = F.BOLD
shopCount.TextScaled = true
shopCount.TextTruncate = Enum.TextTruncate.AtEnd
shopCount.Text = ""
shopCount.Visible = false
shopCount.Parent = shopFrame
do
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, 6)
	c.Parent = shopCount
	local limit = Instance.new("UITextSizeConstraint")
	limit.MaxTextSize = 14
	limit.MinTextSize = UiKit.MIN_BODY_TEXT
	limit.Parent = shopCount
end

local closeButton = Instance.new("TextButton")
closeButton.Size = UDim2.fromOffset(44, 44)
closeButton.Position = UDim2.new(1, -50, 0, 4)
closeButton.BackgroundColor3 = UiKit.PALETTE.RED
closeButton.Text = "X"
closeButton.TextColor3 = UiKit.PALETTE.TEXT
closeButton.TextScaled = true
closeButton.Font = F.BOLD
closeButton.Parent = shopFrame
local shopCloseStroke = Instance.new("UIStroke")
shopCloseStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
shopCloseStroke.Parent = closeButton
local function syncShopCloseStroke()
	local pal = UiKit.PALETTE
	shopCloseStroke.Thickness = 1.5
	shopCloseStroke.Transparency = 0.35
	shopCloseStroke.Color = chromeAccentColor(pal.MUTED, pal.RED, pal.TEXT)
end
wireFocusRing(closeButton, shopCloseStroke, syncShopCloseStroke)
do
	local round = Instance.new("UICorner")
	round.CornerRadius = UDim.new(0, 8)
	round.Parent = closeButton
	local limit = Instance.new("UITextSizeConstraint")
	limit.MaxTextSize = 22
	limit.MinTextSize = UiKit.MIN_BODY_TEXT
	limit.Parent = closeButton
end
UiKit.wireFeedback(closeButton, "click")

local filterBar = Instance.new("ScrollingFrame")
filterBar.Name = "ShopFilterBar"
filterBar.Position = UDim2.fromOffset(8, 50)
filterBar.Size = UDim2.new(1, -16, 0, 44)
filterBar.BackgroundTransparency = 1
filterBar.BorderSizePixel = 0
filterBar.ScrollBarThickness = 0
filterBar.ScrollingDirection = Enum.ScrollingDirection.X
filterBar.AutomaticCanvasSize = Enum.AutomaticSize.X
filterBar.CanvasSize = UDim2.new()
filterBar.Parent = shopFrame
local filterLayout = Instance.new("UIListLayout")
filterLayout.FillDirection = Enum.FillDirection.Horizontal
filterLayout.Padding = UDim.new(0, 6)
filterLayout.SortOrder = Enum.SortOrder.LayoutOrder
filterLayout.Parent = filterBar

local list = Instance.new("ScrollingFrame")
list.Position = UDim2.fromOffset(8, 100)
list.Size = UDim2.new(1, -16, 1, -108)
list.BackgroundTransparency = 1
list.ScrollBarThickness = 6
list.AutomaticCanvasSize = Enum.AutomaticSize.Y
list.CanvasSize = UDim2.new()
list.Parent = shopFrame
local layout = Instance.new("UIListLayout")
layout.Padding = UDim.new(0, 6)
layout.SortOrder = Enum.SortOrder.LayoutOrder
layout.Parent = list
local shopListPad = Instance.new("UIPadding")
shopListPad.PaddingBottom = UDim.new(0, 12)
shopListPad.Parent = list

local function displayName(itemId: string): string
	local machine = Machines[itemId]
	if machine then
		return machine.displayName
	end
	local vehicle = Vehicles[itemId]
	if vehicle then
		return vehicle.displayName
	end
	local tool = Tools[itemId]
	if tool then
		return tool.name
	end
	return itemId
end

local currentShop: string? = nil
local activeShopFilter: ShopCardHelper.FilterKey = "all"
local confirmState = ShopCardHelper.newConfirmState()

closeButton.Activated:Connect(function()
	ShopCardHelper.disarm(confirmState)
	shopFrame.Visible = false
end)
shopFrame:GetPropertyChangedSignal("Visible"):Connect(function()
	if not shopFrame.Visible then
		ShopCardHelper.disarm(confirmState)
	end
end)

local function renderShop(shopId: string)
	local shop = Shops[shopId]
	if not shop then
		return
	end
	ShopCardHelper.disarm(confirmState)
	local tierValue = player:GetAttribute("Tier")
	local tier = if typeof(tierValue) == "number" then tierValue else 0
	local cam = Workspace.CurrentCamera
	local viewportX = if cam then cam.ViewportSize.X else 1920
	local viewportY = if cam then cam.ViewportSize.Y else 1080
	local shopMetrics = ShopCardHelper.mobileMetrics(viewportX, viewportY)
	local compact = shopMetrics.compact
	local tScale = shopMetrics.textScale
	local function sy(px: number): number
		return math.floor(px * tScale + 0.5)
	end
	local countW = math.max(88, UiKit.fontSize(76))
	local countH = math.max(28, UiKit.fontSize(14) + 12)
	shopCount.Size = UDim2.fromOffset(countW, countH)
	shopCount.Position = UDim2.new(1, -(56 + countW), 0, math.floor((52 - countH) / 2))
	title.Size = UDim2.new(1, -(64 + countW), 0, 44)
	filterBar.Size = UDim2.new(1, -16, 0, shopMetrics.filterBarHeight)
	list.Position = UDim2.fromOffset(8, 56 + shopMetrics.filterBarHeight)
	list.Size = UDim2.new(1, -16, 1, -(64 + shopMetrics.filterBarHeight))
	title.Text = Strings.fmt("SHOP_TITLE_FMT", shop.displayName, tier)
	for _, child in list:GetChildren() do
		if child:IsA("Frame") then
			child:Destroy()
		end
	end
	for _, child in filterBar:GetChildren() do
		if child:IsA("GuiObject") then
			child:Destroy()
		end
	end
	local stats = player:FindFirstChild("leaderstats")
	local money = stats and stats:FindFirstChild("Money")
	local moneyValue: number? = if money and money:IsA("IntValue") then money.Value else nil
	local buySyncs: { () -> () } = {}
	local function syncAllBuyButtons()
		for _, sync in buySyncs do
			sync()
		end
	end

	local visibleCatalog: { Shops.ShopItem } = {}
	for _, item in shop.items do
		if item.needsParts and ReplicatedStorage:GetAttribute("PartsActive") ~= true then
			continue
		end
		if item.needsRestore and ReplicatedStorage:GetAttribute("RestoreActive") ~= true then
			continue
		end
		if item.needsWinch and ReplicatedStorage:GetAttribute("WinchActive") ~= true then
			continue
		end
		table.insert(visibleCatalog, item)
	end

	local filterDefs = ShopCardHelper.availableFilters(visibleCatalog)
	local validFilter = false
	for _, def in filterDefs do
		if def.key == activeShopFilter then
			validFilter = true
			break
		end
	end
	if not validFilter then
		activeShopFilter = "all"
	end

	local chipButtons: { TextButton } = {}
	local activeChipBtn: TextButton? = nil
	for idx, def in filterDefs do
		local isSelected = def.key == activeShopFilter
		local pal = UiKit.PALETTE
		local chip = Instance.new("TextButton")
		chip.Name = "Filter_" .. def.key
		chip.LayoutOrder = idx
		local baseChipW = ShopCardHelper.filterChipWidth(def.key, compact)
		local chipW = math.max(baseChipW, math.floor(baseChipW * tScale + 0.5))
		chip.Size = UDim2.fromOffset(chipW, shopMetrics.filterChipHeight)
		chip.BackgroundColor3 = if isSelected then pal.GOLD else pal.CARD
		chip.TextColor3 = if isSelected then pal.ON_GOLD else pal.TEXT
		chip.Font = F.BOLD
		chip.TextScaled = true
		chip.TextWrapped = true
		chip.TextTruncate = Enum.TextTruncate.AtEnd
		chip.Text = Strings.t(def.labelKey)
		chip.Parent = filterBar
		local chipCorner = Instance.new("UICorner")
		chipCorner.CornerRadius = UDim.new(0, 8)
		chipCorner.Parent = chip
		local chipPad = Instance.new("UIPadding")
		chipPad.PaddingLeft = UDim.new(0, 6)
		chipPad.PaddingRight = UDim.new(0, 6)
		chipPad.Parent = chip
		local chipStroke = Instance.new("UIStroke")
		chipStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
		chipStroke.Parent = chip
		wireFocusRing(chip, chipStroke, function()
			local current = UiKit.PALETTE
			chipStroke.Thickness = if isSelected then 2 else 1
			chipStroke.Transparency = if isSelected then 0 else 0.45
			chipStroke.Color = if isSelected
				then chromeAccentColor(current.GOLD, current.GOLD, current.TEXT)
				else chromeAccentColor(current.MUTED, current.CARD, current.TEXT)
		end)
		local chipLimit = Instance.new("UITextSizeConstraint")
		chipLimit.MaxTextSize = math.max(14, UiKit.fontSize(14))
		chipLimit.MinTextSize = UiKit.MIN_BODY_TEXT
		chipLimit.Parent = chip
		UiKit.wireFeedback(chip, "click")
		chip.Activated:Connect(function()
			if activeShopFilter ~= def.key then
				activeShopFilter = def.key
				renderShop(shopId)
			end
		end)
		table.insert(chipButtons, chip)
		if isSelected then
			activeChipBtn = chip
		end
	end

	type ShopRowFocus = { order: number, btn: TextButton }
	local cardFocusRows: { ShopRowFocus } = {}
	local resetEmptyBtn: TextButton? = nil
	local rowIndex = 0
	local shownCount = 0
	for _, item in visibleCatalog do
		-- One-off items (vehicles, tools) can be owned once; machines can be bought repeatedly.
		local ownedOnce = player:GetAttribute("Owned_" .. item.itemId) == true
		local ownedAttr = player:GetAttribute("MachineCount_" .. item.itemId)
		local ownedCount = if typeof(ownedAttr) == "number" then ownedAttr else 0
		local cardState = ShopCardHelper.computeCardState(item, {
			tier = tier,
			money = moneyValue,
			ownedOnce = ownedOnce,
			ownedCount = ownedCount,
			pricing = Pricing,
			progression = Progression,
		})
		if not ShopCardHelper.matchesFilter(item, cardState, activeShopFilter) then
			continue
		end
		shownCount += 1
		local toolInfo = Tools[item.itemId]
		local unlockText = cardState.unlockRequirement
		local iconKey = IconSheet.keyForShopItem(item.itemId, item.kind)

		local baseRowHeight = ShopCardHelper.scaledRowHeight(
			compact,
			toolInfo ~= nil,
			unlockText ~= nil,
			shopMetrics.textScale
		)
		local rowHeight = if compact and tScale > 1
			then math.max(
				baseRowHeight,
				if toolInfo ~= nil and unlockText ~= nil
					then sy(158)
					elseif toolInfo ~= nil or unlockText ~= nil then sy(134)
					else sy(108)
			)
			elseif
				not compact
				and tScale > 1
				and (toolInfo ~= nil or unlockText ~= nil)
			then math.max(
				baseRowHeight,
				if toolInfo ~= nil and unlockText ~= nil then sy(126) else sy(104)
			)
			else baseRowHeight
		local row = Instance.new("Frame")
		row.Name = "ShopRow_" .. item.itemId
		row.Size = UDim2.new(1, -6, 0, rowHeight)
		row.BackgroundColor3 = cardState.rowBackgroundColor
		-- Things you can still buy come first; what you own sinks to the bottom (a phone shows about two rows).
		rowIndex += 1
		row.LayoutOrder = rowIndex + cardState.layoutOffset
		row.Parent = list
		local rowRound = Instance.new("UICorner")
		rowRound.CornerRadius = UDim.new(0, 8)
		rowRound.Parent = row
		local rowStroke = Instance.new("UIStroke")
		rowStroke.Thickness = if cardState.owned or cardState.locked then 1 else 1.5
		rowStroke.Color = cardState.strokeColor
		rowStroke.Transparency = cardState.strokeTransparency
		rowStroke.Parent = row

		local iconSize = if compact then 40 else 44
		local iconPos = if compact then UDim2.fromOffset(8, 8) else UDim2.new(0, 8, 0.5, -22)
		IconSheet.createIconBadge(
			row,
			iconKey,
			iconSize,
			iconPos,
			cardState.iconAccent,
			cardState.locked
		)

		local currentPal = UiKit.PALETTE
		local textX = if compact then 54 else 60
		local pinW = if tScale > 1 then math.max(44, UiKit.fontSize(40)) else 44
		local buyW = if tScale > 1
			then math.max(shopMetrics.buyButtonWidth, UiKit.fontSize(if compact then 82 else 88))
			else shopMetrics.buyButtonWidth
		local textWidthOffset = if compact then -62 else -(buyW + pinW + 78)
		local function line(y: number, height: number, size: number, font: Enum.Font): TextLabel
			local label = Instance.new("TextLabel")
			label.Position = UDim2.fromOffset(textX, sy(y))
			label.Size = UDim2.new(1, textWidthOffset, 0, math.max(height, sy(height)))
			label.BackgroundTransparency = 1
			label.TextXAlignment = Enum.TextXAlignment.Left
			label.TextWrapped = true
			label.TextTruncate = Enum.TextTruncate.AtEnd
			label.TextScaled = true
			label.TextColor3 = currentPal.TEXT
			label.Font = font
			label.Parent = row
			local limit = Instance.new("UITextSizeConstraint")
			local scaledLineMax = math.max(UiKit.MIN_BODY_TEXT, UiKit.fontSize(size))
			limit.MaxTextSize = scaledLineMax
			limit.MinTextSize = UiKit.MIN_BODY_TEXT
			limit.Parent = label
			return label
		end
		line(6, 20, 17, F.BOLD).Text = displayName(item.itemId)
		local detail = line(27, 18, 14, F.BODY)
		detail.TextColor3 = cardState.detailColor
		detail.Text = string.format("%s  \u{00B7}  %s", cardState.priceText, cardState.ownedText)

		local badgeW = if compact then math.min(math.max(80, sy(76)), 98) else math.max(88, sy(88))
		local badgeH = math.max(22, sy(22))
		local rarityBadge = Instance.new("Frame")
		rarityBadge.Name = "RarityBadge"
		rarityBadge.Size = UDim2.fromOffset(badgeW, badgeH)
		rarityBadge.Position = if compact
			then UDim2.new(0, 8, 1, -(sy(26) + badgeH))
			else UDim2.fromOffset(textX, sy(47))
		rarityBadge.BackgroundColor3 = ShopCardHelper.BADGE_BG
		rarityBadge.BorderSizePixel = 0
		rarityBadge.Parent = row
		local rarityCorner = Instance.new("UICorner")
		rarityCorner.CornerRadius = UDim.new(0, 5)
		rarityCorner.Parent = rarityBadge
		local rarityStroke = Instance.new("UIStroke")
		rarityStroke.Thickness = 1
		rarityStroke.Color =
			chromeAccentColor(cardState.rarity.color, ShopCardHelper.BADGE_BG, currentPal.GOLD)
		rarityStroke.Transparency = if cardState.locked then 0.45 else 0.15
		rarityStroke.Parent = rarityBadge
		local rarityPad = Instance.new("UIPadding")
		rarityPad.PaddingLeft = UDim.new(0, 4)
		rarityPad.PaddingRight = UDim.new(0, 4)
		rarityPad.Parent = rarityBadge
		local rarityLabel = Instance.new("TextLabel")
		rarityLabel.Size = UDim2.fromScale(1, 1)
		rarityLabel.BackgroundTransparency = 1
		rarityLabel.Font = F.BOLD
		rarityLabel.TextScaled = true
		rarityLabel.TextTruncate = Enum.TextTruncate.AtEnd
		rarityLabel.TextColor3 = if UiKit.meetsTextContrast(
				cardState.rarity.color,
				ShopCardHelper.BADGE_BG
			)
			then cardState.rarity.color
			else currentPal.TEXT
		rarityLabel.Text = string.upper(cardState.rarity.label)
		rarityLabel.Parent = rarityBadge
		local rarityLimit = Instance.new("UITextSizeConstraint")
		rarityLimit.MaxTextSize = math.max(14, UiKit.fontSize(14))
		rarityLimit.MinTextSize = UiKit.MIN_BODY_TEXT
		rarityLimit.Parent = rarityLabel

		local kindTag = Instance.new("TextLabel")
		kindTag.Name = "KindTag"
		kindTag.Position = if compact
			then UDim2.new(0, 8, 1, -sy(24))
			else UDim2.fromOffset(textX + badgeW + 6, sy(48))
		kindTag.Size = if compact
			then UDim2.new(1, -(buyW + pinW + 30), 0, sy(20))
			else UDim2.new(1, textWidthOffset - (badgeW + 6), 0, sy(20))
		kindTag.BackgroundTransparency = 1
		kindTag.TextXAlignment = Enum.TextXAlignment.Left
		kindTag.TextTruncate = Enum.TextTruncate.AtEnd
		kindTag.TextScaled = true
		kindTag.Font = F.BODY
		kindTag.TextColor3 = currentPal.MUTED
		kindTag.Text = item.kind
		kindTag.Parent = row
		local kLimit = Instance.new("UITextSizeConstraint")
		kLimit.MaxTextSize = math.max(14, UiKit.fontSize(14))
		kLimit.MinTextSize = UiKit.MIN_BODY_TEXT
		kLimit.Parent = kindTag

		local extraY = if compact then 48 else 70
		if unlockText then
			local reqH = if tScale > 1 then 26 else 18
			local req = line(extraY, reqH, 14, F.BOLD)
			req.TextColor3 = currentPal.WARN_TEXT
			req.Text = unlockText
			if toolInfo then
				local blurbY = extraY + reqH + 2
				local blurbH = if tScale > 1 then 28 else 18
				local blurb = line(blurbY, blurbH, 14, F.REGULAR)
				blurb.TextColor3 = currentPal.MUTED
				blurb.Text = toolInfo.blurb
			end
		elseif toolInfo then
			local blurbH = if tScale > 1 then 32 else 18
			local blurb = line(extraY, blurbH, 14, F.REGULAR)
			blurb.TextColor3 = currentPal.MUTED
			blurb.Text = toolInfo.blurb
		end
		-- Pin (LAUNCH_SPECS L7): save for this item; the goal line shows it once the starter goals are done.
		if cardState.canPin then
			local isPinned = player:GetAttribute("PinnedGoal") == item.itemId
			local pin = Instance.new("TextButton")
			pin.Name = "Pin"
			pin.AnchorPoint = Vector2.new(1, if compact then 1 else 0.5)
			pin.Size = UDim2.fromOffset(44, 44)
			if tScale > 1 then
				pin.Size = UDim2.fromOffset(pinW, shopMetrics.buyButtonHeight)
			end
			pin.Position = if compact
				then UDim2.new(1, -(buyW + 14), 1, -4)
				else UDim2.new(1, -(buyW + 14), 0.5, 0)
			pin.Text = if isPinned then Strings.t("PINNED") else Strings.t("PIN")
			pin.TextScaled = true
			pin.TextWrapped = true
			pin.TextTruncate = Enum.TextTruncate.AtEnd
			pin.Font = F.BOLD
			pin.TextColor3 = if isPinned then currentPal.ON_GOLD else currentPal.TEXT
			pin.BackgroundColor3 = if isPinned then currentPal.GOLD else currentPal.TRACK
			pin.Parent = row
			local pinRound = Instance.new("UICorner")
			pinRound.CornerRadius = UDim.new(0, 8)
			pinRound.Parent = pin
			local pinPad = Instance.new("UIPadding")
			pinPad.PaddingLeft = UDim.new(0, 4)
			pinPad.PaddingRight = UDim.new(0, 4)
			pinPad.Parent = pin
			local pinStroke = Instance.new("UIStroke")
			pinStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
			pinStroke.Parent = pin
			wireFocusRing(pin, pinStroke, function()
				pinStroke.Thickness = if isPinned then 2 else 1
				pinStroke.Transparency = if isPinned then 0 else 0.45
				pinStroke.Color = if isPinned
					then chromeAccentColor(currentPal.GOLD, currentPal.GOLD, currentPal.TEXT)
					else chromeAccentColor(currentPal.MUTED, currentPal.TRACK, currentPal.TEXT)
			end)
			local pinLimit = Instance.new("UITextSizeConstraint")
			pinLimit.MaxTextSize = math.max(14, UiKit.fontSize(14))
			pinLimit.MinTextSize = UiKit.MIN_BODY_TEXT
			pinLimit.Parent = pin
			pin.Activated:Connect(function()
				ShopCardHelper.disarm(confirmState)
				syncAllBuyButtons()
				Remotes.get("PinGoal"):FireServer(if isPinned then "" else item.itemId)
				task.delay(0.5, function()
					if shopFrame.Visible and currentShop == shopId then
						renderShop(shopId)
					end
				end)
			end)
		end
		local buy = Instance.new("TextButton")
		buy.Name = "Buy"
		buy.AnchorPoint = Vector2.new(1, if compact then 1 else 0.5)
		buy.Size = UDim2.fromOffset(buyW, shopMetrics.buyButtonHeight)
		buy.Position = if compact then UDim2.new(1, -8, 1, -4) else UDim2.new(1, -8, 0.5, 0)
		buy.TextScaled = true
		buy.TextWrapped = true
		buy.TextTruncate = Enum.TextTruncate.AtEnd
		buy.Font = F.BOLD
		buy.Parent = row
		local buyRound = Instance.new("UICorner")
		buyRound.CornerRadius = UDim.new(0, 8)
		buyRound.Parent = buy
		local buyPad = Instance.new("UIPadding")
		buyPad.PaddingLeft = UDim.new(0, 4)
		buyPad.PaddingRight = UDim.new(0, 4)
		buyPad.Parent = buy
		local buyStroke = Instance.new("UIStroke")
		buyStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
		buyStroke.Parent = buy
		local size = Instance.new("UITextSizeConstraint")
		size.MaxTextSize = math.max(16, UiKit.fontSize(16))
		size.MinTextSize = UiKit.MIN_BODY_TEXT
		size.Parent = buy
		local function syncBuyButton()
			local armed = ShopCardHelper.isArmed(confirmState, shopId, item.itemId)
			local btnState = ShopCardHelper.buttonState(cardState, armed)
			buy.Text = btnState.text
			buy.BackgroundColor3 = btnState.backgroundColor
			buy.TextColor3 = btnState.textColor
			buy.AutoButtonColor = btnState.autoButtonColor
			if GuiService.SelectedObject == buy then
				local pal = UiKit.PALETTE
				buyStroke.Enabled = true
				buyStroke.Thickness = 3
				buyStroke.Transparency = 0
				buyStroke.Color = chromeAccentColor(pal.GOLD, btnState.backgroundColor, pal.TEXT)
			else
				buyStroke.Enabled = btnState.borderThickness > 0 and btnState.borderColor ~= nil
				buyStroke.Thickness = btnState.borderThickness
				buyStroke.Transparency = 0
				if btnState.borderColor then
					buyStroke.Color = chromeAccentColor(
						btnState.borderColor,
						btnState.backgroundColor,
						UiKit.PALETTE.TEXT
					)
				end
			end
		end
		wireFocusRing(buy, buyStroke, syncBuyButton)
		table.insert(buySyncs, syncBuyButton)
		if cardState.locked then
			UiKit.wireFeedback(buy, "error")
		elseif cardState.canPurchase then
			buy.Activated:Connect(function()
				local res = ShopCardHelper.tapBuy(confirmState, shopId, item.itemId, cardState)
				syncAllBuyButtons()
				if res.action == "purchase" then
					Remotes.get("Purchase"):FireServer(shopId, item.itemId)
					-- Refresh after the server has had time to apply the purchase and update attributes.
					task.delay(1, function()
						if shopFrame.Visible and currentShop == shopId then
							renderShop(shopId)
						end
					end)
				end
			end)
		end
		table.insert(cardFocusRows, { order = row.LayoutOrder, btn = buy })
	end
	local summary = ShopCardHelper.summarizeVisible(#visibleCatalog, shownCount, activeShopFilter)
	shopCount.Text = summary.countText
	shopCount.Visible = summary.total > 0

	if summary.emptyText then
		local pal = UiKit.PALETTE
		local emptyCard = Instance.new("Frame")
		emptyCard.Name = "EmptyShopCard"
		emptyCard.LayoutOrder = 10
		emptyCard.Size = UDim2.new(1, -6, 0, if activeShopFilter ~= "all" then 116 else 72)
		emptyCard.AutomaticSize = Enum.AutomaticSize.Y
		emptyCard.BackgroundColor3 = pal.CARD
		emptyCard.Parent = list
		local ecCorner = Instance.new("UICorner")
		ecCorner.CornerRadius = UDim.new(0, 8)
		ecCorner.Parent = emptyCard
		local ecStroke = Instance.new("UIStroke")
		ecStroke.Thickness = 1
		ecStroke.Color = chromeAccentColor(pal.GOLD, pal.CARD, pal.TEXT)
		ecStroke.Transparency = 0.35
		ecStroke.Parent = emptyCard
		local ecLabel = Instance.new("TextLabel")
		ecLabel.Position = UDim2.fromOffset(12, 10)
		ecLabel.Size = UDim2.new(1, -24, 0, 44)
		ecLabel.BackgroundTransparency = 1
		ecLabel.TextWrapped = true
		ecLabel.TextTruncate = Enum.TextTruncate.AtEnd
		ecLabel.TextScaled = true
		ecLabel.TextXAlignment = Enum.TextXAlignment.Left
		ecLabel.Font = F.BODY
		ecLabel.TextColor3 = pal.TEXT
		ecLabel.Text = summary.emptyText
		ecLabel.Parent = emptyCard
		local ecLimit = Instance.new("UITextSizeConstraint")
		ecLimit.MaxTextSize = 15
		ecLimit.MinTextSize = UiKit.MIN_BODY_TEXT
		ecLimit.Parent = ecLabel
		if shopMetrics.textScale > 1 then
			ecLimit.MaxTextSize = math.max(15, UiKit.fontSize(15))
			ecLabel.Size = UDim2.new(1, -24, 0, math.floor(48 * shopMetrics.textScale + 0.5))
			emptyCard.Size = UDim2.new(
				1,
				-6,
				0,
				math.floor(
					(if activeShopFilter ~= "all" then 128 else 80) * shopMetrics.textScale + 0.5
				)
			)
		end

		if activeShopFilter ~= "all" then
			local resetBtn = Instance.new("TextButton")
			resetBtn.Name = "ResetFilter"
			resetBtn.AnchorPoint = Vector2.new(0, 1)
			resetBtn.Position = UDim2.new(0, 12, 1, -10)
			resetBtn.Size = UDim2.fromOffset(120, 44)
			resetBtn.BackgroundColor3 = pal.GOLD
			resetBtn.TextColor3 = pal.ON_GOLD
			resetBtn.Font = F.BOLD
			resetBtn.TextScaled = true
			resetBtn.TextWrapped = true
			resetBtn.TextTruncate = Enum.TextTruncate.AtEnd
			resetBtn.Text = Strings.t("SHOP_FILTER_RESET")
			resetBtn.Parent = emptyCard
			local rc = Instance.new("UICorner")
			rc.CornerRadius = UDim.new(0, 8)
			rc.Parent = resetBtn
			local resetStroke = Instance.new("UIStroke")
			resetStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
			resetStroke.Parent = resetBtn
			wireFocusRing(resetBtn, resetStroke, function()
				local current = UiKit.PALETTE
				resetStroke.Thickness = 1.5
				resetStroke.Transparency = 0.25
				resetStroke.Color = chromeAccentColor(current.ON_GOLD, current.GOLD, current.INK)
			end)
			local rLimit = Instance.new("UITextSizeConstraint")
			rLimit.MaxTextSize = 14
			rLimit.MinTextSize = UiKit.MIN_BODY_TEXT
			rLimit.Parent = resetBtn
			if shopMetrics.textScale > 1 then
				rLimit.MaxTextSize = math.max(14, UiKit.fontSize(14))
				resetBtn.Size = UDim2.fromOffset(
					math.max(shopMetrics.resetButtonWidth, UiKit.fontSize(110)),
					shopMetrics.resetButtonHeight
				)
			end
			UiKit.wireFeedback(resetBtn, "click")
			resetBtn.Activated:Connect(function()
				activeShopFilter = "all"
				renderShop(shopId)
			end)
			resetEmptyBtn = resetBtn
		end
	end

	-- Wire D-pad NextSelection* cleanly across closeButton, filter chips, and sorted shop rows / reset CTA.
	table.sort(cardFocusRows, function(a, b)
		return a.order < b.order
	end)
	local firstBodyBtn: TextButton? = if #cardFocusRows > 0
		then cardFocusRows[1].btn
		else resetEmptyBtn
	for idx, chip in chipButtons do
		chip.NextSelectionUp = closeButton
		chip.NextSelectionDown = firstBodyBtn or chip
		chip.NextSelectionLeft = if idx > 1 then chipButtons[idx - 1] else chip
		chip.NextSelectionRight = if idx < #chipButtons then chipButtons[idx + 1] else closeButton
	end
	closeButton.NextSelectionUp = closeButton
	closeButton.NextSelectionDown = activeChipBtn or chipButtons[1] or firstBodyBtn or closeButton
	closeButton.NextSelectionLeft = if #chipButtons > 0
		then chipButtons[#chipButtons]
		else closeButton
	closeButton.NextSelectionRight = closeButton
	for idx, entry in cardFocusRows do
		local b = entry.btn
		b.NextSelectionUp = if idx > 1
			then cardFocusRows[idx - 1].btn
			else (activeChipBtn or chipButtons[1] or closeButton)
		b.NextSelectionDown = if idx < #cardFocusRows then cardFocusRows[idx + 1].btn else b
		b.NextSelectionRight = b
	end
	if resetEmptyBtn then
		resetEmptyBtn.NextSelectionUp = activeChipBtn or chipButtons[1] or closeButton
		resetEmptyBtn.NextSelectionDown = resetEmptyBtn
		resetEmptyBtn.NextSelectionLeft = resetEmptyBtn
		resetEmptyBtn.NextSelectionRight = resetEmptyBtn
	end

	-- This week's counter gossip, last in the list (display only; destroyed with the other rows on the next render).
	local rumor = require(Config:WaitForChild("Rumors")).forShop(shopId, os.time())
	if rumor then
		local rumorPal = UiKit.PALETTE
		local rumorRow = Instance.new("Frame")
		rumorRow.Name = "RumorRow"
		rumorRow.LayoutOrder = 100000
		rumorRow.Size = UDim2.new(1, -8, 0, math.max(40, sy(40)))
		rumorRow.AutomaticSize = Enum.AutomaticSize.Y
		rumorRow.BackgroundTransparency = 1
		rumorRow.Parent = list
		local rumorText = Instance.new("TextLabel")
		rumorText.Size = UDim2.new(1, 0, 0, math.max(36, sy(36)))
		rumorText.AutomaticSize = Enum.AutomaticSize.Y
		rumorText.BackgroundTransparency = 1
		rumorText.TextWrapped = true
		rumorText.TextXAlignment = Enum.TextXAlignment.Left
		rumorText.Font = Enum.Font.GothamMedium
		rumorText.TextColor3 = rumorPal.MUTED
		rumorText.TextSize = math.max(UiKit.MIN_BODY_TEXT, UiKit.fontSize(14))
		rumorText.Text = "\u{201C}" .. rumor .. "\u{201D}"
		rumorText.Parent = rumorRow
	end
end
local function openShop(shopId: string)
	if not Shops[shopId] then
		return
	end
	ShopCardHelper.disarm(confirmState)
	activeShopFilter = "all"
	currentShop = shopId
	renderShop(shopId)
	shopFrame.Visible = true
	if not Motion.isReduced(player) then
		shopScale.Scale = 0.96
		Motion.tween(
			shopScale,
			TweenInfo.new(0.16, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
			{ Scale = 1 },
			{ player = player }
		)
	else
		shopScale.Scale = 1
	end
end

Remotes.get("OpenShop").OnClientEvent:Connect(function(shopId: unknown)
	if typeof(shopId) == "string" then
		openShop(shopId)
	end
end)

local function applyShopPalette()
	local pal = UiKit.PALETTE
	shopFrame.BackgroundColor3 = pal.INK
	shopStroke.Color = pal.GOLD
	title.TextColor3 = pal.GOLD
	shopCount.BackgroundColor3 = pal.CARD
	shopCount.TextColor3 = pal.MUTED
	closeButton.BackgroundColor3 = pal.RED
	closeButton.TextColor3 = pal.TEXT
	if GuiService.SelectedObject == closeButton then
		shopCloseStroke.Thickness = 3
		shopCloseStroke.Transparency = 0
		shopCloseStroke.Color = chromeAccentColor(pal.GOLD, pal.RED, pal.TEXT)
	else
		syncShopCloseStroke()
	end
	if shopFrame.Visible and currentShop then
		renderShop(currentShop)
	end
end

UiKit.onPaletteChanged(applyShopPalette)

-- HUD: carry / truck weight + animated cash & XP/Tier bar -------------------------------------
local hud = Instance.new("Frame")
hud.Name = "CarryHud" -- YardPrompts hides it on phones while the office prompts are up
hud.ZIndex = 0 -- open panels (shop, contracts) draw over it
hud.AnchorPoint = Vector2.new(0.5, 1)
hud.Position = UDim2.new(0.5, 0, 1, -8)
hud.Size = UDim2.fromOffset(580, 64)
hud.Parent = gui
local HudBar = require(script:WaitForChild("HudBar"))
local refreshHud = HudBar.build(hud)
local hudCompact = UserInputService.TouchEnabled and Workspace.CurrentCamera.ViewportSize.Y < 500
local lastHudState: {
	money: number?,
	carry: { used: number, limit: number, note: string? },
	truck: { used: number, limit: number, note: string? }?,
	extra: string,
	totalEarned: number?,
	compact: boolean?,
}? =
	nil

local hudToggle = Instance.new("TextButton")
hudToggle.Name = "HudToggle"
hudToggle.AnchorPoint = Vector2.new(0, 1)
hudToggle.Size = UDim2.fromOffset(112, 44)
hudToggle.BackgroundColor3 = UiKit.PALETTE.CARD
hudToggle.TextColor3 = UiKit.PALETTE.TEXT
hudToggle.Font = F.BOLD
hudToggle.TextScaled = true
hudToggle.TextWrapped = true
hudToggle.Text = if hudCompact then Strings.t("HUD_COMPACT_BTN") else Strings.t("HUD_LARGE_BTN")
hudToggle.ZIndex = 1
hudToggle.Parent = gui
do
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 8)
	corner.Parent = hudToggle
	local hudEdge = Instance.new("UIStroke")
	hudEdge.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	hudEdge.Color = UiKit.PALETTE.GOLD
	hudEdge.Transparency = 0.45
	hudEdge.Thickness = 1.5
	hudEdge.Parent = hudToggle
	local pad = Instance.new("UIPadding")
	pad.PaddingLeft = UDim.new(0, 6)
	pad.PaddingRight = UDim.new(0, 6)
	pad.Parent = hudToggle
	local limit = Instance.new("UITextSizeConstraint")
	limit.MaxTextSize = 14
	limit.MinTextSize = UiKit.MIN_BODY_TEXT
	limit.Parent = hudToggle
	UiKit.onPaletteChanged(function()
		local pal = UiKit.PALETTE
		hudToggle.BackgroundColor3 = pal.CARD
		hudToggle.TextColor3 = pal.TEXT
		hudEdge.Color = pal.GOLD
	end)
end
hud:GetPropertyChangedSignal("Visible"):Connect(function()
	hudToggle.Visible = hud.Visible
end)

task.spawn(function()
	local joined = os.clock()
	while true do
		local carry = player:GetAttribute("CarryWeight") or 0
		local limit = player:GetAttribute("CarryLimit") or 0
		-- The player list is hidden on phones, so money is shown here too.
		local stats = player:FindFirstChild("leaderstats")
		local money = stats and stats:FindFirstChild("Money")
		-- Any of the player's vehicles (StarterPickup_, HeavyPickup_, Offroad4x4_ ...) has CargoCapacity.
		local truck: Instance? = nil
		local suffix = "_" .. player.Name
		for _, child in Workspace:GetChildren() do
			if
				child:IsA("Model")
				and child.Name:sub(-#suffix) == suffix
				and child:GetAttribute("CargoCapacity") ~= nil
			then
				truck = child
				break
			end
		end
		local notes: { string } = {}
		local load = nil
		if truck then
			load = {
				used = (truck:GetAttribute("CargoWeight") or 0) :: number,
				limit = (truck:GetAttribute("CargoCapacity") or 0) :: number,
				-- "in reach": selling and jobs can use the load from here
				note = if player:GetAttribute("TruckInReach") == true then " in reach" else nil,
			}
			if truck:GetAttribute("InMud") == true then
				table.insert(notes, "MUD")
			end
		end
		local weather = Workspace:GetAttribute("Weather")
		if typeof(weather) == "string" and weather ~= "Clear" then
			table.insert(notes, string.upper(weather))
		end
		if Workspace:GetAttribute("ScrapRush") == true then
			local left = (Workspace:GetAttribute("ScrapRushEndsAt") or 0) - os.time()
			table.insert(
				notes,
				string.format("RUSH %d:%02d", math.max(0, left) // 60, math.max(0, left) % 60)
			)
		end
		local ping = player:GetAttribute("DetectorPing")
		if typeof(ping) == "string" and ping ~= "" then
			table.insert(notes, "Detector: " .. ping)
		end
		-- The server sets the limit once the save is in. Until then "$0" would look like lost money.
		local loading = player:GetAttribute("CarryLimit") == nil
		if loading then
			table.insert(
				notes,
				1,
				if os.clock() - joined < 10
					then "Loading your save..."
					else "Still trying to load your save..."
			)
		end
		local earnedAttr = player:GetAttribute("TotalEarned")
		local totalEarned = if typeof(earnedAttr) == "number" then earnedAttr else 0
		lastHudState = {
			money = if not loading and money and money:IsA("IntValue") then money.Value else nil,
			carry = { used = carry :: number, limit = limit :: number },
			truck = load,
			extra = table.concat(notes, "  |  "),
			totalEarned = if not loading then totalEarned else nil,
			compact = hudCompact,
		}
		refreshHud(lastHudState :: any)
		task.wait(0.4)
	end
end)

-- Objective line (top, under the toast) ------------------------------------------------------------
local objective = Instance.new("TextLabel")
objective.Name = "ObjectiveLine"
objective.AnchorPoint = Vector2.new(0.5, 0)
objective.Position = UDim2.new(0.5, 0, 0, 62)
objective.Size = UDim2.new(0.6, 0, 0, 30)
objective.BackgroundColor3 = UiKit.PALETTE.INK
objective.BackgroundTransparency = 0.05 -- nearly solid: shop signs behind it must not read through
objective.TextColor3 = UiKit.PALETTE.TEXT
objective.TextScaled = true
objective.Font = F.BODY
objective.Visible = false
objective.ZIndex = 0 -- open panels (shop, codex, contracts) draw over it, like the HUD bar
objective.Parent = gui
local objectiveCorner = Instance.new("UICorner")
objectiveCorner.CornerRadius = UDim.new(0, 8)
objectiveCorner.Parent = objective
do
	-- On a wide screen 60 percent is a huge bar over the shop row: cap it.
	local cap = Instance.new("UISizeConstraint")
	cap.MaxSize = Vector2.new(560, 34)
	cap.Parent = objective
end
local objectiveEdge = Instance.new("UIStroke")
do
	-- Gold edge, as on the welcome card: this line is the thing to follow.
	objectiveEdge.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	objectiveEdge.Color = UiKit.PALETTE.GOLD
	objectiveEdge.Thickness = 2
	objectiveEdge.Parent = objective
	local air = Instance.new("UIPadding")
	air.PaddingTop = UDim.new(0, 3)
	air.PaddingBottom = UDim.new(0, 3)
	air.PaddingLeft = UDim.new(0, 12)
	air.PaddingRight = UDim.new(0, 12)
	air.Parent = objective
end
local function applyObjectivePalette()
	local pal = UiKit.PALETTE
	objective.BackgroundColor3 = pal.INK
	objective.TextColor3 = pal.TEXT
	objectiveEdge.Color = pal.GOLD
end
applyObjectivePalette()
UiKit.onPaletteChanged(applyObjectivePalette)

-- Counted goals show how far along they are, so "save $400" is not a guess.
local goalText = ""
local goalId = ""
local upgrade: { price: number, needEarned: number? }? = nil
-- Goals that are a purchase: what to save for.
local SAVING: { [string]: { shop: string, item: string } } = {
	buy_machine = { shop = "IronworksEquipment", item = "SortingConveyor" },
	buy_trailer = { shop = "CountyTrailerSales", item = "UtilityTrailer" },
	buy_press = { shop = "IronworksEquipment", item = "MetalPress" },
}
local function goalProgress(): string
	local saving = SAVING[goalId]
	if goalId == "upgrade" and upgrade then
		local earned = player:GetAttribute("TotalEarned")
		local made = if typeof(earned) == "number" then earned else 0
		local rate = player:GetAttribute("IncomePerMin")
		local perMinute = if typeof(rate) == "number" then rate else nil
		if upgrade.needEarned then
			local eta = IncomeRate.describe(upgrade.needEarned - made, perMinute)
			return string.format(
				"  [earn %s / %s to unlock%s]",
				formatMoney(made),
				formatMoney(upgrade.needEarned),
				if eta then ", " .. eta else ""
			)
		end
		local stats = player:FindFirstChild("leaderstats")
		local money = stats and stats:FindFirstChild("Money")
		if money and money:IsA("IntValue") then
			if money.Value >= upgrade.price then
				return "  [you can afford it!]"
			end
			local eta = IncomeRate.describe(upgrade.price - money.Value, perMinute)
			return string.format(
				"  [%s / %s%s]",
				formatMoney(money.Value),
				formatMoney(upgrade.price),
				if eta then ", " .. eta else ""
			)
		end
	elseif saving then
		local stats = player:FindFirstChild("leaderstats")
		local money = stats and stats:FindFirstChild("Money")
		for _, item in Shops[saving.shop].items do
			if item.itemId == saving.item and money and money:IsA("IntValue") then
				if money.Value >= item.price then
					return "  [you can afford it!]"
				end
				return string.format(
					"  [%s / %s]",
					formatMoney(money.Value),
					formatMoney(item.price)
				)
			end
		end
	elseif goalId == "process" then
		local scrap = player:GetAttribute("Inv_MixedScrap")
		local have = if typeof(scrap) == "number" then scrap else 0
		if have >= 10 then
			local touch = UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled
			return if touch
				then "  [hold the button at your machine]"
				else "  [hold E at your machine]"
		end
		return string.format("  [scrap %d / 10]", have)
	elseif goalId == "reach_tier1" then
		local earned = player:GetAttribute("TotalEarned")
		return string.format(
			"  [%s / $1,500]",
			formatMoney(if typeof(earned) == "number" then earned else 0)
		)
	end
	return ""
end
task.spawn(function()
	while true do
		if objective.Visible then
			objective.Text = goalText .. goalProgress()
		end
		task.wait(0.5)
	end
end)

Remotes.get("Objective").OnClientEvent:Connect(function(state: unknown)
	if typeof(state) ~= "table" then
		return
	end
	local s = state :: any
	if typeof(s.upgrade) == "table" then
		local up = s.upgrade
		upgrade = { price = up.price, needEarned = up.needEarned }
		goalId = "upgrade"
		goalText = if up.needEarned
			then string.format(
				"%s: reach a higher tier to unlock the %s",
				if up.pinned then "Pinned" else "Next",
				up.name
			)
			else string.format(
				"%s: %s at %s",
				if up.pinned then "Pinned goal" else "Next upgrade",
				up.name,
				up.shopName
			)
		objective.Text = goalText .. goalProgress()
		objective.Visible = true
		player:SetAttribute("GoalIndex", nil)
	elseif typeof(s.text) == "string" then
		local goal: string = s.text
		-- A phone has no E key and no mouse: say what the finger does.
		if UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled then
			goal = (goal:gsub("Hold E on", "Hold the button on"))
			goal = (goal:gsub("click the ground", "tap the ground"))
		end
		goalText = string.format("Goal %d/%d: %s", s.index, s.total, goal)
		goalId = if Objectives[s.index] then Objectives[s.index].id else ""
		objective.Text = goalText .. goalProgress()
		objective.Visible = true
		player:SetAttribute("GoalIndex", s.index) -- read by Starter (welcome card); local only
	else
		objective.Visible = false
		player:SetAttribute("GoalIndex", nil)
	end
end)

-- Yard: panel + grid placement ----------------------------------------------------------------
local unplaced: { [string]: number } = {}
local placing: { machineId: string, rot: number, w: number, d: number, cx: number, cz: number }? =
	nil
local ghost: Part? = nil

local yardButton = Instance.new("TextButton")
yardButton.Name = "YardButton"
yardButton.AnchorPoint = Vector2.new(0, 1)
yardButton.Position = UDim2.new(0, 10, 1, -10)
yardButton.Size = UDim2.fromOffset(110, 48)
yardButton.BackgroundColor3 = UiKit.PALETTE.GREEN
yardButton.Text = Strings.t("YARD_BUTTON")
yardButton.TextColor3 = UiKit.PALETTE.TEXT
yardButton.TextScaled = true
yardButton.Font = F.BOLD
yardButton.Parent = gui
local ybCorner = Instance.new("UICorner")
ybCorner.CornerRadius = UDim.new(0, 8)
ybCorner.Parent = yardButton
do
	local ybLimit = Instance.new("UITextSizeConstraint")
	ybLimit.MaxTextSize = 18
	ybLimit.MinTextSize = UiKit.MIN_BODY_TEXT
	ybLimit.Parent = yardButton
end
UiKit.wireFeedback(yardButton, "click")

local yardPanel = Instance.new("Frame")
yardPanel.Name = "YardPanel"
yardPanel.AnchorPoint = Vector2.new(0, 1)
yardPanel.Position = UDim2.new(0, 10, 1, -64)
yardPanel.Size = UDim2.fromOffset(300, 220)
yardPanel.BackgroundColor3 = UiKit.PALETTE.INK
yardPanel.Visible = false
yardPanel.Parent = gui
local yardStroke = panelLook(yardPanel)
local ypCorner = Instance.new("UICorner")
ypCorner.CornerRadius = UDim.new(0, 10)
ypCorner.Parent = yardPanel
local yardList = Instance.new("ScrollingFrame")
yardList.Position = UDim2.fromOffset(8, 52)
yardList.Size = UDim2.new(1, -16, 1, -60)
local yardTitle = Instance.new("TextLabel")
local yardClose = Instance.new("TextButton")
local yardCloseStroke = Instance.new("UIStroke")
local function syncYardCloseStroke()
	local pal = UiKit.PALETTE
	yardCloseStroke.Thickness = 1.5
	yardCloseStroke.Transparency = 0.35
	yardCloseStroke.Color = chromeAccentColor(pal.MUTED, pal.RED, pal.TEXT)
end
do
	yardTitle.Name = "YardTitle"
	yardTitle.Position = UDim2.fromOffset(12, 6)
	yardTitle.Size = UDim2.new(1, -64, 0, math.max(36, UiKit.fontSize(20) + 10))
	yardTitle.BackgroundTransparency = 1
	yardTitle.TextXAlignment = Enum.TextXAlignment.Left
	yardTitle.TextWrapped = true
	yardTitle.TextTruncate = Enum.TextTruncate.AtEnd
	yardTitle.TextColor3 = UiKit.PALETTE.GOLD
	yardTitle.Font = F.BOLD
	yardTitle.TextScaled = true
	yardTitle.Text = Strings.t("YARD_TITLE")
	yardTitle.Parent = yardPanel
	local ytLimit = Instance.new("UITextSizeConstraint")
	ytLimit.MaxTextSize = 20
	ytLimit.MinTextSize = UiKit.MIN_BODY_TEXT
	ytLimit.Parent = yardTitle
	yardClose.Name = "Close"
	yardClose.Size = UDim2.fromOffset(44, 44)
	yardClose.Position = UDim2.new(1, -50, 0, 4)
	yardClose.BackgroundColor3 = UiKit.PALETTE.RED
	yardClose.Text = Strings.t("CLOSE")
	yardClose.TextColor3 = UiKit.PALETTE.TEXT
	yardClose.TextScaled = true
	yardClose.TextTruncate = Enum.TextTruncate.AtEnd
	yardClose.Font = F.BOLD
	yardClose.Parent = yardPanel
	local closeRound = Instance.new("UICorner")
	closeRound.CornerRadius = UDim.new(0, 8)
	closeRound.Parent = yardClose
	local closeLimit = Instance.new("UITextSizeConstraint")
	closeLimit.MaxTextSize = 22
	closeLimit.MinTextSize = UiKit.MIN_BODY_TEXT
	closeLimit.Parent = yardClose
	yardCloseStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	yardCloseStroke.Parent = yardClose
	wireFocusRing(yardClose, yardCloseStroke, syncYardCloseStroke)
	UiKit.wireFeedback(yardClose, "click")
	yardClose.Activated:Connect(function()
		yardPanel.Visible = false
	end)
end
yardList.BackgroundTransparency = 1
yardList.ScrollBarThickness = 6
yardList.AutomaticCanvasSize = Enum.AutomaticSize.Y
yardList.CanvasSize = UDim2.new()
yardList.Parent = yardPanel
local yardLayout = Instance.new("UIListLayout")
yardLayout.Padding = UDim.new(0, 6)
yardLayout.Parent = yardList
local yardListPad = Instance.new("UIPadding")
yardListPad.PaddingBottom = UDim.new(0, 12)
yardListPad.Parent = yardList

-- Rotate / cancel bar (touch friendly) shown while placing.
local placeBar = Instance.new("Frame")
placeBar.AnchorPoint = Vector2.new(0.5, 1)
placeBar.Position = UDim2.new(0.5, 0, 1, -48)
placeBar.Size = UDim2.fromOffset(320, 52)
placeBar.BackgroundTransparency = 1
placeBar.Visible = false
placeBar.Parent = gui
-- Placement input (planner Q28): where a tap put the ghost; nil means screen centre.
local touchPoint: Vector2? = nil
local placeHint = Instance.new("TextLabel")
placeHint.Size = UDim2.new(1, 0, 0, 20)
placeHint.Position = UDim2.fromOffset(0, -22)
placeHint.BackgroundTransparency = 1
placeHint.TextColor3 = UiKit.PALETTE.TEXT
placeHint.TextStrokeTransparency = 0.5
placeHint.TextScaled = true
placeHint.TextWrapped = true
placeHint.TextTruncate = Enum.TextTruncate.AtEnd
placeHint.Font = F.BODY
placeHint.Text = Strings.t("YARD_PLACE_MOUSE")
placeHint.Parent = placeBar
do
	local phLimit = Instance.new("UITextSizeConstraint")
	phLimit.MaxTextSize = 16
	phLimit.MinTextSize = UiKit.MIN_BODY_TEXT
	phLimit.Parent = placeHint
end

local barButtonStrokes: { { button: TextButton, stroke: UIStroke } } = {}
local function barButton(text: string, x: number, color: Color3): TextButton
	local b = Instance.new("TextButton")
	b.Size = UDim2.fromOffset(100, 48)
	b.Position = UDim2.fromOffset(x, 0)
	b.BackgroundColor3 = color
	b.Text = text
	b.TextColor3 = UiKit.PALETTE.TEXT
	b.TextScaled = true
	b.TextWrapped = true
	b.TextTruncate = Enum.TextTruncate.AtEnd
	b.Font = F.BOLD
	b.Parent = placeBar
	local bc = Instance.new("UICorner")
	bc.CornerRadius = UDim.new(0, 8)
	bc.Parent = b
	local bp = Instance.new("UIPadding")
	bp.PaddingLeft = UDim.new(0, 4)
	bp.PaddingRight = UDim.new(0, 4)
	bp.Parent = b
	local bStroke = Instance.new("UIStroke")
	bStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	bStroke.Parent = b
	wireFocusRing(b, bStroke, function()
		local pal = UiKit.PALETTE
		bStroke.Thickness = 1.5
		bStroke.Transparency = 0.35
		bStroke.Color = chromeAccentColor(pal.MUTED, b.BackgroundColor3, pal.TEXT)
	end)
	table.insert(barButtonStrokes, { button = b, stroke = bStroke })
	local bl = Instance.new("UITextSizeConstraint")
	bl.MaxTextSize = 16
	bl.MinTextSize = UiKit.MIN_BODY_TEXT
	bl.Parent = b
	UiKit.wireFeedback(b, "click")
	return b
end
local rotateButton = barButton(Strings.t("YARD_ROTATE_BTN"), 0, UiKit.PALETTE.BLUE)
local cancelButton = barButton(Strings.t("CANCEL"), 220, UiKit.PALETTE.RED)
local confirmButton = barButton(Strings.t("YARD_PLACE_BTN"), 110, UiKit.PALETTE.GREEN)

local function myPlot(): Model?
	local plot = Workspace:FindFirstChild("Yard_" .. player.UserId)
	return if plot and plot:IsA("Model") then plot else nil
end

local function inputMode(): string
	local last = UserInputService:GetLastInputType()
	if last == Enum.UserInputType.Touch then
		return "touch"
	elseif string.sub(last.Name, 1, 7) == "Gamepad" then
		return "gamepad"
	end
	return "mouse"
end

local function stopPlacing()
	ContextActionService:UnbindAction("MotorPlacement")
	ProximityPromptService.Enabled = true
	player:SetAttribute("PlacingMachine", false)
	placing = nil
	placeBar.Visible = false
	if ghost then
		ghost:Destroy()
		ghost = nil
	end
end

local function rotatePlacing()
	local p = placing
	if not p then
		return
	end
	local def = Machines[p.machineId]
	p.rot = (p.rot + 1) % 4
	p.w, p.d = Yard.footprint(def.footprint, p.rot)
end

local function confirmPlacing()
	local p = placing
	local plot = myPlot()
	-- A red ghost stays put so the player can move it instead of losing placement mode.
	if not p or not plot or not ghost or ghost:GetAttribute("Valid") ~= true then
		return
	end
	Remotes.get("PlaceMachine"):FireServer(p.machineId, p.cx, p.cz, p.rot)
	stopPlacing()
end
confirmButton.Activated:Connect(confirmPlacing)

-- Called when placement starts. On a controller A, B and R1 belong to placement until it ends, and prompts are hidden so
-- a nearby machine cannot take the same button (or a stray tap).
local function beginPlacing()
	touchPoint = nil
	player:SetAttribute("PlacingMachine", true)
	ProximityPromptService.Enabled = false
	GuiService.SelectedObject = nil
	ContextActionService:BindActionAtPriority(
		"MotorPlacement",
		function(_name: string, state: Enum.UserInputState, input: InputObject)
			if state == Enum.UserInputState.Begin then
				if input.KeyCode == Enum.KeyCode.ButtonA then
					confirmPlacing()
				elseif input.KeyCode == Enum.KeyCode.ButtonB then
					stopPlacing()
				elseif input.KeyCode == Enum.KeyCode.ButtonR1 then
					rotatePlacing()
				end
			end
			return Enum.ContextActionResult.Sink
		end,
		false,
		3000,
		Enum.KeyCode.ButtonA,
		Enum.KeyCode.ButtonB,
		Enum.KeyCode.ButtonR1
	)
end

local function refreshYardList()
	local pal = UiKit.PALETTE
	for _, child in yardList:GetChildren() do
		if child:IsA("Frame") or child:IsA("TextLabel") then
			child:Destroy()
		end
	end
	local placeButtons: { TextButton } = {}
	local any = false
	local tScale = UiKit.textScale()
	local placeW = math.max(92, UiKit.fontSize(70))
	local placeH = math.max(44, math.floor(44 * tScale + 0.5))
	local yardRowH = math.max(52, placeH + 10, UiKit.fontSize(34) + 16)
	for machineId, count in unplaced do
		any = true
		local def = Machines[machineId]
		local row = Instance.new("Frame")
		row.Size = UDim2.new(1, -6, 0, yardRowH)
		row.BackgroundColor3 = pal.CARD
		row.Parent = yardList
		local rowCorner = Instance.new("UICorner")
		rowCorner.CornerRadius = UDim.new(0, 8)
		rowCorner.Parent = row
		local rowStroke = Instance.new("UIStroke")
		rowStroke.Thickness = 1
		rowStroke.Transparency = 0.6
		rowStroke.Color = chromeAccentColor(pal.MUTED, pal.CARD, pal.TEXT)
		rowStroke.Parent = row
		local name = Instance.new("TextLabel")
		name.Size = UDim2.new(1, -(placeW + 18), 1, 0)
		name.Position = UDim2.fromOffset(8, 0)
		name.BackgroundTransparency = 1
		name.TextXAlignment = Enum.TextXAlignment.Left
		name.TextWrapped = true
		name.TextTruncate = Enum.TextTruncate.AtEnd
		name.TextColor3 = pal.TEXT
		name.TextScaled = true
		name.Font = F.BOLD
		local limit = Instance.new("UITextSizeConstraint")
		limit.MaxTextSize = math.max(17, UiKit.fontSize(17))
		limit.MinTextSize = UiKit.MIN_BODY_TEXT
		limit.Parent = name
		name.Text = string.format("%s x%d", def and def.displayName or machineId, count)
		name.Parent = row
		local place = Instance.new("TextButton")
		place.AnchorPoint = Vector2.new(0, 0.5)
		place.Size = UDim2.fromOffset(placeW, placeH)
		place.Position = UDim2.new(1, -(placeW + 6), 0.5, 0)
		place.BackgroundColor3 = pal.GREEN
		place.Text = Strings.t("YARD_PLACE_BTN")
		place.TextColor3 = pal.TEXT
		place.TextScaled = true
		place.TextWrapped = true
		place.TextTruncate = Enum.TextTruncate.AtEnd
		place.Font = F.BOLD
		place.Parent = row
		local pCorner = Instance.new("UICorner")
		pCorner.CornerRadius = UDim.new(0, 8)
		pCorner.Parent = place
		local pPad = Instance.new("UIPadding")
		pPad.PaddingLeft = UDim.new(0, 4)
		pPad.PaddingRight = UDim.new(0, 4)
		pPad.Parent = place
		local placeStroke = Instance.new("UIStroke")
		placeStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
		placeStroke.Parent = place
		wireFocusRing(place, placeStroke, function()
			placeStroke.Thickness = 1.5
			placeStroke.Transparency = 0.25
			placeStroke.Color = chromeAccentColor(pal.SUCCESS_TEXT, pal.GREEN, pal.GOLD)
		end)
		local pLimit = Instance.new("UITextSizeConstraint")
		pLimit.MaxTextSize = math.max(16, UiKit.fontSize(16))
		pLimit.MinTextSize = UiKit.MIN_BODY_TEXT
		pLimit.Parent = place
		UiKit.wireFeedback(place, "click")
		place.Activated:Connect(function()
			if not def or not myPlot() then
				return
			end
			stopPlacing()
			local w, d = Yard.footprint(def.footprint, 0)
			placing = { machineId = machineId, rot = 0, w = w, d = d, cx = 0, cz = 0 }
			local nextGhost = Instance.new("Part")
			nextGhost.Name = "PlacementGhost"
			nextGhost.Anchored = true
			nextGhost.CanCollide = false
			nextGhost.CanQuery = false
			nextGhost.Transparency = 0.5
			nextGhost.Material = Enum.Material.Neon
			nextGhost.Parent = Workspace
			ghost = nextGhost
			yardPanel.Visible = false
			placeBar.Visible = true
			beginPlacing()
		end)
		table.insert(placeButtons, place)
	end
	if not any then
		local empty = Instance.new("TextLabel")
		empty.Size = UDim2.new(1, -6, 0, math.max(60, math.floor(64 * tScale + 0.5)))
		empty.AutomaticSize = Enum.AutomaticSize.Y
		empty.BackgroundTransparency = 1
		empty.TextColor3 = pal.MUTED
		empty.TextWrapped = true
		empty.TextScaled = true
		empty.Font = F.BODY
		empty.Text = Strings.t("YARD_EMPTY")
		empty.Parent = yardList
		local emptyLimit = Instance.new("UITextSizeConstraint")
		emptyLimit.MaxTextSize = math.max(15, UiKit.fontSize(15))
		emptyLimit.MinTextSize = UiKit.MIN_BODY_TEXT
		emptyLimit.Parent = empty
	end
	yardClose.NextSelectionUp = yardClose
	yardClose.NextSelectionRight = yardClose
	yardClose.NextSelectionLeft = placeButtons[1] or yardClose
	yardClose.NextSelectionDown = placeButtons[1] or yardClose
	for idx, pBtn in placeButtons do
		pBtn.NextSelectionUp = if idx > 1 then placeButtons[idx - 1] else yardClose
		pBtn.NextSelectionDown = if idx < #placeButtons then placeButtons[idx + 1] else pBtn
		pBtn.NextSelectionLeft = yardClose
		pBtn.NextSelectionRight = pBtn
	end
end

Remotes.get("YardState").OnClientEvent:Connect(function(state: unknown)
	if typeof(state) == "table" and typeof((state :: any).unplaced) == "table" then
		unplaced = (state :: any).unplaced
		refreshYardList()
	end
end)

-- Goal "place your machine": the Yard button breathes until the panel is open.
local yardPulse = Instance.new("UIStroke")
yardPulse.Name = "GoalPulse"
yardPulse.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
yardPulse.Color = UiKit.PALETTE.GOLD
yardPulse.Thickness = 4
yardPulse.Enabled = false
yardPulse.Parent = yardButton

local function applyYardPalette()
	local pal = UiKit.PALETTE
	yardButton.BackgroundColor3 = pal.GREEN
	yardButton.TextColor3 = pal.TEXT
	yardPanel.BackgroundColor3 = pal.INK
	yardStroke.Color = pal.GOLD
	yardTitle.TextColor3 = pal.GOLD
	yardClose.BackgroundColor3 = pal.RED
	yardClose.TextColor3 = pal.TEXT
	if GuiService.SelectedObject == yardClose then
		yardCloseStroke.Thickness = 3
		yardCloseStroke.Transparency = 0
		yardCloseStroke.Color = chromeAccentColor(pal.GOLD, pal.RED, pal.TEXT)
	else
		syncYardCloseStroke()
	end
	yardPulse.Color = pal.GOLD
	rotateButton.BackgroundColor3 = pal.BLUE
	rotateButton.TextColor3 = pal.TEXT
	cancelButton.BackgroundColor3 = pal.RED
	cancelButton.TextColor3 = pal.TEXT
	confirmButton.BackgroundColor3 = pal.GREEN
	confirmButton.TextColor3 = pal.TEXT
	for _, entry in barButtonStrokes do
		if GuiService.SelectedObject == entry.button then
			entry.stroke.Thickness = 3
			entry.stroke.Transparency = 0
			entry.stroke.Color =
				chromeAccentColor(pal.GOLD, entry.button.BackgroundColor3, pal.TEXT)
		else
			entry.stroke.Thickness = 1.5
			entry.stroke.Transparency = 0.35
			entry.stroke.Color =
				chromeAccentColor(pal.MUTED, entry.button.BackgroundColor3, pal.TEXT)
		end
	end
	refreshYardList()
end
UiKit.onPaletteChanged(applyYardPalette)
RunService.RenderStepped:Connect(function()
	local index = player:GetAttribute("GoalIndex")
	local def = if typeof(index) == "number" then Objectives[index] else nil
	yardPulse.Enabled = def ~= nil
		and def.id == "place_machine"
		and not yardPanel.Visible
		and not placing
	if yardPulse.Enabled then
		yardPulse.Transparency = 0.5 - 0.5 * math.sin(os.clock() * 5)
	end
end)

yardButton.Activated:Connect(function()
	if placing then
		stopPlacing()
		return
	end
	Remotes.get("RequestYard"):FireServer()
	yardPanel.Visible = not yardPanel.Visible
end)

rotateButton.Activated:Connect(rotatePlacing)
cancelButton.Activated:Connect(stopPlacing)

-- Cells already used by placed machines (read from the replicated attributes on each machine part).
local function takenCells(plot: Model): { [string]: boolean }
	local cells = {}
	for _, inst in plot:GetDescendants() do
		local machineId = inst:GetAttribute("MachineId")
		if machineId then
			local cx, cz = inst:GetAttribute("Cx"), inst:GetAttribute("Cz")
			local w, d = inst:GetAttribute("W"), inst:GetAttribute("D")
			if
				typeof(cx) == "number"
				and typeof(cz) == "number"
				and typeof(w) == "number"
				and typeof(d) == "number"
			then
				for x = cx, cx + w - 1 do
					for z = cz, cz + d - 1 do
						cells[x .. "," .. z] = true
					end
				end
			end
		end
	end
	return cells
end

local function placementValid(
	plot: Model,
	p: { cx: number, cz: number, w: number, d: number }
): boolean
	local cells = plot:GetAttribute("Cells")
	local limit = if typeof(cells) == "number" then cells else Yard.CELLS
	if p.cx < 0 or p.cz < 0 or p.cx + p.w > limit or p.cz + p.d > limit then
		return false
	end
	local pieces = plot:FindFirstChild("Pieces")
	if pieces and placing then
		local flat = Machines[placing.machineId].flat == true
		local rect = { cx = p.cx, cz = p.cz, w = p.w, d = p.d, flat = flat }
		for _, model in pieces:GetChildren() do
			local piece = Build.decode(model:GetAttribute("Code"))
			if piece and Build.hitsMachine(piece, rect) then
				return false
			end
		end
	end
	local taken = takenCells(plot)
	for x = p.cx, p.cx + p.w - 1 do
		for z = p.cz, p.cz + p.d - 1 do
			if taken[x .. "," .. z] then
				return false
			end
		end
	end
	return true
end

RunService.RenderStepped:Connect(function()
	local p = placing
	local plot = myPlot()
	if not p or not ghost then
		return
	end
	if not plot then
		stopPlacing()
		return
	end
	local camera = Workspace.CurrentCamera
	local originAttr = plot:GetAttribute("Origin")
	if not camera or typeof(originAttr) ~= "Vector3" then
		return
	end
	local origin = originAttr
	local mode = inputMode()
	local ray
	if mode == "mouse" then
		local mouse = UserInputService:GetMouseLocation()
		ray = camera:ViewportPointToRay(mouse.X, mouse.Y)
	elseif mode == "touch" and touchPoint then
		ray = camera:ScreenPointToRay(touchPoint.X, touchPoint.Y)
	else
		local size = camera.ViewportSize
		ray = camera:ViewportPointToRay(size.X / 2, size.Y / 2)
	end
	local pal = UiKit.PALETTE
	confirmButton.Visible = mode ~= "mouse"
	placeHint.Text = if mode == "touch"
		then Strings.t("YARD_PLACE_TOUCH")
		elseif mode == "gamepad" then Strings.t("YARD_PLACE_GAMEPAD")
		else Strings.t("YARD_PLACE_MOUSE")
	-- Standing outside the yard, the box sits clamped on its edge and is easy to miss: say where to go.
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local outside = false
	if root and root:IsA("BasePart") then
		local cells = plot:GetAttribute("Cells")
		local span = (if typeof(cells) == "number" then cells else Yard.CELLS) * Yard.CELL
		local at = root.Position - origin
		outside = at.X < -8 or at.Z < -8 or at.X > span + 8 or at.Z > span + 8
	end
	if outside then
		placeHint.Text = Strings.t("YARD_OUTSIDE_HINT")
	end
	placeHint.TextColor3 = if outside then pal.WARN_TEXT else pal.TEXT
	placeHint.BackgroundColor3 = pal.INK
	placeHint.BackgroundTransparency = if outside then 0.15 else 1
	local hintH = math.max(26, UiKit.fontSize(16) * 2 + 6)
	placeHint.Size = UDim2.new(1, 20, 0, hintH)
	placeHint.Position = UDim2.fromOffset(-10, -(hintH + 4))
	if math.abs(ray.Direction.Y) < 1e-4 then
		return
	end
	local t = (origin.Y + 0.4 - ray.Origin.Y) / ray.Direction.Y
	if t < 0 then
		return
	end
	local hit = ray.Origin + ray.Direction * t
	local rawX = (hit.X - origin.X) / Yard.CELL - p.w / 2
	local rawZ = (hit.Z - origin.Z) / Yard.CELL - p.d / 2
	local cellsAttr = plot:GetAttribute("Cells")
	local limit = if typeof(cellsAttr) == "number" then cellsAttr else Yard.CELLS
	p.cx = math.clamp(math.floor(rawX + 0.5), 0, limit - p.w)
	p.cz = math.clamp(math.floor(rawZ + 0.5), 0, limit - p.d)
	local center = Yard.cellCenter(origin, p.cx, p.cz, p.w, p.d)
	ghost.Size = Vector3.new(p.w * Yard.CELL - 0.4, 5, p.d * Yard.CELL - 0.4)
	ghost.Position = center + Vector3.new(0, 2.7, 0)
	local valid = placementValid(plot, p)
	ghost:SetAttribute("Valid", valid)
	ghost.Color = if valid then pal.GREEN else pal.RED
end)

UserInputService.InputBegan:Connect(function(input: InputObject, processed: boolean)
	local p = placing
	if not p then
		return
	end
	if input.KeyCode == Enum.KeyCode.R then
		rotatePlacing()
	elseif input.KeyCode == Enum.KeyCode.Escape then
		stopPlacing()
	elseif not processed and input.UserInputType == Enum.UserInputType.MouseButton1 then
		Remotes.get("PlaceMachine"):FireServer(p.machineId, p.cx, p.cz, p.rot)
		stopPlacing()
	end
end)

-- Touch: a tap moves the ghost; a drag is the camera and moves nothing. Only the Place button confirms.
local touchStarts: { [InputObject]: Vector3 } = {}
UserInputService.InputBegan:Connect(function(input: InputObject, processed: boolean)
	if input.UserInputType == Enum.UserInputType.Touch and not processed then
		touchStarts[input] = input.Position
	end
end)
UserInputService.InputEnded:Connect(function(input: InputObject)
	local start = touchStarts[input]
	touchStarts[input] = nil
	if start and placing and (input.Position - start).Magnitude < 12 then
		touchPoint = Vector2.new(input.Position.X, input.Position.Y)
	end
end)

-- Contract board panel --------------------------------------------------------------------------
local Materials = require(Config:WaitForChild("Materials"))

local contractFrame = Instance.new("Frame")
contractFrame.Name = "ContractPanel"
contractFrame.AnchorPoint = Vector2.new(0.5, 0.5)
contractFrame.Position = UDim2.fromScale(0.5, 0.5)
contractFrame.Size = UDim2.fromOffset(420, 330)
contractFrame.BackgroundColor3 = UiKit.PALETTE.INK
contractFrame.Visible = false
contractFrame.Parent = gui
local contractStroke = panelLook(contractFrame)
local contractCorner = Instance.new("UICorner")
contractCorner.CornerRadius = UDim.new(0, 10)
contractCorner.Parent = contractFrame

local contractTitle = Instance.new("TextLabel")
contractTitle.Size = UDim2.new(1, -60, 0, 44)
contractTitle.Position = UDim2.fromOffset(12, 4)
contractTitle.BackgroundTransparency = 1
contractTitle.TextXAlignment = Enum.TextXAlignment.Left
contractTitle.TextWrapped = true
contractTitle.TextTruncate = Enum.TextTruncate.AtEnd
contractTitle.TextColor3 = UiKit.PALETTE.GOLD
contractTitle.TextScaled = true
contractTitle.Font = F.TITLE
contractTitle.Text = Strings.t("CONTRACT_TITLE")
contractTitle.Parent = contractFrame
local contractTitleLimit = Instance.new("UITextSizeConstraint")
contractTitleLimit.MaxTextSize = 24
contractTitleLimit.MinTextSize = UiKit.MIN_BODY_TEXT
contractTitleLimit.Parent = contractTitle

local contractClose = Instance.new("TextButton")
contractClose.Name = "Close"
contractClose.Size = UDim2.fromOffset(44, 44)
contractClose.Position = UDim2.new(1, -50, 0, 4)
contractClose.BackgroundColor3 = UiKit.PALETTE.RED
contractClose.Text = "X"
contractClose.TextColor3 = UiKit.PALETTE.TEXT
contractClose.TextScaled = true
contractClose.TextTruncate = Enum.TextTruncate.AtEnd
contractClose.Font = F.BOLD
contractClose.Parent = contractFrame
local contractCloseStroke = Instance.new("UIStroke")
local function syncContractCloseStroke()
	local pal = UiKit.PALETTE
	contractCloseStroke.Thickness = 1.5
	contractCloseStroke.Transparency = 0.35
	contractCloseStroke.Color = chromeAccentColor(pal.MUTED, pal.RED, pal.TEXT)
end
do
	local round = Instance.new("UICorner")
	round.CornerRadius = UDim.new(0, 8)
	round.Parent = contractClose
	local limit = Instance.new("UITextSizeConstraint")
	limit.MaxTextSize = 22
	limit.MinTextSize = UiKit.MIN_BODY_TEXT
	limit.Parent = contractClose
	contractCloseStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	contractCloseStroke.Parent = contractClose
	wireFocusRing(contractClose, contractCloseStroke, syncContractCloseStroke)
end
UiKit.wireFeedback(contractClose, "click")
contractClose.Activated:Connect(function()
	contractFrame.Visible = false
end)

local contractList = Instance.new("ScrollingFrame")
contractList.Position = UDim2.fromOffset(8, 56)
contractList.Size = UDim2.new(1, -16, 1, -64)
contractList.BackgroundTransparency = 1
contractList.BorderSizePixel = 0
contractList.ScrollBarThickness = 6
contractList.AutomaticCanvasSize = Enum.AutomaticSize.Y
contractList.CanvasSize = UDim2.new()
contractList.Parent = contractFrame
local contractLayout = Instance.new("UIListLayout")
contractLayout.Padding = UDim.new(0, 8)
contractLayout.Parent = contractList
local contractListPad = Instance.new("UIPadding")
contractListPad.PaddingBottom = UDim.new(0, 12)
contractListPad.Parent = contractList

type ContractRow = { materialId: string, qty: number, reward: number, secondsLeft: number }
local contractRows: { ContractRow } = {}
local contractStamp = 0 -- os.clock() when the rows arrived, for the local countdown

local function formatTime(seconds: number): string
	return string.format("%d:%02d", math.floor(seconds / 60), seconds % 60)
end

local function renderContracts()
	local pal = UiKit.PALETTE
	local tScale = UiKit.textScale()
	local function sy(px: number): number
		return math.floor(px * tScale + 0.5)
	end
	local selected = GuiService.SelectedObject
	local keep = if selected and selected:IsDescendantOf(contractList) then selected.Name else nil
	for _, child in contractList:GetChildren() do
		if child:IsA("Frame") then
			child:Destroy()
		end
	end
	if #contractRows == 0 then
		local emptyCard = Instance.new("Frame")
		emptyCard.Name = "EmptyContractsCard"
		emptyCard.Size = UDim2.new(1, -6, 0, math.max(84, sy(84)))
		emptyCard.AutomaticSize = Enum.AutomaticSize.Y
		emptyCard.BackgroundColor3 = pal.CARD
		emptyCard.Parent = contractList
		local ecCorner = Instance.new("UICorner")
		ecCorner.CornerRadius = UDim.new(0, 8)
		ecCorner.Parent = emptyCard
		local ecStroke = Instance.new("UIStroke")
		ecStroke.Thickness = 1
		ecStroke.Color = chromeAccentColor(pal.GOLD, pal.CARD, pal.TEXT)
		ecStroke.Transparency = 0.4
		ecStroke.Parent = emptyCard
		local ecPad = Instance.new("UIPadding")
		ecPad.PaddingTop = UDim.new(0, 10)
		ecPad.PaddingBottom = UDim.new(0, 10)
		ecPad.PaddingLeft = UDim.new(0, 12)
		ecPad.PaddingRight = UDim.new(0, 12)
		ecPad.Parent = emptyCard
		local ecLabel = Instance.new("TextLabel")
		ecLabel.Name = "EmptyContractsLabel"
		ecLabel.Size = UDim2.new(1, 0, 0, math.max(44, UiKit.fontSize(15) * 2 + 8))
		ecLabel.AutomaticSize = Enum.AutomaticSize.Y
		ecLabel.BackgroundTransparency = 1
		ecLabel.TextWrapped = true
		ecLabel.TextXAlignment = Enum.TextXAlignment.Left
		ecLabel.Font = F.BODY
		ecLabel.TextColor3 = pal.TEXT
		ecLabel.TextSize = math.max(UiKit.MIN_BODY_TEXT, UiKit.fontSize(15))
		ecLabel.Text = Strings.t("CONTRACT_EMPTY")
		ecLabel.Parent = emptyCard
		contractClose.NextSelectionUp = contractClose
		contractClose.NextSelectionDown = contractClose
		contractClose.NextSelectionLeft = contractClose
		contractClose.NextSelectionRight = contractClose
		return
	end
	local deliverButtons: { TextButton } = {}
	local elapsed = math.floor(os.clock() - contractStamp)
	local deliverW = math.max(110, UiKit.fontSize(84))
	local deliverH = math.max(56, sy(56))
	local rowH = if tScale > 1 then math.max(80, sy(104)) else math.max(78, sy(80))
	for index, row in contractRows do
		local def = Materials[row.materialId]
		local have = player:GetAttribute("Inv_" .. row.materialId)
		local haveNumber = if typeof(have) == "number" then have else 0
		local canDeliver = haveNumber >= row.qty
		local left = math.max(0, row.secondsLeft - elapsed)

		local frame = Instance.new("Frame")
		frame.Size = UDim2.new(1, -6, 0, rowH)
		frame.BackgroundColor3 = pal.CARD
		frame.Parent = contractList
		local frameCorner = Instance.new("UICorner")
		frameCorner.CornerRadius = UDim.new(0, 8)
		frameCorner.Parent = frame
		local frameStroke = Instance.new("UIStroke")
		frameStroke.Thickness = 1
		frameStroke.Transparency = 0.55
		frameStroke.Color = chromeAccentColor(pal.GOLD, pal.CARD, pal.TEXT)
		frameStroke.Parent = frame

		-- What is wanted, what it pays, then how far along you are.
		local function line(y: number, height: number, size: number, font: Enum.Font): TextLabel
			local label = Instance.new("TextLabel")
			label.Position = UDim2.fromOffset(10, sy(y))
			label.Size = UDim2.new(1, -(deliverW + 28), 0, math.max(height, sy(height)))
			label.BackgroundTransparency = 1
			label.TextXAlignment = Enum.TextXAlignment.Left
			label.TextWrapped = true
			label.TextTruncate = Enum.TextTruncate.AtEnd
			label.TextColor3 = pal.TEXT
			label.TextScaled = true
			label.Font = font
			label.Parent = frame
			local limit = Instance.new("UITextSizeConstraint")
			local scaledLineMax = math.max(UiKit.MIN_BODY_TEXT, UiKit.fontSize(size))
			limit.MaxTextSize = scaledLineMax
			limit.MinTextSize = UiKit.MIN_BODY_TEXT
			limit.Parent = label
			return label
		end
		line(if tScale > 1 then 6 else 8, if tScale > 1 then 32 else 22, 17, F.BOLD).Text =
			string.format("%d x %s", row.qty, if def then def.displayName else row.materialId)
		local pay = line(if tScale > 1 then 40 else 32, 20, 17, F.TITLE)
		pay.TextColor3 = pal.GOLD
		pay.Text = "$" .. row.reward
		local sub =
			line(if tScale > 1 then 62 else 54, if tScale > 1 then 32 else 18, 14, F.REGULAR)
		sub.TextColor3 = pal.MUTED
		sub.Text = string.format("You have %d  |  %s left", haveNumber, formatTime(left))
		if left <= 0 then
			sub.Text = string.format("You have %d  |  expired", haveNumber)
			sub.TextColor3 = pal.ERROR
		elseif left < 60 then
			sub.TextColor3 = pal.WARN_TEXT
		end
		local deliver = Instance.new("TextButton")
		deliver.AnchorPoint = Vector2.new(0, 0.5)
		deliver.Size = UDim2.fromOffset(deliverW, deliverH)
		deliver.Position = UDim2.new(1, -(deliverW + 8), 0.5, 0)
		deliver.TextColor3 = pal.TEXT
		deliver.TextScaled = true
		deliver.TextWrapped = true
		deliver.TextTruncate = Enum.TextTruncate.AtEnd
		deliver.Text = if left <= 0
			then "Expired"
			elseif canDeliver then "Deliver"
			else string.format("Need %d", row.qty - haveNumber)
		deliver.Font = F.BOLD
		deliver.Name = "Deliver" .. index
		deliver.Parent = frame
		local deliverRound = Instance.new("UICorner")
		deliverRound.CornerRadius = UDim.new(0, 8)
		deliverRound.Parent = deliver
		local deliverPad = Instance.new("UIPadding")
		deliverPad.PaddingLeft = UDim.new(0, 4)
		deliverPad.PaddingRight = UDim.new(0, 4)
		deliverPad.Parent = deliver
		local deliverLimit = Instance.new("UITextSizeConstraint")
		deliverLimit.MaxTextSize = math.max(UiKit.MIN_BODY_TEXT, UiKit.fontSize(20))
		deliverLimit.MinTextSize = UiKit.MIN_BODY_TEXT
		deliverLimit.Parent = deliver
		local deliverStroke = Instance.new("UIStroke")
		deliverStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
		deliverStroke.Parent = deliver
		if keep == deliver.Name then
			GuiService.SelectedObject = deliver
		end
		if canDeliver and left > 0 then
			deliver.BackgroundColor3 = pal.GREEN
			UiKit.wireFeedback(deliver, "click")
			deliver.Activated:Connect(function()
				Remotes.get("DeliverContract"):FireServer(index)
			end)
		else
			deliver.BackgroundColor3 = pal.DISABLED
			deliver.AutoButtonColor = false
			UiKit.wireFeedback(deliver, "error")
		end
		wireFocusRing(deliver, deliverStroke, function()
			if canDeliver and left > 0 then
				deliverStroke.Thickness = 1.5
				deliverStroke.Transparency = 0.2
				deliverStroke.Color = chromeAccentColor(pal.SUCCESS_TEXT, pal.GREEN, pal.GOLD)
			else
				deliverStroke.Thickness = 1
				deliverStroke.Transparency = 0.5
				deliverStroke.Color = chromeAccentColor(pal.MUTED, pal.DISABLED, pal.TEXT)
			end
		end)
		table.insert(deliverButtons, deliver)
	end
	contractClose.NextSelectionUp = contractClose
	contractClose.NextSelectionRight = contractClose
	contractClose.NextSelectionLeft = deliverButtons[1] or contractClose
	contractClose.NextSelectionDown = deliverButtons[1] or contractClose
	for idx, dBtn in deliverButtons do
		dBtn.NextSelectionUp = if idx > 1 then deliverButtons[idx - 1] else contractClose
		dBtn.NextSelectionDown = if idx < #deliverButtons then deliverButtons[idx + 1] else dBtn
		dBtn.NextSelectionLeft = contractClose
		dBtn.NextSelectionRight = dBtn
	end
end

local function applyContractPalette()
	local pal = UiKit.PALETTE
	contractFrame.BackgroundColor3 = pal.INK
	contractStroke.Color = pal.GOLD
	contractTitle.TextColor3 = pal.GOLD
	contractClose.BackgroundColor3 = pal.RED
	contractClose.TextColor3 = pal.TEXT
	if GuiService.SelectedObject == contractClose then
		contractCloseStroke.Thickness = 3
		contractCloseStroke.Transparency = 0
		contractCloseStroke.Color = chromeAccentColor(pal.GOLD, pal.RED, pal.TEXT)
	else
		syncContractCloseStroke()
	end
	if contractFrame.Visible then
		renderContracts()
	end
end
UiKit.onPaletteChanged(applyContractPalette)

Remotes.get("ContractState").OnClientEvent:Connect(function(state: unknown)
	if typeof(state) ~= "table" then
		return
	end
	local s = state :: any
	if typeof(s.contracts) ~= "table" then
		return
	end
	contractRows = s.contracts
	contractStamp = os.clock()
	if s.open == true then
		renderContracts()
		contractFrame.Visible = true
	end
	if contractFrame.Visible then
		renderContracts()
	end
end)

-- Keep the countdown and "you have" numbers fresh while the panel is open.
task.spawn(function()
	while true do
		task.wait(1)
		if contractFrame.Visible then
			renderContracts()
		end
	end
end)

-- Salvage Codex panel -----------------------------------------------------------------------------
local CodexConfig = require(Config:WaitForChild("Codex"))
local SalvageObjectsConfig = require(Config:WaitForChild("SalvageObjects"))

local codexButton = Instance.new("TextButton")
codexButton.Name = "CodexButton"
codexButton.AnchorPoint = Vector2.new(0, 1)
codexButton.Position = UDim2.new(0, 130, 1, -10)
codexButton.Size = UDim2.fromOffset(110, 48)
codexButton.BackgroundColor3 = UiKit.PALETTE.CARD
codexButton.Text = Strings.t("CODEX_BUTTON")
codexButton.TextColor3 = UiKit.PALETTE.GOLD
codexButton.TextScaled = true
codexButton.Font = F.BOLD
codexButton.Parent = gui
Instance.new("UICorner").Parent = codexButton
do
	local cbStroke = Instance.new("UIStroke")
	cbStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	cbStroke.Color = UiKit.PALETTE.GOLD
	cbStroke.Transparency = 0.45
	cbStroke.Thickness = 1
	cbStroke.Parent = codexButton
	local cbLimit = Instance.new("UITextSizeConstraint")
	cbLimit.MaxTextSize = 18
	cbLimit.MinTextSize = UiKit.MIN_BODY_TEXT
	cbLimit.Parent = codexButton
	UiKit.onPaletteChanged(function()
		local pal = UiKit.PALETTE
		codexButton.BackgroundColor3 = pal.CARD
		codexButton.TextColor3 = pal.GOLD
		cbStroke.Color = pal.GOLD
	end)
end
UiKit.wireFeedback(codexButton, "click")

local codexFrame = Instance.new("Frame")
codexFrame.Name = "CodexPanel"
codexFrame.AnchorPoint = Vector2.new(0, 1)
codexFrame.Position = UDim2.new(0, 130, 1, -64)
codexFrame.Size = UDim2.fromOffset(380, 330)
codexFrame.BackgroundColor3 = UiKit.PALETTE.INK
codexFrame.Visible = false
codexFrame.Parent = gui
local codexStroke = panelLook(codexFrame)
Instance.new("UICorner").Parent = codexFrame

local codexScroll = Instance.new("ScrollingFrame")
codexScroll.Position = UDim2.fromOffset(8, 56) -- the tab row + close button sit above the grid
codexScroll.Size = UDim2.new(1, -16, 1, -102) -- the flavor line sits below the grid
codexScroll.BackgroundTransparency = 1
codexScroll.ScrollBarThickness = 6
codexScroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
codexScroll.CanvasSize = UDim2.new()
codexScroll.Parent = codexFrame
local codexLayout = Instance.new("UIListLayout")
codexLayout.Padding = UDim.new(0, 6)
codexLayout.SortOrder = Enum.SortOrder.LayoutOrder
codexLayout.Parent = codexScroll
local codexScrollPad = Instance.new("UIPadding")
codexScrollPad.PaddingBottom = UDim.new(0, 12)
codexScrollPad.Parent = codexScroll

local codexClose = Instance.new("TextButton")
codexClose.Name = "Close"
codexClose.Size = UDim2.fromOffset(44, 44)
codexClose.Position = UDim2.new(1, -50, 0, 4)
codexClose.BackgroundColor3 = UiKit.PALETTE.RED
codexClose.Text = Strings.t("CLOSE")
codexClose.TextColor3 = UiKit.PALETTE.TEXT
codexClose.TextScaled = true
codexClose.TextTruncate = Enum.TextTruncate.AtEnd
codexClose.Font = F.BOLD
codexClose.Parent = codexFrame
local codexCloseStroke = Instance.new("UIStroke")
local function syncCodexCloseStroke()
	local pal = UiKit.PALETTE
	codexCloseStroke.Thickness = 1.5
	codexCloseStroke.Transparency = 0.35
	codexCloseStroke.Color = chromeAccentColor(pal.MUTED, pal.RED, pal.TEXT)
end
do
	local round = Instance.new("UICorner")
	round.CornerRadius = UDim.new(0, 8)
	round.Parent = codexClose
	local limit = Instance.new("UITextSizeConstraint")
	limit.MaxTextSize = 22
	limit.MinTextSize = UiKit.MIN_BODY_TEXT
	limit.Parent = codexClose
	codexCloseStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	codexCloseStroke.Parent = codexClose
	wireFocusRing(codexClose, codexCloseStroke, syncCodexCloseStroke)
end
UiKit.wireFeedback(codexClose, "click")
codexClose.Activated:Connect(function()
	codexFrame.Visible = false
end)

-- Tabs: one per group plus "All", so a long Codex is read a page at a time. renderCodex skips the groups the tab hides.
local codexTab = "all"
-- Short names so eight 44x44 tabs fit in a 440 px panel and scroll horizontally on narrow phones.
local CODEX_TAB_NAMES: { [string]: string } = {
	common = "Mats",
	salvage = "Finds",
	rare = "Rare",
	mutations = "Muts",
	conditional = "Cond.",
	secrets = "Secret",
	places = "Places",
}
local codexTabRow = Instance.new("ScrollingFrame")
codexTabRow.Name = "CodexTabs"
codexTabRow.Position = UDim2.fromOffset(8, 4)
codexTabRow.Size = UDim2.new(1, -64, 0, 48)
codexTabRow.BackgroundTransparency = 1
codexTabRow.BorderSizePixel = 0
codexTabRow.ScrollBarThickness = 3
codexTabRow.ScrollingDirection = Enum.ScrollingDirection.X
codexTabRow.AutomaticCanvasSize = Enum.AutomaticSize.X
codexTabRow.CanvasSize = UDim2.new()
codexTabRow.Selectable = false
codexTabRow.Parent = codexFrame
local codexTabLayout = Instance.new("UIListLayout")
codexTabLayout.FillDirection = Enum.FillDirection.Horizontal
codexTabLayout.Padding = UDim.new(0, 3)
codexTabLayout.SortOrder = Enum.SortOrder.LayoutOrder
codexTabLayout.Parent = codexTabRow
local codexTabButtons: { [string]: TextButton } = {}
local codexTabStrokes: { [string]: UIStroke } = {}
local codexTabList: { TextButton } = {}
local renderCodex: () -> () = function() end
local function syncCodexTabVisual(key: string)
	local b = codexTabButtons[key]
	local st = codexTabStrokes[key]
	if not b then
		return
	end
	local pal = UiKit.PALETTE
	local active = key == codexTab
	b.BackgroundColor3 = if active then pal.ROW_ACTIVE else pal.CARD
	b.TextColor3 = if active then pal.GOLD else pal.TEXT
	if st then
		if GuiService.SelectedObject == b then
			st.Thickness = 3
			st.Transparency = 0
			st.Color = chromeAccentColor(pal.GOLD, b.BackgroundColor3, pal.TEXT)
		elseif active then
			st.Thickness = 2
			st.Transparency = 0
			st.Color = chromeAccentColor(pal.GOLD, pal.ROW_ACTIVE, pal.TEXT)
		else
			st.Thickness = 1
			st.Transparency = 0.5
			st.Color = chromeAccentColor(pal.MUTED, pal.CARD, pal.TEXT)
		end
	end
end
do
	local tabs = { { key = "all", label = Strings.t("CODEX_TAB_ALL") } }
	for _, group in CodexConfig.GROUPS do
		table.insert(tabs, { key = group.key, label = CODEX_TAB_NAMES[group.key] or group.title })
	end
	for order, tab in tabs do
		local b = Instance.new("TextButton")
		b.Name = "Tab_" .. tab.key
		b.LayoutOrder = order
		b.Size = UDim2.fromOffset(44, 44)
		b.BackgroundColor3 = UiKit.PALETTE.CARD
		b.TextColor3 = UiKit.PALETTE.TEXT
		b.TextScaled = true
		b.TextWrapped = true
		b.TextTruncate = Enum.TextTruncate.AtEnd
		b.Font = F.BOLD
		b.Text = tab.label
		b.Parent = codexTabRow
		Instance.new("UICorner").Parent = b
		local tPad = Instance.new("UIPadding")
		tPad.PaddingLeft = UDim.new(0, 4)
		tPad.PaddingRight = UDim.new(0, 4)
		tPad.Parent = b
		local tStroke = Instance.new("UIStroke")
		tStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
		tStroke.Parent = b
		local limit = Instance.new("UITextSizeConstraint")
		limit.MaxTextSize = 14
		limit.MinTextSize = UiKit.MIN_BODY_TEXT
		limit.Parent = b
		UiKit.wireFeedback(b, "toggle")
		codexTabButtons[tab.key] = b
		codexTabStrokes[tab.key] = tStroke
		table.insert(codexTabList, b)
		wireFocusRing(b, tStroke, function()
			syncCodexTabVisual(tab.key)
		end)
		b.Activated:Connect(function()
			codexTab = tab.key
			renderCodex()
		end)
	end
end
local codexFlavorLine = Instance.new("TextLabel")
do
	-- Tapping a found tile shows its one line of flavor here (renderCodex looks this label up by name).
	codexFlavorLine.Name = "FlavorLine"
	codexFlavorLine.AnchorPoint = Vector2.new(0, 1)
	codexFlavorLine.Position = UDim2.new(0, 10, 1, -6)
	codexFlavorLine.Size = UDim2.new(1, -20, 0, 40)
	codexFlavorLine.BackgroundTransparency = 1
	codexFlavorLine.TextWrapped = true
	codexFlavorLine.TextTruncate = Enum.TextTruncate.AtEnd
	codexFlavorLine.TextScaled = true
	codexFlavorLine.TextXAlignment = Enum.TextXAlignment.Left
	codexFlavorLine.Font = F.REGULAR
	codexFlavorLine.TextColor3 = UiKit.PALETTE.MUTED
	codexFlavorLine.Text = Strings.t("CODEX_TAP_FLAVOR")
	codexFlavorLine.Parent = codexFrame
	local flavorLimit = Instance.new("UITextSizeConstraint")
	flavorLimit.MaxTextSize = 15
	flavorLimit.MinTextSize = UiKit.MIN_BODY_TEXT
	flavorLimit.Parent = codexFlavorLine
end

local MutationsConfig = require(Config:WaitForChild("Mutations"))
local codexState: { found: { [string]: boolean }, paid: { [string]: boolean } } =
	{ found = {}, paid = {} }

local function codexName(id: string): string
	local m = Materials[id]
	if m then
		return m.displayName
	end
	local s = SalvageObjectsConfig[id]
	if s then
		return s.displayName
	end
	local mut = MutationsConfig.byId(id)
	if mut then
		return mut.displayName
	end
	return CodexConfig.EXTRA_NAMES[id] or id
end

renderCodex = function()
	local pal = UiKit.PALETTE
	local selected = GuiService.SelectedObject
	local keepTile = if selected and selected:IsDescendantOf(codexScroll)
		then selected.Name
		else nil
	for key in codexTabButtons do
		syncCodexTabVisual(key)
	end
	for _, child in codexScroll:GetChildren() do
		if not child:IsA("UIListLayout") and not child:IsA("UIPadding") then
			child:Destroy()
		end
	end
	local cam = Workspace.CurrentCamera
	local viewportX = if cam then cam.ViewportSize.X else 1920
	local compact = IconSheet.isCompactCard(viewportX)
	local cols = if compact then 2 else 3
	local codexTileButtons: { TextButton } = {}
	for order, group in CodexConfig.GROUPS do
		if codexTab ~= "all" and group.key ~= codexTab then
			continue
		end
		local have = 0
		for _, id in group.ids do
			if codexState.found[id] then
				have += 1
			end
		end
		local headerH = math.max(26, UiKit.fontSize(18) + 8)
		local header = Instance.new("TextLabel")
		header.LayoutOrder = order * 2 - 1
		header.Size = UDim2.new(1, -8, 0, headerH)
		header.AutomaticSize = Enum.AutomaticSize.Y
		header.BackgroundTransparency = 1
		header.TextXAlignment = Enum.TextXAlignment.Left
		header.TextWrapped = true
		header.TextTruncate = Enum.TextTruncate.AtEnd
		header.TextColor3 = pal.GOLD
		header.Font = F.BOLD
		header.TextScaled = true
		header.Text = string.format(
			"%s  %d/%d  %s",
			group.title,
			have,
			#group.ids,
			if codexState.paid[group.key]
				then Strings.t("CODEX_COMPLETE_PAID")
				else Strings.fmt("CODEX_MILESTONE_FMT", group.milestone)
		)
		header.Parent = codexScroll
		local hLimit = Instance.new("UITextSizeConstraint")
		hLimit.MaxTextSize = math.max(16, UiKit.fontSize(16))
		hLimit.MinTextSize = UiKit.MIN_BODY_TEXT
		hLimit.Parent = header

		local cellH = math.max(52, UiKit.fontSize(38) + 16)
		local grid = Instance.new("Frame")
		grid.LayoutOrder = order * 2
		grid.BackgroundTransparency = 1
		grid.Size = UDim2.new(1, -8, 0, math.ceil(#group.ids / cols) * (cellH + 6))
		grid.Parent = codexScroll
		local cells = Instance.new("UIGridLayout")
		cells.CellSize = UDim2.new(1 / cols, -6, 0, cellH)
		cells.CellPadding = UDim2.fromOffset(6, 6)
		cells.Parent = grid
		for _, id in group.ids do
			local found = codexState.found[id] == true
			local tile = Instance.new("TextButton")
			tile.AutoButtonColor = false
			tile.Name = "Tile_" .. id
			tile.BackgroundColor3 = if found then pal.GREEN else pal.CARD
			tile.TextColor3 = if found then pal.TEXT else pal.MUTED
			tile.TextScaled = true
			tile.TextWrapped = true
			tile.TextTruncate = Enum.TextTruncate.AtEnd
			tile.Font = F.BODY
			local hint = CodexConfig.CONDITIONS[id]
			tile.Text = if found then codexName(id) elseif hint then "??? " .. hint else "???"
			tile.Parent = grid
			UiKit.wireFeedback(tile, if found then "click" else "error")
			tile.Activated:Connect(function()
				local line = codexFrame:FindFirstChild("FlavorLine") :: TextLabel?
				if line then
					line.Text = if found
						then (CodexConfig.FLAVOR[id] or codexName(id))
						elseif hint then Strings.fmt("CODEX_NOT_FOUND_HINT_FMT", hint)
						else Strings.t("CODEX_NOT_FOUND")
				end
			end)
			Instance.new("UICorner").Parent = tile
			local tilePad = Instance.new("UIPadding")
			tilePad.PaddingLeft = UDim.new(0, 4)
			tilePad.PaddingRight = UDim.new(0, 4)
			tilePad.PaddingTop = UDim.new(0, 2)
			tilePad.PaddingBottom = UDim.new(0, 2)
			tilePad.Parent = tile
			local tileStroke = Instance.new("UIStroke")
			tileStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
			tileStroke.Parent = tile
			if keepTile == tile.Name then
				GuiService.SelectedObject = tile
			end
			wireFocusRing(tile, tileStroke, function()
				if found then
					tileStroke.Thickness = 1.5
					tileStroke.Transparency = 0.15
					tileStroke.Color = chromeAccentColor(pal.SUCCESS_TEXT, pal.GREEN, pal.GOLD)
				else
					tileStroke.Thickness = 1
					tileStroke.Transparency = 0.55
					tileStroke.Color = chromeAccentColor(pal.MUTED, pal.CARD, pal.TEXT)
				end
			end)
			local limit = Instance.new("UITextSizeConstraint")
			limit.MaxTextSize = math.max(15, UiKit.fontSize(15))
			limit.MinTextSize = UiKit.MIN_BODY_TEXT
			limit.Parent = tile
			table.insert(codexTileButtons, tile)
		end
	end
	local firstTile = codexTileButtons[1]
	for idx, tabBtn in codexTabList do
		tabBtn.NextSelectionUp = codexClose
		tabBtn.NextSelectionDown = firstTile or tabBtn
		tabBtn.NextSelectionLeft = if idx > 1 then codexTabList[idx - 1] else tabBtn
		tabBtn.NextSelectionRight = if idx < #codexTabList
			then codexTabList[idx + 1]
			else codexClose
	end
	codexClose.NextSelectionUp = codexClose
	codexClose.NextSelectionRight = codexClose
	codexClose.NextSelectionLeft = codexTabList[#codexTabList] or codexClose
	codexClose.NextSelectionDown = firstTile or codexTabList[1] or codexClose
	for idx, tBtn in codexTileButtons do
		tBtn.NextSelectionUp = if idx > cols
			then codexTileButtons[idx - cols]
			else (codexTabButtons[codexTab] or codexTabList[1] or codexClose)
		tBtn.NextSelectionDown = if idx + cols <= #codexTileButtons
			then codexTileButtons[idx + cols]
			else tBtn
		tBtn.NextSelectionLeft = if idx > 1 then codexTileButtons[idx - 1] else codexClose
		tBtn.NextSelectionRight = if idx < #codexTileButtons
			then codexTileButtons[idx + 1]
			else tBtn
	end
end

local function applyCodexPalette()
	local pal = UiKit.PALETTE
	codexFrame.BackgroundColor3 = pal.INK
	codexStroke.Color = pal.GOLD
	codexClose.BackgroundColor3 = pal.RED
	codexClose.TextColor3 = pal.TEXT
	if GuiService.SelectedObject == codexClose then
		codexCloseStroke.Thickness = 3
		codexCloseStroke.Transparency = 0
		codexCloseStroke.Color = chromeAccentColor(pal.GOLD, pal.RED, pal.TEXT)
	else
		syncCodexCloseStroke()
	end
	codexFlavorLine.TextColor3 = pal.MUTED
	if codexFrame.Visible then
		renderCodex()
	else
		for key in codexTabButtons do
			syncCodexTabVisual(key)
		end
	end
end
UiKit.onPaletteChanged(applyCodexPalette)

Remotes.get("CodexState").OnClientEvent:Connect(function(state: unknown)
	if typeof(state) ~= "table" then
		return
	end
	local s = state :: any
	if typeof(s.found) == "table" and typeof(s.paid) == "table" then
		codexState = { found = s.found, paid = s.paid }
		if codexFrame.Visible then
			renderCodex()
		end
	end
end)

codexButton.Activated:Connect(function()
	codexFrame.Visible = not codexFrame.Visible
	if codexFrame.Visible then
		renderCodex()
		Remotes.get("RequestCodex"):FireServer()
	end
end)

-- Dismantle juice: a ding that rises each step, a particle pop, a step toast and a loot tally -------
local SoundService = game:GetService("SoundService")
local Debris = game:GetService("Debris")

local stepLabel = Instance.new("TextLabel")
stepLabel.Name = "StepToast"
stepLabel.AnchorPoint = Vector2.new(0.5, 0.5)
stepLabel.Position = UDim2.fromScale(0.5, 0.66)
stepLabel.Size = UDim2.fromOffset(360, 40)
stepLabel.BackgroundColor3 = UiKit.PALETTE.TRACK
stepLabel.BackgroundTransparency = 0.25
stepLabel.TextColor3 = UiKit.PALETTE.GOLD
stepLabel.TextScaled = true
stepLabel.Font = F.BOLD
stepLabel.Visible = false
stepLabel.Parent = gui
Instance.new("UICorner").Parent = stepLabel
local function applyStepToastPalette()
	local pal = UiKit.PALETTE
	stepLabel.BackgroundColor3 = pal.TRACK
	stepLabel.TextColor3 = pal.GOLD
end
applyStepToastPalette()
UiKit.onPaletteChanged(applyStepToastPalette)
local stepToken = 0

local function playDing(step: number, total: number, final: boolean)
	local sound = Instance.new("Sound")
	sound.SoundId = "rbxasset://sounds/electronicpingshort.wav"
	sound.Volume = 0.6
	-- Pitch climbs with progress; the last step jumps higher as a stinger.
	sound.PlaybackSpeed = 0.9 + 0.5 * (step / math.max(total, 1)) + (if final then 0.3 else 0)
	sound.Parent = SoundService
	sound:Play()
	Debris:AddItem(sound, 3)
end

local function popAt(position: Vector3, big: boolean)
	local anchor = Instance.new("Part")
	anchor.Anchored = true
	anchor.CanCollide = false
	anchor.CanQuery = false
	anchor.CanTouch = false
	anchor.Transparency = 1
	anchor.Size = Vector3.one
	anchor.Position = position
	local emitter = Instance.new("ParticleEmitter")
	emitter.Rate = 0
	emitter.Lifetime = NumberRange.new(0.4, 0.8)
	emitter.Speed = NumberRange.new(12, 22)
	emitter.SpreadAngle = Vector2.new(180, 180)
	emitter.Size = NumberSequence.new(0.5, 0)
	emitter.Color = ColorSequence.new(Color3.fromRGB(255, 220, 120), Color3.fromRGB(255, 120, 50))
	emitter.LightEmission = 0.6
	emitter.Parent = anchor
	anchor.Parent = Workspace
	Motion.emit(emitter, if big then 40 else 14, { player = player })
	Debris:AddItem(anchor, 1.5)
end

Remotes.get("DismantleStep").OnClientEvent:Connect(function(payload: unknown)
	if typeof(payload) ~= "table" then
		return
	end
	local p = payload :: any
	if typeof(p.stage) ~= "number" or typeof(p.total) ~= "number" then
		return
	end
	local final = typeof(p.loot) == "table"
	playDing(p.stage, p.total, final)
	if typeof(p.object) == "Instance" and p.object:IsA("Model") then
		popAt(p.object:GetPivot().Position + Vector3.new(0, 2, 0), final)
	end
	-- One hold is one step: say so on the prompt itself, or a first hold looks like it did nothing.
	local object: any = p.object
	local body: Instance? = if typeof(object) == "Instance"
		then object:FindFirstChild("Body")
		else nil
	local prompt = if body then body:FindFirstChildOfClass("ProximityPrompt") else nil
	if prompt then
		prompt.ActionText = if final
			then "Dismantle"
			else string.format("Again! %d of %d done", p.stage, p.total)
	end
	local text = string.format("Step %d/%d - hold again!", p.stage, p.total)
	if final then
		local parts = {}
		for materialId, qty in p.loot do
			local def = Materials[materialId]
			table.insert(
				parts,
				string.format("+%d %s", qty, if def then def.displayName else materialId)
			)
		end
		table.sort(parts)
		-- No materials means the pay is lying on the ground as parts.
		text = "Stripped! "
			.. (if #parts == 0 then "Collect your parts." else table.concat(parts, ", "))
		stepLabel.Size = UDim2.fromOffset(520, 40)
	else
		stepLabel.Size = UDim2.fromOffset(240, 40)
	end
	stepToken += 1
	local mine = stepToken
	stepLabel.Text = text
	stepLabel.Visible = true
	task.delay(if final then 3 else 2.5, function()
		if stepToken == mine then
			stepLabel.Visible = false
		end
	end)
end)

-- Weather visuals: screen dimming and rain particles above the camera (cosmetic only) ---------------
local WeatherConfig = require(Config:WaitForChild("Weather"))
local Lighting = game:GetService("Lighting")

local weatherDim = Instance.new("ColorCorrectionEffect")
weatherDim.Name = "WeatherDim"
weatherDim.Brightness = 0
weatherDim.Parent = Lighting

local rainPart = Instance.new("Part")
rainPart.Name = "RainEmitterPart"
rainPart.Anchored = true
rainPart.CanCollide = false
rainPart.CanQuery = false
rainPart.CanTouch = false
rainPart.Transparency = 1
rainPart.Size = Vector3.new(60, 1, 60)
local rain = Instance.new("ParticleEmitter")
rain.Name = "Rain"
rain.Rate = 0
rain.Lifetime = NumberRange.new(1.2, 1.6)
rain.Speed = NumberRange.new(70, 90)
rain.EmissionDirection = Enum.NormalId.Bottom
rain.Size = NumberSequence.new(0.12)
rain.Transparency = NumberSequence.new(0.35)
rain.Color = ColorSequence.new(Color3.fromRGB(170, 190, 230))
rain.Orientation = Enum.ParticleOrientation.VelocityParallel
rain.Parent = rainPart
rainPart.Parent = Workspace

RunService.RenderStepped:Connect(function()
	local state = WeatherConfig.STATES[tostring(Workspace:GetAttribute("Weather"))]
	local camera = Workspace.CurrentCamera
	if camera then
		rainPart.Position = camera.CFrame.Position + Vector3.new(0, 35, 0)
	end
	local rate = if state then state.rain else 0
	rain.Rate = rate
	weatherDim.Brightness = -(if state then state.dim else 0)
end)

-- Garage & vehicle inspect panel (G12 / G26: stats, fitted slots, condition, paint swatches, empty/error states) ----
local paintButton = Instance.new("TextButton")
paintButton.Name = "PaintButton"
paintButton.AnchorPoint = Vector2.new(0, 1)
paintButton.Position = UDim2.new(0, 250, 1, -10)
paintButton.Size = UDim2.fromOffset(110, 48)
paintButton.BackgroundColor3 = UiKit.PALETTE.AMBER
paintButton.Text = Strings.t("GARAGE_BUTTON")
paintButton.TextColor3 = UiKit.PALETTE.ON_GOLD
paintButton.TextScaled = true
paintButton.Font = F.BOLD
paintButton.Parent = gui
Instance.new("UICorner").Parent = paintButton
do
	local pbLimit = Instance.new("UITextSizeConstraint")
	pbLimit.MaxTextSize = 18
	pbLimit.MinTextSize = UiKit.MIN_BODY_TEXT
	pbLimit.Parent = paintButton
end
UiKit.wireFeedback(paintButton, "click")

local paintFrame = Instance.new("Frame")
paintFrame.Name = "GaragePanel"
paintFrame.AnchorPoint = Vector2.new(0.5, 0.5)
paintFrame.Position = UDim2.fromScale(0.5, 0.5)
paintFrame.Size = UDim2.fromOffset(480, 420)
paintFrame.BackgroundColor3 = UiKit.PALETTE.INK
paintFrame.Visible = false
paintFrame.Parent = gui
local paintStroke = panelLook(paintFrame)
Instance.new("UICorner").Parent = paintFrame
UiKit.onPaletteChanged(function()
	local pal = UiKit.PALETTE
	paintButton.BackgroundColor3 = pal.AMBER
	paintButton.TextColor3 = pal.ON_GOLD
	paintFrame.BackgroundColor3 = pal.INK
	paintStroke.Color = pal.GOLD
end)
require(script:WaitForChild("GarageInspect")).mount(paintFrame, paintButton)
paintButton.Activated:Connect(function()
	paintFrame.Visible = not paintFrame.Visible
end)

-- Phone and controller pass for the panels built in this file (planner Q29). In its own block to save registers.
do
	UiKit.fit(shopFrame, 460, 380)
	UiKit.fit(contractFrame, 420, 330)
	UiKit.fit(codexFrame, 380, 330)

	local function firstButton(frame: GuiObject): GuiObject?
		-- Prefer an action button over the red close button.
		local close: GuiObject? = nil
		local first: GuiObject? = nil
		local firstOrder = math.huge
		for _, d in frame:GetDescendants() do
			if d:IsA("TextButton") and d.Visible then
				if d.Text == "X" then
					close = d
				else
					-- Shop rows are sorted by LayoutOrder, not by creation: take the top one on screen.
					local order = if d.Parent and d.Parent:IsA("GuiObject")
						then d.Parent.LayoutOrder
						else 0
					if order < firstOrder then
						first = d
						firstOrder = order
					end
				end
			end
		end
		return first or close
	end

	local panels: { GuiObject } = { shopFrame, contractFrame, codexFrame, yardPanel, paintFrame }
	local modalBackdrop = Instance.new("TextButton")
	modalBackdrop.Name = "ModalBackdrop"
	modalBackdrop.Size = UDim2.fromScale(1, 1)
	modalBackdrop.BackgroundColor3 = UiKit.PALETTE.INK
	modalBackdrop.BackgroundTransparency = 0.45
	modalBackdrop.BorderSizePixel = 0
	modalBackdrop.AutoButtonColor = false
	modalBackdrop.Text = ""
	modalBackdrop.Selectable = false
	modalBackdrop.Active = true
	modalBackdrop.ZIndex = 1
	modalBackdrop.Visible = false
	modalBackdrop.Parent = gui

	local panelTriggers: { [GuiObject]: GuiObject } = {
		[yardPanel] = yardButton,
		[codexFrame] = codexButton,
		[paintFrame] = paintButton,
	}
	local lastExternalFocus: GuiObject? = nil

	local function isInsideAnyPanel(inst: Instance?): boolean
		if not inst then
			return false
		end
		if inst == modalBackdrop then
			return true
		end
		for _, panel in panels do
			if inst == panel or inst:IsDescendantOf(panel) then
				return true
			end
		end
		return false
	end

	local function anyPanelVisible(): boolean
		for _, panel in panels do
			if panel.Visible then
				return true
			end
		end
		return false
	end

	local function closeOpen(_name: string, state: Enum.UserInputState)
		if state == Enum.UserInputState.Begin then
			for _, panel in panels do
				panel.Visible = false
			end
		end
		return Enum.ContextActionResult.Sink
	end
	modalBackdrop.Activated:Connect(function()
		for _, panel in panels do
			panel.Visible = false
		end
	end)
	UiKit.onPaletteChanged(function()
		modalBackdrop.BackgroundColor3 = UiKit.PALETTE.INK
	end)
	local function updateCloseBinding()
		local open = anyPanelVisible()
		modalBackdrop.Visible = open
		if open then
			ContextActionService:BindActionAtPriority(
				"MotorClosePanel",
				closeOpen,
				false,
				2500,
				Enum.KeyCode.ButtonB,
				Enum.KeyCode.Escape
			)
		else
			ContextActionService:UnbindAction("MotorClosePanel")
		end
	end

	for _, panel in panels do
		panel.ZIndex = 2
		UiKit.enforce(panel)
		-- A controller must land on a button, never on the list box behind it.
		for _, d in panel:GetDescendants() do
			if d:IsA("ScrollingFrame") then
				d.Selectable = false
			end
		end
		UiKit.focusOnOpen(panel, function()
			return firstButton(panel)
		end)
		panel:GetPropertyChangedSignal("Visible"):Connect(function()
			if panel.Visible then
				local sel = GuiService.SelectedObject
				if sel and sel:IsDescendantOf(game) and not isInsideAnyPanel(sel) then
					lastExternalFocus = sel
				elseif not lastExternalFocus and panelTriggers[panel] then
					lastExternalFocus = panelTriggers[panel]
				end
				for _, d in panel:GetDescendants() do
					if d:IsA("ScrollingFrame") then
						d.CanvasPosition = Vector2.zero
					end
				end
				updateCloseBinding()
			else
				updateCloseBinding()
				if not anyPanelVisible() and UserInputService.GamepadEnabled then
					local fallback = panelTriggers[panel]
					local restore = if lastExternalFocus
							and lastExternalFocus:IsDescendantOf(gui)
						then lastExternalFocus
						elseif fallback and fallback.Visible then fallback
						else nil
					lastExternalFocus = nil
					if restore then
						task.defer(function()
							if
								not anyPanelVisible()
								and (GuiService.SelectedObject == nil or GuiService.SelectedObject:IsDescendantOf(
									panel
								))
								and restore:IsDescendantOf(gui)
							then
								GuiService.SelectedObject = restore
							end
						end)
					end
				elseif not anyPanelVisible() then
					lastExternalFocus = nil
				end
			end
		end)
	end

	-- The shop, contract and yard lists are rebuilt while open; keep a controller from losing its selection.
	for _, panel in { shopFrame :: GuiObject, contractFrame :: GuiObject, yardPanel :: GuiObject } do
		panel.DescendantAdded:Connect(function()
			task.defer(function()
				if
					panel.Visible
					and string.sub(UserInputService:GetLastInputType().Name, 1, 7) == "Gamepad"
					and not (
						GuiService.SelectedObject
						and GuiService.SelectedObject:IsDescendantOf(panel)
					)
				then
					GuiService.SelectedObject = firstButton(panel)
				end
			end)
		end)
	end

	-- Narrow screens: the centred HUD line would cover the Codex, Paint and Map buttons, so lift it above that row.
	local function layoutBottom()
		local camera = Workspace.CurrentCamera
		local viewport = if camera then camera.ViewportSize else Vector2.new(1920, 1080)
		local narrow = viewport.X < 1530 -- below this the HUD would touch the Map button
		local short = viewport.Y < 500
		local compact = UserInputService.TouchEnabled and short
		local metrics = HudPolish.hudMetrics(hudCompact, narrow)
		hud.Size = if metrics.widthScale > 0
			then UDim2.new(metrics.widthScale, 0, 0, metrics.height)
			else UDim2.fromOffset(metrics.width, metrics.height)
		hud.Position = UDim2.new(0.5, 0, 1, metrics.bottomOffset)
		placeBar.Position = UDim2.new(0.5, 0, 1, metrics.bottomOffset - metrics.height - 4)
		hudToggle.Text = if hudCompact
			then Strings.t("HUD_COMPACT_BTN")
			else Strings.t("HUD_LARGE_BTN")
		if compact then
			hudToggle.AnchorPoint = Vector2.new(0, 0)
			hudToggle.Position = UDim2.fromOffset(266, 152)
			hudToggle.Size = UDim2.fromOffset(84, math.max(44, metrics.toggleHeight))
		elseif narrow then
			hudToggle.AnchorPoint = Vector2.new(0, 1)
			hudToggle.Position = UDim2.new(0.8, 6, 1, metrics.bottomOffset)
			hudToggle.Size = UDim2.fromOffset(
				if viewport.X < 500 then 58 else metrics.toggleWidth,
				metrics.toggleHeight
			)
		else
			hudToggle.AnchorPoint = Vector2.new(0, 1)
			hudToggle.Position =
				UDim2.new(0.5, math.floor(metrics.width / 2) + 8, 1, metrics.bottomOffset)
			hudToggle.Size = UDim2.fromOffset(metrics.toggleWidth, metrics.toggleHeight)
		end
		-- A long goal must stay inside its box: scaled text spilled a second line onto the button row.
		objective.TextScaled = not compact
		-- Roomy desktop screen: the goal line sits just above the bottom bar instead of over the shop signs and sign
		-- boards at the top, which is where the town is busiest. Touch screens and narrow windows keep it at the top.
		if not UserInputService.TouchEnabled and viewport.X >= 1100 then
			objective.AnchorPoint = Vector2.new(0.5, 1)
			objective.Position = UDim2.new(0.5, 0, 1, metrics.bottomOffset - metrics.height - 16)
		else
			objective.AnchorPoint = Vector2.new(0.5, 0)
			objective.Position = UDim2.new(0.5, 0, 0, 62)
		end
		objective.TextSize = 14
		objective.TextWrapped = true
		objective.TextTruncate = Enum.TextTruncate.AtEnd
		for i, button in { yardButton, codexButton, paintButton } do
			button.AnchorPoint = Vector2.new(0, if compact then 0 else 1)
			button.Position = if compact
				then UDim2.fromOffset(if i == 2 then 186 else 106, if i == 3 then 152 else 100)
				else UDim2.new(0, 10 + (i - 1) * 120, 1, -10)
			button.Size = if compact then UDim2.fromOffset(76, 44) else UDim2.fromOffset(110, 48)
		end
		if short or narrow then
			UiKit.fit(yardPanel, 340, 280)
		else
			local yardLimit = yardPanel:FindFirstChildOfClass("UISizeConstraint")
			if yardLimit then
				yardLimit:Destroy()
			end
			yardPanel.AnchorPoint = Vector2.new(0, 1)
			yardPanel.Position = UDim2.new(0, 132, 1, -64)
			yardPanel.Size = UDim2.fromOffset(300, 220)
		end
		for panel, max in
			{
				[shopFrame :: GuiObject] = Vector2.new(460, 380),
				[contractFrame :: GuiObject] = Vector2.new(420, 330),
				[codexFrame :: GuiObject] = Vector2.new(440, 380),
				[paintFrame :: GuiObject] = Vector2.new(480, 420),
			}
		do
			UiKit.fit(panel, max.X, max.Y)
		end
		if shopFrame.Visible and currentShop then
			renderShop(currentShop)
		end
		if contractFrame.Visible then
			renderContracts()
		end
		if codexFrame.Visible then
			renderCodex()
		end
		if yardPanel.Visible then
			refreshYardList()
		end
	end
	UiKit.wireFeedback(hudToggle, "toggle")
	hudToggle.Activated:Connect(function()
		hudCompact = not hudCompact
		layoutBottom()
		if lastHudState then
			lastHudState.compact = hudCompact
			refreshHud(lastHudState :: any)
		end
	end)
	local camConn: RBXScriptConnection? = nil
	local function bindBottomCamera(cam: Camera?)
		if camConn then
			camConn:Disconnect()
			camConn = nil
		end
		if cam then
			camConn = cam:GetPropertyChangedSignal("ViewportSize"):Connect(layoutBottom)
		end
		layoutBottom()
	end
	bindBottomCamera(Workspace.CurrentCamera)
	Workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(function()
		bindBottomCamera(Workspace.CurrentCamera)
	end)
end

-- Scroll-into-view & live PreferredTextSize scaling for Shop, Yard, Codex, and Contract panels (G145).
do
	ShopCardHelper.connectScrollIntoView(filterBar, true, 6)
	ShopCardHelper.connectScrollIntoView(list, false, 8)
	ShopCardHelper.connectScrollIntoView(yardList, false, 8)
	ShopCardHelper.connectScrollIntoView(contractList, false, 8)
	ShopCardHelper.connectScrollIntoView(codexTabRow, true, 6)
	ShopCardHelper.connectScrollIntoView(codexScroll, false, 8)

	local function setMax(inst: GuiObject?, basePx: number)
		if not inst then
			return
		end
		local lim = inst:FindFirstChildOfClass("UITextSizeConstraint")
		if lim then
			lim.MaxTextSize = math.max(basePx, UiKit.fontSize(basePx))
			lim.MinTextSize = UiKit.MIN_BODY_TEXT
		end
	end

	local function applyPanelTextScale()
		local tScale = UiKit.textScale()
		setMax(title, 24)
		setMax(shopCount, 14)
		setMax(closeButton, 22)
		setMax(contractTitle, 24)
		setMax(contractClose, 22)
		setMax(yardTitle, 20)
		setMax(yardClose, 22)
		setMax(yardButton, 18)
		setMax(codexButton, 18)
		setMax(codexClose, 22)
		setMax(codexFlavorLine, 15)
		setMax(paintButton, 18)
		setMax(placeHint, 16)
		setMax(rotateButton, 16)
		setMax(confirmButton, 16)
		setMax(cancelButton, 16)
		local yardTitleH = math.max(36, UiKit.fontSize(20) + 10)
		yardTitle.Size = UDim2.new(1, -64, 0, yardTitleH)
		local yardListTop = math.max(52, yardTitleH + 12)
		yardList.Position = UDim2.fromOffset(8, yardListTop)
		yardList.Size = UDim2.new(1, -16, 1, -(yardListTop + 8))
		local tabW = math.max(48, math.floor(48 * tScale + 0.5))
		local tabH = math.max(44, math.floor(44 * tScale + 0.5))
		local tabRowH = math.max(48, tabH + 4)
		local flavorH = math.max(40, math.floor(42 * tScale + 0.5))
		codexTabRow.Size = UDim2.new(1, -64, 0, tabRowH)
		codexFlavorLine.Size = UDim2.new(1, -20, 0, flavorH)
		codexScroll.Position = UDim2.fromOffset(8, 6 + tabRowH)
		codexScroll.Size = UDim2.new(1, -16, 1, -(16 + tabRowH + flavorH))
		for _, tabBtn in codexTabList do
			tabBtn.Size = UDim2.fromOffset(tabW, tabH)
			setMax(tabBtn, 14)
		end
		refreshYardList()
		renderCodex()
		if shopFrame.Visible and currentShop then
			renderShop(currentShop)
		end
		if contractFrame.Visible then
			renderContracts()
		end
	end

	GuiService:GetPropertyChangedSignal("PreferredTextSize"):Connect(applyPanelTextScale)
	applyPanelTextScale()
end

-- One panel at a time: they share the same corner of the screen and used to stack on each other.
do
	local all: { GuiObject } = { shopFrame, contractFrame, codexFrame, yardPanel, paintFrame }
	for _, opened in all do
		opened:GetPropertyChangedSignal("Visible"):Connect(function()
			if opened.Visible then
				for _, other in all do
					if other ~= opened then
						other.Visible = false
					end
				end
			end
		end)
	end
end

print("[MotorTycoon] client started")
