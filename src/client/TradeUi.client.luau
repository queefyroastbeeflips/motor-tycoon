--!strict
-- Trade window (flag trading, docs/TRADING_SPEC.md "UI"). Display only: the server checks and does everything, and the
-- client only ever sends ids ({ kind, id }), never a name, a value or coins. Two panels (yours, theirs), tabs for
-- Vehicles, Skins, Parts and Items, a yellow flash when the other player changes their offer, and a Lock and a Confirm
-- button with a 3 second countdown. A "Trade" prompt shows on nearby players. Nothing shows unless the server has
-- turned trading on (ReplicatedStorage attribute TradingEnabled). Not built yet: the 3D preview of an offered vehicle.
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Remotes = require(Shared:WaitForChild("Remotes"))
local IconSheet = require(script.Parent:WaitForChild("IconSheet"))
local ShopCardHelper = require(script.Parent:WaitForChild("ShopCardHelper"))
local Strings = require(script.Parent:WaitForChild("Strings"))
local TradeAuctionHelper = require(script.Parent:WaitForChild("TradeAuctionHelper"))
local UiKit = require(script.Parent:WaitForChild("UiKit"))

local player = Players.LocalPlayer

local F = UiKit.FONTS

local TABS =
	{ { "vehicle", "Vehicles" }, { "skin", "Skins" }, { "part", "Parts" }, { "item", "Items" } }

local gui = Instance.new("ScreenGui")
gui.Name = "TradeUi"
gui.ResetOnSpawn = false
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.Parent = player:WaitForChild("PlayerGui")

local function round(parent: Instance, radius: number?)
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, radius or 8)
	corner.Parent = parent
end

local function addStroke(
	parent: Instance,
	color: Color3,
	thickness: number?,
	transparency: number?
): UIStroke
	local stroke = Instance.new("UIStroke")
	stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	stroke.Thickness = thickness or 1.5
	stroke.Color = color
	stroke.Transparency = transparency or 0.25
	stroke.Parent = parent
	return stroke
end

local function button(
	parent: Instance,
	labelText: string,
	color: Color3,
	size: UDim2,
	pos: UDim2
): TextButton
	local made = Instance.new("TextButton")
	made.Size = size
	made.Position = pos
	made.BackgroundColor3 = color
	made.TextColor3 = UiKit.PALETTE.TEXT
	made.Font = F.BOLD
	made.TextSize = UiKit.fontSize(UiKit.TYPE_SCALE.BODY)
	made.TextWrapped = true
	made.TextTruncate = Enum.TextTruncate.AtEnd
	made.Text = labelText
	made.Parent = parent
	round(made)
	return made
end

local function label(parent: Instance, size: UDim2, pos: UDim2): TextLabel
	local made = Instance.new("TextLabel")
	made.BackgroundTransparency = 1
	made.Size = size
	made.Position = pos
	made.TextColor3 = UiKit.PALETTE.TEXT
	made.TextXAlignment = Enum.TextXAlignment.Left
	made.TextWrapped = true
	made.Font = F.BODY
	made.TextSize = UiKit.fontSize(UiKit.TYPE_SCALE.BODY)
	made.Text = ""
	made.Parent = parent
	return made
end

local function listIn(parent: Instance, pos: UDim2, size: UDim2): ScrollingFrame
	local list = Instance.new("ScrollingFrame")
	list.BackgroundColor3 = UiKit.PALETTE.TRACK
	list.BorderSizePixel = 0
	list.Position = pos
	list.Size = size
	list.Selectable = false
	list.ClipsDescendants = true
	list.CanvasSize = UDim2.new()
	list.AutomaticCanvasSize = Enum.AutomaticSize.Y
	list.ScrollBarThickness = 6
	list.Parent = parent
	round(list)
	local pad = Instance.new("UIPadding")
	pad.PaddingTop = UDim.new(0, 4)
	pad.PaddingBottom = UDim.new(0, 12)
	pad.PaddingLeft = UDim.new(0, 4)
	pad.PaddingRight = UDim.new(0, 4)
	pad.Parent = list
	local layout = Instance.new("UIListLayout")
	layout.Padding = UDim.new(0, 5)
	layout.Parent = list
	return list
end

-- ---- the window & modal backdrop ----
local backdrop = Instance.new("Frame")
backdrop.Name = "ModalBackdrop"
backdrop.Size = UDim2.fromScale(1, 1)
backdrop.BackgroundColor3 = UiKit.PALETTE.INK
backdrop.BackgroundTransparency = 0.45
backdrop.BorderSizePixel = 0
backdrop.Active = true
backdrop.Selectable = false
backdrop.Visible = false
backdrop.ZIndex = 4
backdrop.Parent = gui

local frame = Instance.new("Frame")
frame.BackgroundColor3 = UiKit.PALETTE.INK
frame.Selectable = false
frame.Visible = false
frame.ZIndex = 5
frame.Parent = gui
round(frame, 10)
local frameStroke = addStroke(frame, UiKit.PALETTE.ROW_ACTIVE, 1.5, 0.3)
UiKit.fit(frame, 580, 480)

local title = label(frame, UDim2.new(1, -108, 0, 40), UDim2.fromOffset(12, 4))
title.Font = F.TITLE
title.TextScaled = true
title.TextTruncate = Enum.TextTruncate.AtEnd
do
	local limit = Instance.new("UITextSizeConstraint")
	limit.MaxTextSize = 20
	limit.MinTextSize = UiKit.MIN_BODY_TEXT
	limit.Parent = title
end
local cancelButton =
	button(frame, "Cancel", UiKit.PALETTE.RED, UDim2.fromOffset(92, 44), UDim2.new(1, -98, 0, 4))
cancelButton.TextScaled = true
UiKit.wireFeedback(cancelButton, "click")
do
	local limit = Instance.new("UITextSizeConstraint")
	limit.MaxTextSize = 14
	limit.MinTextSize = UiKit.MIN_BODY_TEXT
	limit.Parent = cancelButton
end

local yoursTitle = label(frame, UDim2.new(0.5, -14, 0, 20), UDim2.fromOffset(10, 50))
yoursTitle.Font = F.BOLD
local theirsTitle = label(frame, UDim2.new(0.5, -14, 0, 20), UDim2.new(0.5, 4, 0, 50))
theirsTitle.Font = F.BOLD
for _, header in { yoursTitle, theirsTitle } do
	header.TextScaled = true
	header.TextTruncate = Enum.TextTruncate.AtEnd
	local limit = Instance.new("UITextSizeConstraint")
	limit.MaxTextSize = 14
	limit.MinTextSize = UiKit.MIN_BODY_TEXT
	limit.Parent = header
end
local yours = listIn(frame, UDim2.fromOffset(8, 72), UDim2.new(0.5, -12, 0, 112))
local theirs = listIn(frame, UDim2.new(0.5, 4, 0, 72), UDim2.new(0.5, -12, 0, 112))
local theirsStroke = addStroke(theirs, UiKit.PALETTE.ROW, 1, 0.5)

local tabButtons: { [string]: TextButton } = {}
local tabOrder: { TextButton } = {}
for index, tabDef in TABS do
	local tabBtn = button(
		frame,
		tabDef[2],
		UiKit.PALETTE.ROW,
		UDim2.new(0.25, -8, 0, 44),
		UDim2.new((index - 1) / 4, 8, 0, 190)
	)
	tabBtn.TextScaled = true
	local limit = Instance.new("UITextSizeConstraint")
	limit.MaxTextSize = 14
	limit.MinTextSize = UiKit.MIN_BODY_TEXT
	limit.Parent = tabBtn
	UiKit.wireFeedback(tabBtn, "click")
	tabButtons[tabDef[1]] = tabBtn
	table.insert(tabOrder, tabBtn)
end
local inventory = listIn(frame, UDim2.fromOffset(8, 240), UDim2.new(1, -16, 1, -338))

local statusBanner = Instance.new("Frame")
statusBanner.BackgroundColor3 = UiKit.PALETTE.CARD
statusBanner.Selectable = false
statusBanner.Size = UDim2.new(1, -16, 0, 40)
statusBanner.Position = UDim2.new(0, 8, 1, -94)
statusBanner.Parent = frame
round(statusBanner)
local statusStroke = addStroke(statusBanner, UiKit.PALETTE.ROW, 1, 0.35)

local note = label(statusBanner, UDim2.new(1, -16, 1, -4), UDim2.fromOffset(8, 2))
note.TextScaled = true
note.TextTruncate = Enum.TextTruncate.AtEnd
do
	local limit = Instance.new("UITextSizeConstraint")
	limit.MaxTextSize = 14
	limit.MinTextSize = UiKit.MIN_BODY_TEXT
	limit.Parent = note
end
for _, scroller in { yours, theirs, inventory } do
	ShopCardHelper.connectScrollIntoView(scroller, false, 8)
end

local lockButton = button(
	frame,
	Strings.t("TRADE_LOCK_OFFER"),
	UiKit.PALETTE.BLUE,
	UDim2.new(0.5, -12, 0, 44),
	UDim2.new(0, 8, 1, -48)
)
lockButton.TextScaled = true
local confirmButton = button(
	frame,
	Strings.t("TRADE_LOCK_FIRST"),
	UiKit.PALETTE.ROW,
	UDim2.new(0.5, -12, 0, 44),
	UDim2.new(0.5, 4, 1, -48)
)
confirmButton.TextScaled = true
for _, btn in { lockButton, confirmButton } do
	UiKit.wireFeedback(btn, "click")
	local limit = Instance.new("UITextSizeConstraint")
	limit.MaxTextSize = 15
	limit.MinTextSize = UiKit.MIN_BODY_TEXT
	limit.Parent = btn
end

local function isShortViewport(): boolean
	local camera = Workspace.CurrentCamera
	return camera ~= nil and camera.ViewportSize.Y < 500
end

local function isCompactViewport(): boolean
	local camera = Workspace.CurrentCamera
	return camera ~= nil and IconSheet.isCompactCard(camera.ViewportSize.X)
end

local function layoutTrade()
	local short = isShortViewport()
	local scale = UiKit.textScale()
	local cancelW = if scale > 1 then 124 else (if short then 88 else 92)
	local btnH = if scale > 1 then 48 else 44
	if short then
		title.Size = UDim2.new(0.45, -16, 0, 38)
		title.Position = UDim2.fromOffset(10, 4)
		cancelButton.Size = UDim2.fromOffset(cancelW, 44)
		cancelButton.Position = UDim2.new(1, -(cancelW + 4), 0, 2)
		statusBanner.Size = UDim2.new(0.55, -(cancelW + 12), 0, 40)
		statusBanner.Position = UDim2.new(0.45, 4, 0, 4)
		local headerH = if scale > 1 then 20 else 16
		local offerH = if scale > 1 then 54 else 58
		yoursTitle.Size = UDim2.new(0.45, -14, 0, headerH)
		yoursTitle.Position = UDim2.fromOffset(8, 48)
		yours.Size = UDim2.new(0.45, -14, 0, offerH)
		yours.Position = UDim2.fromOffset(8, 48 + headerH)
		theirsTitle.Size = UDim2.new(0.45, -14, 0, headerH)
		theirsTitle.Position = UDim2.fromOffset(8, 124)
		theirs.Size = UDim2.new(0.45, -14, 0, offerH)
		theirs.Position = UDim2.fromOffset(8, 124 + headerH)
		for index, tabDef in TABS do
			local tabBtn = tabButtons[tabDef[1]]
			tabBtn.Size = UDim2.new(0.1375, -5, 0, 44)
			tabBtn.Position = UDim2.new(0.45 + (index - 1) * 0.1375, 4, 0, 48)
		end
		inventory.Size = UDim2.new(0.55, -12, 0, 102)
		inventory.Position = UDim2.new(0.45, 4, 0, 96)
		lockButton.Size = UDim2.new(0.5, -12, 0, 44)
		lockButton.Position = UDim2.new(0, 8, 1, -48)
		confirmButton.Size = UDim2.new(0.5, -12, 0, 44)
		confirmButton.Position = UDim2.new(0.5, 4, 1, -48)
	else
		title.Size = UDim2.new(1, -(cancelW + 16), 0, 40)
		title.Position = UDim2.fromOffset(12, 4)
		cancelButton.Size = UDim2.fromOffset(cancelW, btnH)
		cancelButton.Position = UDim2.new(1, -(cancelW + 6), 0, 4)
		local headerY = if scale > 1 then 54 else 50
		local headerH = if scale > 1 then 26 else 20
		local offerY = headerY + headerH + 2
		local offerH = if scale > 1 then 104 else 112
		local tabY = offerY + offerH + 6
		local invY = tabY + 50
		local bannerH = if scale > 1 then 46 else 40
		local lockBottom = btnH + 4
		local bannerBottom = lockBottom + bannerH + 4
		statusBanner.Size = UDim2.new(1, -16, 0, bannerH)
		statusBanner.Position = UDim2.new(0, 8, 1, -bannerBottom)
		yoursTitle.Size = UDim2.new(0.5, -14, 0, headerH)
		yoursTitle.Position = UDim2.fromOffset(10, headerY)
		yours.Size = UDim2.new(0.5, -12, 0, offerH)
		yours.Position = UDim2.fromOffset(8, offerY)
		theirsTitle.Size = UDim2.new(0.5, -14, 0, headerH)
		theirsTitle.Position = UDim2.new(0.5, 4, 0, headerY)
		theirs.Size = UDim2.new(0.5, -12, 0, offerH)
		theirs.Position = UDim2.new(0.5, 4, 0, offerY)
		for index, tabDef in TABS do
			local tabBtn = tabButtons[tabDef[1]]
			tabBtn.Size = UDim2.new(0.25, -8, 0, 44)
			tabBtn.Position = UDim2.new((index - 1) / 4, 8, 0, tabY)
		end
		inventory.Size = UDim2.new(1, -16, 1, -(invY + bannerBottom + 4))
		inventory.Position = UDim2.fromOffset(8, invY)
		lockButton.Size = UDim2.new(0.5, -12, 0, btnH)
		lockButton.Position = UDim2.new(0, 8, 1, -lockBottom)
		confirmButton.Size = UDim2.new(0.5, -12, 0, btnH)
		confirmButton.Position = UDim2.new(0.5, 4, 1, -lockBottom)
	end
end

-- ---- state ----
local session: any = nil
local shownAt = 0 -- os.clock() when the countdown was last set
local tab = "vehicle"
local lastTheirs = ""
local isLoading = false
local lastPartnerUserId: number? = nil
local tradeError: string? = nil
local serverMessage = ""
local pendingToken = 0
local cancelArmed = false
local partnerFlashUntil = 0
local lastFocusZone = "lock"
local lastFocusIndex = 1
local activeRetryBtn: TextButton? = nil

local render: () -> ()

local function kindOf(rows: { any }): string
	local ids = {}
	for _, row in rows do
		table.insert(ids, row.kind .. ":" .. row.id)
	end
	return table.concat(ids, ",")
end

local function updateStatusBanner(confirmInfo: TradeAuctionHelper.ConfirmState?)
	if tradeError then
		statusBanner.BackgroundColor3 = UiKit.PALETTE.CARD
		statusStroke.Color = UiKit.PALETTE.ERROR
		note.TextColor3 = UiKit.PALETTE.ERROR
		note.Text = TradeAuctionHelper.formatErrorBanner(tradeError, Strings.t("TRADE_INCOMPLETE"))
		return
	end
	local cancelState = TradeAuctionHelper.cancelPromptState(cancelArmed, session ~= nil)
	if cancelState.armed then
		statusBanner.BackgroundColor3 = UiKit.PALETTE.CARD
		statusStroke.Color = UiKit.PALETTE.WARN_TEXT
		note.TextColor3 = UiKit.PALETTE.WARN_TEXT
		note.Text = cancelState.hint
		return
	end
	if os.clock() < partnerFlashUntil then
		statusBanner.BackgroundColor3 = UiKit.PALETTE.CARD
		statusStroke.Color = UiKit.PALETTE.WARN_TEXT
		note.TextColor3 = UiKit.PALETTE.WARN_TEXT
		note.Text = Strings.t("TRADE_PARTNER_CHANGED")
		return
	end
	statusBanner.BackgroundColor3 = UiKit.PALETTE.CARD
	if serverMessage ~= "" then
		statusStroke.Color = UiKit.PALETTE.BLUE
		note.TextColor3 = UiKit.PALETTE.TEXT
		note.Text = serverMessage
	elseif confirmInfo then
		statusStroke.Color = if confirmInfo.ready then UiKit.PALETTE.GREEN else UiKit.PALETTE.ROW
		note.TextColor3 = if confirmInfo.ready
			then UiKit.PALETTE.SUCCESS_TEXT
			else UiKit.PALETTE.MUTED
		note.Text = confirmInfo.sublabel
	else
		statusStroke.Color = UiKit.PALETTE.ROW
		note.TextColor3 = UiKit.PALETTE.MUTED
		note.Text = Strings.t("TRADE_HINT_SELECT")
	end
end

local function sendOffer(rows: { any })
	if not session then
		return
	end
	cancelArmed = false
	local list = {}
	for _, row in rows do
		table.insert(list, { kind = row.kind, id = row.id })
	end
	pendingToken += 1
	local token = pendingToken
	serverMessage = "Updating offer..."
	updateStatusBanner(nil)
	Remotes.get("TradeOffer"):FireServer(session.id, list)
	task.delay(4, function()
		if pendingToken == token and frame.Visible then
			serverMessage = "Offer update timed out. Tap an item to try again."
			updateStatusBanner(nil)
		end
	end)
end

local function clear(list: ScrollingFrame)
	for _, child in list:GetChildren() do
		if child:IsA("GuiObject") then
			child:Destroy()
		end
	end
end

local function addStatusCard(
	list: ScrollingFrame,
	titleText: string,
	detailText: string,
	accentColor: Color3,
	tone: string?,
	retryLabel: string?,
	onRetry: (() -> ())?
): TextButton?
	local hasRetry = retryLabel ~= nil and onRetry ~= nil
	local compact = isCompactViewport()
	local scale = UiKit.textScale()
	local showIcon = (list == inventory) or not compact
	local isNarrowPane = (list == yours or list == theirs) and compact
	local headingH = if isNarrowPane and scale > 1 then 34 elseif scale > 1 then 26 else 20
	local detailH = if hasRetry
		then (if scale > 1 then (if compact then 48 else 38) else 28)
		else (if isNarrowPane and scale > 1 then 46 elseif scale > 1 then 36 else 26)
	local retryW = if scale > 1 then math.round(140 * scale) else 140
	local retryH = if scale > 1 then 48 else 44
	local cardH = 6 + headingH + 2 + detailH + (if hasRetry then retryH + 14 else 8)
	local card = Instance.new("Frame")
	card.Selectable = false
	card.Size = UDim2.new(1, -4, 0, cardH)
	card.BackgroundColor3 = UiKit.PALETTE.CARD
	card.Parent = list
	round(card, 6)
	addStroke(card, accentColor, 1.5, if hasRetry then 0.25 else 0.4)

	if showIcon then
		local badgeKey = TradeAuctionHelper.statusCardIcon(tone)
		local badgePos = if hasRetry then UDim2.fromOffset(8, 10) else UDim2.new(0, 8, 0.5, -18)
		IconSheet.createIconBadge(card, badgeKey, 36, badgePos, accentColor, false)
	end

	local textX = if showIcon then 52 else 8
	local textW = if showIcon then -60 else -16

	local heading = label(card, UDim2.new(1, textW, 0, headingH), UDim2.fromOffset(textX, 6))
	heading.Font = F.BOLD
	heading.TextColor3 = accentColor
	heading.TextXAlignment = Enum.TextXAlignment.Left
	heading.TextTruncate = Enum.TextTruncate.AtEnd
	heading.TextScaled = true
	heading.Text = titleText
	local hLimit = Instance.new("UITextSizeConstraint")
	hLimit.MaxTextSize = 14
	hLimit.MinTextSize = UiKit.MIN_BODY_TEXT
	hLimit.Parent = heading
	if scale > 1 then
		hLimit.MaxTextSize = UiKit.fontSize(14)
	end

	local detail =
		label(card, UDim2.new(1, textW, 0, detailH), UDim2.fromOffset(textX, 6 + headingH + 2))
	detail.TextColor3 = UiKit.PALETTE.MUTED
	detail.TextXAlignment = Enum.TextXAlignment.Left
	detail.TextTruncate = Enum.TextTruncate.AtEnd
	detail.TextScaled = true
	detail.Text = detailText
	local dLimit = Instance.new("UITextSizeConstraint")
	dLimit.MaxTextSize = 14
	dLimit.MinTextSize = UiKit.MIN_BODY_TEXT
	dLimit.Parent = detail
	if scale > 1 then
		dLimit.MaxTextSize = UiKit.fontSize(14)
	end

	if retryLabel and onRetry then
		local retryBtn = button(
			card,
			retryLabel,
			UiKit.PALETTE.BLUE,
			UDim2.fromOffset(140, 44),
			UDim2.new(0.5, -70, 1, -48)
		)
		retryBtn.Size = UDim2.fromOffset(retryW, retryH)
		retryBtn.Position = UDim2.new(0.5, -math.floor(retryW / 2), 1, -(retryH + 6))
		retryBtn.TextScaled = true
		local rLimit = Instance.new("UITextSizeConstraint")
		rLimit.MaxTextSize = 14
		rLimit.MinTextSize = UiKit.MIN_BODY_TEXT
		rLimit.Parent = retryBtn
		if scale > 1 then
			rLimit.MaxTextSize = UiKit.fontSize(14)
		end
		UiKit.wireFeedback(retryBtn, "click")
		retryBtn.Activated:Connect(onRetry)
		return retryBtn
	end
	return nil
end

local function addItemCard(
	list: ScrollingFrame,
	row: any,
	actionTag: string?,
	bgColor: Color3,
	onTap: (() -> ())?
): TextButton?
	local info = TradeAuctionHelper.classifyItem(row)
	local short = isShortViewport()
	local compact = isCompactViewport()
	local scale = UiKit.textScale()
	local isNarrowPane = (list == yours or list == theirs) and compact
	local nameH = if scale > 1
		then (if isNarrowPane then 44 else 38)
		else (if isNarrowPane then 34 else 26)
	local metaH = if scale > 1 then (if isNarrowPane then 32 else 24) else 20
	local cardHeight = math.max(if onTap then 52 else 46, 6 + nameH + 2 + metaH + 6)
	local iconSize = if short or compact then 36 else 40

	local card: GuiObject
	local tapButton: TextButton? = nil
	if onTap then
		local btn = Instance.new("TextButton")
		btn.Text = ""
		btn.AutoButtonColor = true
		btn.Selectable = true
		UiKit.wireFeedback(btn, "click")
		btn.Activated:Connect(onTap)
		card = btn
		tapButton = btn
	else
		local box = Instance.new("Frame")
		box.Selectable = false
		card = box
	end

	card.Size = UDim2.new(1, -4, 0, cardHeight)
	card.BackgroundColor3 = bgColor
	card.Parent = list
	round(card, 6)
	addStroke(card, info.borderColor, TradeAuctionHelper.rowStrokeWidth(false), 0.2)

	IconSheet.createIconBadge(
		card,
		info.iconKey,
		iconSize,
		UDim2.new(0, 6, 0.5, -iconSize / 2),
		info.borderColor,
		false
	)

	local showTag = actionTag ~= nil and not compact and not short
	local pillW = if scale > 1 then 82 else 68
	local pillH = if scale > 1 then 30 else 26
	local textX = iconSize + 12
	local textWidthOffset = -(textX + (if showTag then pillW + 14 else 8))

	local nameLbl = label(card, UDim2.new(1, textWidthOffset, 0, nameH), UDim2.fromOffset(textX, 6))
	nameLbl.Font = F.BOLD
	nameLbl.TextTruncate = Enum.TextTruncate.AtEnd
	nameLbl.TextScaled = true
	nameLbl.Text = tostring(row.name or "Item")
	local nLimit = Instance.new("UITextSizeConstraint")
	nLimit.MaxTextSize = 14
	nLimit.MinTextSize = UiKit.MIN_BODY_TEXT
	nLimit.Parent = nameLbl
	if scale > 1 then
		nLimit.MaxTextSize = UiKit.fontSize(14)
	end

	local metaLbl =
		label(card, UDim2.new(1, textWidthOffset, 0, metaH), UDim2.fromOffset(textX, 6 + nameH + 2))
	metaLbl.TextColor3 = info.borderColor
	metaLbl.TextTruncate = Enum.TextTruncate.AtEnd
	metaLbl.TextScaled = true
	metaLbl.Text = string.format("%s  \u{00B7}  %s", info.rarityLabel, info.kindTag)
	local mLimit = Instance.new("UITextSizeConstraint")
	mLimit.MaxTextSize = UiKit.MIN_BODY_TEXT
	mLimit.MinTextSize = UiKit.MIN_BODY_TEXT
	mLimit.Parent = metaLbl
	if scale > 1 then
		mLimit.MaxTextSize = UiKit.fontSize(UiKit.MIN_BODY_TEXT)
	end

	if showTag and actionTag then
		local pill = Instance.new("TextLabel")
		pill.AnchorPoint = Vector2.new(1, 0.5)
		pill.Position = UDim2.new(1, -8, 0.5, 0)
		pill.Size = UDim2.fromOffset(pillW, pillH)
		pill.BackgroundColor3 = UiKit.PALETTE.INK
		pill.BackgroundTransparency = 0.25
		pill.Font = F.BOLD
		pill.TextColor3 = UiKit.PALETTE.TEXT
		pill.TextScaled = true
		pill.TextWrapped = true
		pill.TextTruncate = Enum.TextTruncate.AtEnd
		pill.Text = actionTag
		pill.Parent = card
		round(pill, 6)
		local pLimit = Instance.new("UITextSizeConstraint")
		pLimit.MaxTextSize = UiKit.MIN_BODY_TEXT
		pLimit.MinTextSize = UiKit.MIN_BODY_TEXT
		pLimit.Parent = pill
		if scale > 1 then
			pLimit.MaxTextSize = UiKit.fontSize(UiKit.MIN_BODY_TEXT)
		end
	end

	return tapButton
end

local function wireFocusOrder(yourBtns: { TextButton }, invBtns: { TextButton })
	local activeTabBtn = tabButtons[tab] or tabOrder[1]
	local firstYour = yourBtns[1]
	local lastYour = yourBtns[#yourBtns]
	local firstInv = invBtns[1]
	local lastInv = invBtns[#invBtns]

	cancelButton.NextSelectionUp = cancelButton
	cancelButton.NextSelectionLeft = tabOrder[#tabOrder]
	cancelButton.NextSelectionRight = tabOrder[1]
	cancelButton.NextSelectionDown = firstYour or activeTabBtn

	for i, btn in yourBtns do
		btn.NextSelectionUp = if i > 1 then yourBtns[i - 1] else cancelButton
		btn.NextSelectionDown = if i < #yourBtns then yourBtns[i + 1] else activeTabBtn
		btn.NextSelectionLeft = firstInv or btn
		btn.NextSelectionRight = firstInv or activeTabBtn
	end

	for i, tabBtn in tabOrder do
		tabBtn.NextSelectionLeft = if i > 1 then tabOrder[i - 1] else cancelButton
		tabBtn.NextSelectionRight = if i < #tabOrder then tabOrder[i + 1] else cancelButton
		tabBtn.NextSelectionUp = lastYour or cancelButton
		tabBtn.NextSelectionDown = firstInv or lockButton
	end

	for i, btn in invBtns do
		btn.NextSelectionUp = if i > 1 then invBtns[i - 1] else activeTabBtn
		btn.NextSelectionDown = if i < #invBtns then invBtns[i + 1] else lockButton
		btn.NextSelectionLeft = firstYour or btn
		btn.NextSelectionRight = firstYour or btn
	end

	lockButton.NextSelectionUp = lastInv or activeTabBtn
	lockButton.NextSelectionDown = lockButton
	lockButton.NextSelectionLeft = confirmButton
	lockButton.NextSelectionRight = confirmButton

	confirmButton.NextSelectionUp = lastInv or activeTabBtn
	confirmButton.NextSelectionDown = confirmButton
	confirmButton.NextSelectionLeft = lockButton
	confirmButton.NextSelectionRight = lockButton
end

local function updateConfirmControls()
	if not session or not frame.Visible then
		return
	end
	local left = math.max(0, (session.wait or 0) - (os.clock() - shownAt))
	local state = TradeAuctionHelper.confirmState(
		session.you.locked == true,
		session.them.locked == true,
		session.you.confirmed == true,
		session.them.confirmed == true,
		left
	)
	confirmButton.Text = state.label
	if state.ready then
		confirmButton.BackgroundColor3 = UiKit.PALETTE.GREEN
		confirmButton.TextColor3 = UiKit.PALETTE.TEXT
		confirmButton.AutoButtonColor = true
	elseif state.tone == "countdown" then
		confirmButton.BackgroundColor3 = UiKit.PALETTE.AMBER
		confirmButton.TextColor3 = UiKit.PALETTE.ON_GOLD
		confirmButton.AutoButtonColor = false
	elseif state.tone == "waiting" then
		confirmButton.BackgroundColor3 = UiKit.PALETTE.BLUE
		confirmButton.TextColor3 = UiKit.PALETTE.TEXT
		confirmButton.AutoButtonColor = false
	else
		confirmButton.BackgroundColor3 = UiKit.PALETTE.ROW
		confirmButton.TextColor3 = UiKit.PALETTE.MUTED
		confirmButton.AutoButtonColor = false
	end
	updateStatusBanner(state)
end

local function openTradePending()
	pendingToken += 1
	local token = pendingToken
	isLoading = true
	tradeError = nil
	cancelArmed = false
	serverMessage = Strings.t("LOADING")
	frame.Visible = true
	render()
	task.delay(4, function()
		if pendingToken == token and isLoading and not session then
			isLoading = false
			tradeError = Strings.t("TRADE_LOAD_ERROR")
			frame.Visible = true
			render()
		end
	end)
end

local function isGamepadActive(): boolean
	local last = UserInputService:GetLastInputType()
	return UserInputService.GamepadEnabled
		or string.sub(last.Name, 1, 7) == "Gamepad"
		or last == Enum.UserInputType.Keyboard
end

local function retryTrade()
	if not session and lastPartnerUserId then
		Remotes.get("TradeRequest"):FireServer(lastPartnerUserId)
	end
	openTradePending()
end

render = function()
	clear(yours)
	clear(theirs)
	clear(inventory)
	activeRetryBtn = nil

	local cancelState = TradeAuctionHelper.cancelPromptState(cancelArmed, session ~= nil)
	cancelButton.Text = cancelState.label
	cancelButton.BackgroundColor3 = if cancelState.armed
		then UiKit.PALETTE.AMBER
		else UiKit.PALETTE.RED
	cancelButton.TextColor3 = if cancelState.armed
		then UiKit.PALETTE.ON_GOLD
		else UiKit.PALETTE.TEXT

	local yourBtns: { TextButton } = {}
	local invBtns: { TextButton } = {}

	if tradeError then
		title.Text = Strings.t("TRADE_ERROR_TITLE")
		addStatusCard(
			yours,
			Strings.t("TRADE_OFFER_UNAVAILABLE"),
			TradeAuctionHelper.formatErrorBanner(tradeError, Strings.t("TRADE_INCOMPLETE")),
			UiKit.PALETTE.ERROR,
			"error"
		)
		addStatusCard(
			theirs,
			Strings.t("TRADE_OFFER_UNAVAILABLE"),
			Strings.t("TRADE_SESSION_LOAD_FAIL"),
			UiKit.PALETTE.ERROR,
			"error"
		)
		local retryBtn = addStatusCard(
			inventory,
			Strings.t("TRADE_ERROR_TITLE"),
			TradeAuctionHelper.formatErrorBanner(tradeError, Strings.t("TRADE_INCOMPLETE")),
			UiKit.PALETTE.ERROR,
			"error",
			Strings.t("RETRY"),
			retryTrade
		)
		activeRetryBtn = retryBtn
		if retryBtn then
			table.insert(invBtns, retryBtn)
		end
		lockButton.Text = Strings.t("TRADE_LOCK_OFFER")
		lockButton.BackgroundColor3 = UiKit.PALETTE.DISABLED
		lockButton.TextColor3 = UiKit.PALETTE.MUTED
		confirmButton.Text = Strings.t("UNAVAILABLE")
		confirmButton.BackgroundColor3 = UiKit.PALETTE.DISABLED
		confirmButton.TextColor3 = UiKit.PALETTE.MUTED
		updateStatusBanner(nil)
		wireFocusOrder(yourBtns, invBtns)
		if
			frame.Visible
			and retryBtn
			and isGamepadActive()
			and not (GuiService.SelectedObject and GuiService.SelectedObject:IsDescendantOf(frame))
		then
			GuiService.SelectedObject = retryBtn
		end
		return
	end

	if not session then
		title.Text = Strings.t("TRADE_TITLE")
		for name, made in tabButtons do
			made.BackgroundColor3 = if name == tab then UiKit.PALETTE.BLUE else UiKit.PALETTE.ROW
			made.TextColor3 = UiKit.PALETTE.TEXT
		end
		if isLoading then
			addStatusCard(
				yours,
				Strings.t("LOADING"),
				Strings.t("TRADE_WAIT_SESSION"),
				UiKit.PALETTE.INFO_TEXT,
				"loading"
			)
			addStatusCard(
				theirs,
				Strings.t("LOADING"),
				Strings.t("TRADE_WAIT_PARTNER_DATA"),
				UiKit.PALETTE.INFO_TEXT,
				"loading"
			)
			addStatusCard(
				inventory,
				Strings.t("LOADING"),
				Strings.t("TRADE_FETCHING_ITEMS"),
				UiKit.PALETTE.INFO_TEXT,
				"loading"
			)
		else
			local emptyYours = TradeAuctionHelper.emptyStateText("trade", "yours")
			addStatusCard(yours, emptyYours.title, emptyYours.detail, UiKit.PALETTE.MUTED, "empty")
			local emptyTheirs = TradeAuctionHelper.emptyStateText("trade", "theirs")
			addStatusCard(
				theirs,
				emptyTheirs.title,
				emptyTheirs.detail,
				UiKit.PALETTE.MUTED,
				"empty"
			)
			local emptyInv = TradeAuctionHelper.emptyStateText("trade", tab)
			addStatusCard(inventory, emptyInv.title, emptyInv.detail, UiKit.PALETTE.MUTED, "empty")
		end
		lockButton.Text = Strings.t("TRADE_LOCK_OFFER")
		lockButton.BackgroundColor3 = UiKit.PALETTE.DISABLED
		lockButton.TextColor3 = UiKit.PALETTE.MUTED
		confirmButton.Text = Strings.t("TRADE_WAIT")
		confirmButton.BackgroundColor3 = UiKit.PALETTE.DISABLED
		confirmButton.TextColor3 = UiKit.PALETTE.MUTED
		updateStatusBanner(nil)
		wireFocusOrder(yourBtns, invBtns)
		if
			frame.Visible
			and isGamepadActive()
			and not (GuiService.SelectedObject and GuiService.SelectedObject:IsDescendantOf(frame))
		then
			GuiService.SelectedObject = tabButtons[tab] or cancelButton
		end
		return
	end

	title.Text = Strings.fmt("TRADE_WITH_FMT", tostring(session.them.name))
	yoursTitle.Text = if session.you.locked
		then Strings.t("TRADE_YOUR_OFFER_LOCKED")
		else Strings.t("TRADE_YOUR_OFFER")
	yoursTitle.TextColor3 = if session.you.locked then UiKit.PALETTE.GOLD else UiKit.PALETTE.TEXT
	theirsTitle.Text = if session.them.locked
		then Strings.fmt("TRADE_THEIR_OFFER_LOCKED_FMT", tostring(session.them.name))
		else Strings.fmt("TRADE_THEIR_OFFER_FMT", tostring(session.them.name))
	theirsTitle.TextColor3 = if session.them.locked then UiKit.PALETTE.GOLD else UiKit.PALETTE.TEXT

	for idx, row in session.you.offer do
		local btn = addItemCard(
			yours,
			row,
			Strings.t("TRADE_REMOVE_BTN"),
			UiKit.PALETTE.ROW_ACTIVE,
			function()
				lastFocusZone = "yours"
				lastFocusIndex = idx
				local rest = {}
				for _, other in session.you.offer do
					if other ~= row then
						table.insert(rest, other)
					end
				end
				sendOffer(rest)
			end
		)
		if btn then
			table.insert(yourBtns, btn)
		end
	end

	for _, row in session.them.offer do
		addItemCard(theirs, row, nil, UiKit.PALETTE.ROW, nil)
	end

	if #session.you.offer == 0 then
		local emptyYours = TradeAuctionHelper.emptyStateText("trade", "yours")
		addStatusCard(yours, emptyYours.title, emptyYours.detail, UiKit.PALETTE.MUTED, "empty")
	end
	if #session.them.offer == 0 then
		local emptyTheirs = TradeAuctionHelper.emptyStateText("trade", "theirs")
		addStatusCard(theirs, emptyTheirs.title, emptyTheirs.detail, UiKit.PALETTE.MUTED, "empty")
	end

	local offered: { [string]: boolean } = {}
	for _, row in session.you.offer do
		offered[row.kind .. ":" .. row.id] = true
	end
	for name, made in tabButtons do
		made.BackgroundColor3 = if name == tab then UiKit.PALETTE.BLUE else UiKit.PALETTE.ROW
		made.TextColor3 = UiKit.PALETTE.TEXT
	end

	local shown = 0
	for _, row in session.inventory do
		if row.kind == tab and not offered[row.kind .. ":" .. row.id] then
			shown += 1
			local cardIndex = shown
			local btn = addItemCard(
				inventory,
				row,
				Strings.t("TRADE_OFFER_BTN"),
				UiKit.PALETTE.ROW,
				function()
					lastFocusZone = "inv"
					lastFocusIndex = cardIndex
					local more = {}
					for _, other in session.you.offer do
						table.insert(more, other)
					end
					table.insert(more, row)
					sendOffer(more)
				end
			)
			if btn then
				table.insert(invBtns, btn)
			end
		end
	end
	if shown == 0 then
		local emptyInv = TradeAuctionHelper.emptyStateText("trade", tab)
		addStatusCard(inventory, emptyInv.title, emptyInv.detail, UiKit.PALETTE.MUTED, "empty")
	end

	lockButton.Text = if session.you.locked
		then Strings.t("TRADE_UNLOCK_OFFER")
		else Strings.t("TRADE_LOCK_OFFER")
	lockButton.BackgroundColor3 = if session.you.locked
		then UiKit.PALETTE.GOLD
		else UiKit.PALETTE.BLUE
	lockButton.TextColor3 = if session.you.locked then UiKit.PALETTE.ON_GOLD else UiKit.PALETTE.TEXT

	-- A changed offer from the other player flashes yellow and posts a clear text cue.
	local sig = kindOf(session.them.offer)
	if sig ~= lastTheirs then
		local hadPrev = lastTheirs ~= ""
		lastTheirs = sig
		if hadPrev then
			partnerFlashUntil = os.clock() + 1.4
			theirs.BackgroundColor3 = UiKit.PALETTE.ROW_ACTIVE
			theirsStroke.Color = UiKit.PALETTE.GOLD
			theirsStroke.Transparency = 0
			task.delay(1.0, function()
				theirs.BackgroundColor3 = UiKit.PALETTE.TRACK
				theirsStroke.Color = UiKit.PALETTE.ROW
				theirsStroke.Transparency = 0.5
			end)
		end
	end

	updateConfirmControls()
	wireFocusOrder(yourBtns, invBtns)

	if
		frame.Visible
		and isGamepadActive()
		and not (GuiService.SelectedObject and GuiService.SelectedObject:IsDescendantOf(frame))
	then
		local pick: GuiObject = lockButton
		if lastFocusZone == "inv" and #invBtns > 0 then
			pick = invBtns[math.min(lastFocusIndex, #invBtns)]
		elseif lastFocusZone == "yours" and #yourBtns > 0 then
			pick = yourBtns[math.min(lastFocusIndex, #yourBtns)]
		elseif lastFocusZone == "tab" then
			pick = tabButtons[tab] or lockButton
		elseif #invBtns > 0 then
			pick = invBtns[1]
		end
		GuiService.SelectedObject = pick
	end
end

do
	local sizeConn: RBXScriptConnection? = nil
	local function bindCamera(camera: Camera?)
		if sizeConn then
			sizeConn:Disconnect()
			sizeConn = nil
		end
		if camera then
			sizeConn = camera:GetPropertyChangedSignal("ViewportSize"):Connect(function()
				layoutTrade()
				if frame.Visible then
					render()
				end
			end)
		end
		layoutTrade()
	end
	bindCamera(Workspace.CurrentCamera)
	Workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(function()
		bindCamera(Workspace.CurrentCamera)
	end)
end

for name, made in tabButtons do
	made.Activated:Connect(function()
		tab = name
		cancelArmed = false
		lastFocusZone = "tab"
		render()
	end)
end

lockButton.Activated:Connect(function()
	if session then
		cancelArmed = false
		lastFocusZone = "lock"
		pendingToken += 1
		local token = pendingToken
		serverMessage = Strings.t("TRADE_UPDATING_LOCK")
		updateStatusBanner(nil)
		Remotes.get("TradeLock"):FireServer(session.id, not session.you.locked)
		task.delay(4, function()
			if pendingToken == token and frame.Visible then
				serverMessage = Strings.t("TRADE_LOCK_TIMEOUT")
				updateStatusBanner(nil)
			end
		end)
	end
end)

confirmButton.Activated:Connect(function()
	if not session then
		return
	end
	cancelArmed = false
	local left = math.max(0, (session.wait or 0) - (os.clock() - shownAt))
	local state = TradeAuctionHelper.confirmState(
		session.you.locked == true,
		session.them.locked == true,
		session.you.confirmed == true,
		session.them.confirmed == true,
		left
	)
	if state.ready then
		pendingToken += 1
		local token = pendingToken
		serverMessage = Strings.t("TRADE_CONFIRMING")
		updateStatusBanner(state)
		Remotes.get("TradeConfirm"):FireServer(session.id, session.version)
		task.delay(4, function()
			if pendingToken == token and frame.Visible then
				serverMessage = Strings.t("TRADE_CONFIRM_TIMEOUT")
				updateStatusBanner(nil)
			end
		end)
	else
		updateStatusBanner(state)
	end
end)

cancelButton.Activated:Connect(function()
	if not session then
		pendingToken += 1
		isLoading = false
		tradeError = nil
		cancelArmed = false
		frame.Visible = false
		return
	end
	if not cancelArmed then
		cancelArmed = true
		render()
		local armedSessionId = session.id
		task.delay(4, function()
			if cancelArmed and session and session.id == armedSessionId and frame.Visible then
				cancelArmed = false
				render()
			end
		end)
		return
	end
	cancelArmed = false
	Remotes.get("TradeCancel"):FireServer(session.id)
end)

Remotes.get("TradeState").OnClientEvent:Connect(function(new: any)
	pendingToken += 1
	isLoading = false
	cancelArmed = false
	if typeof(new) ~= "table" then
		tradeError = Strings.t("TRADE_INVALID_DATA")
		if frame.Visible then
			render()
		end
		return
	end
	if new.open == true then
		if typeof(new.error) == "string" and new.error ~= "" then
			tradeError = new.error
			frame.Visible = true
			render()
			return
		end
		if
			typeof(new.id) ~= "string"
			or typeof(new.you) ~= "table"
			or typeof(new.them) ~= "table"
			or typeof(new.inventory) ~= "table"
		then
			tradeError = Strings.t("TRADE_INCOMPLETE")
			frame.Visible = true
			render()
			return
		end
		tradeError = nil
		if typeof(new.them.userId) == "number" then
			lastPartnerUserId = new.them.userId
		end
		if not session or session.id ~= new.id then
			lastTheirs = ""
			partnerFlashUntil = 0
			serverMessage = if typeof(new.message) == "string" then new.message else ""
		elseif typeof(new.message) == "string" then
			serverMessage = new.message
		else
			serverMessage = ""
		end
		session = new
		shownAt = os.clock()
		frame.Visible = true
		render()
	else
		tradeError = nil
		if typeof(new.them.userId) == "number" then
			lastPartnerUserId = new.them.userId
		end
		session = nil
		cancelArmed = false
		serverMessage = ""
		frame.Visible = false
	end
end)

task.spawn(function()
	while true do
		task.wait(0.25)
		updateConfirmControls()
	end
end)

-- ---- an invite ----
local invite = Instance.new("Frame")
invite.BackgroundColor3 = UiKit.PALETTE.INK
invite.Selectable = false
invite.Size = UDim2.fromOffset(296, 98)
invite.AnchorPoint = Vector2.new(0.5, 0)
invite.Position = UDim2.new(0.5, 0, 0, 70)
invite.Visible = false
invite.ZIndex = 6
invite.SelectionGroup = true
invite.SelectionBehaviorUp = Enum.SelectionBehavior.Stop
invite.SelectionBehaviorDown = Enum.SelectionBehavior.Stop
invite.SelectionBehaviorLeft = Enum.SelectionBehavior.Stop
invite.SelectionBehaviorRight = Enum.SelectionBehavior.Stop
invite.Parent = gui
round(invite, 10)
local inviteStroke = addStroke(invite, UiKit.PALETTE.BLUE, 1.5, 0.25)

local inviteText = label(invite, UDim2.new(1, -16, 0, 42), UDim2.fromOffset(8, 4))
inviteText.Font = F.BOLD
inviteText.TextScaled = true
inviteText.TextTruncate = Enum.TextTruncate.AtEnd
do
	local limit = Instance.new("UITextSizeConstraint")
	limit.MaxTextSize = 15
	limit.MinTextSize = UiKit.MIN_BODY_TEXT
	limit.Parent = inviteText
end
local accept = button(
	invite,
	Strings.t("ACCEPT"),
	UiKit.PALETTE.GREEN,
	UDim2.new(0.5, -12, 0, 44),
	UDim2.fromOffset(8, 48)
)
local decline = button(
	invite,
	Strings.t("DECLINE"),
	UiKit.PALETTE.RED,
	UDim2.new(0.5, -12, 0, 44),
	UDim2.new(0.5, 4, 0, 48)
)
for _, invBtn in { accept, decline } do
	invBtn.TextScaled = true
	local invLim = Instance.new("UITextSizeConstraint")
	invLim.MaxTextSize = 15
	invLim.MinTextSize = UiKit.MIN_BODY_TEXT
	invLim.Parent = invBtn
end
UiKit.wireFeedback(accept, "click")
UiKit.wireFeedback(decline, "click")
accept.NextSelectionUp = accept
accept.NextSelectionDown = accept
accept.NextSelectionRight = decline
accept.NextSelectionLeft = decline
decline.NextSelectionUp = decline
decline.NextSelectionDown = decline
decline.NextSelectionLeft = accept
decline.NextSelectionRight = accept
local inviteId: string? = nil

local function answer(yes: boolean)
	if inviteId then
		Remotes.get("TradeReply"):FireServer(inviteId, yes)
	end
	inviteId = nil
	invite.Visible = false
	if yes then
		openTradePending()
	end
end
accept.Activated:Connect(function()
	answer(true)
end)
decline.Activated:Connect(function()
	answer(false)
end)

Remotes.get("TradeInvite").OnClientEvent:Connect(function(new: any)
	if typeof(new) ~= "table" or typeof(new.id) ~= "string" then
		return
	end
	inviteId = new.id
	if typeof(new.fromUserId) == "number" then
		lastPartnerUserId = new.fromUserId
	elseif typeof(new.from) == "string" then
		for _, other in Players:GetPlayers() do
			if other.DisplayName == new.from or other.Name == new.from then
				lastPartnerUserId = other.UserId
				break
			end
		end
	end
	inviteText.Text = Strings.fmt("TRADE_INVITE_FMT", tostring(new.from))
	invite.Visible = true
	if string.sub(UserInputService:GetLastInputType().Name, 1, 7) == "Gamepad" then
		GuiService.SelectedObject = accept
	end
	local mine = new.id
	task.delay(tonumber(new.seconds) or 30, function()
		if inviteId == mine then
			inviteId = nil
			invite.Visible = false
		end
	end)
end)

-- ---- the "Trade" prompt on other players (only a request: the server checks range and everything else) ----
local function addPrompt(other: Player, character: Model)
	if other == player then
		return
	end
	local root = character:WaitForChild("HumanoidRootPart", 10)
	if not root or not root:IsA("BasePart") then
		return
	end
	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = "TradePrompt"
	prompt.ActionText = Strings.t("TRADE_TITLE")
	prompt.ObjectText = other.DisplayName
	prompt.KeyboardKeyCode = Enum.KeyCode.T
	prompt.GamepadKeyCode = Enum.KeyCode.ButtonR1
	prompt.HoldDuration = 0
	prompt.MaxActivationDistance = 14
	prompt.RequiresLineOfSight = false
	prompt.Parent = root
	prompt.Triggered:Connect(function()
		if not session then
			lastPartnerUserId = other.UserId
			Remotes.get("TradeRequest"):FireServer(other.UserId)
		end
	end)
end

local function watch(other: Player)
	if other.Character then
		task.spawn(addPrompt, other, other.Character)
	end
	other.CharacterAdded:Connect(function(character: Model)
		addPrompt(other, character)
	end)
end

local started = false
local function start()
	if started or ReplicatedStorage:GetAttribute("TradingEnabled") ~= true then
		return
	end
	started = true
	for _, other in Players:GetPlayers() do
		watch(other)
	end
	Players.PlayerAdded:Connect(watch)
end
ReplicatedStorage:GetAttributeChangedSignal("TradingEnabled"):Connect(start)
start()

local function applyPalette()
	backdrop.BackgroundColor3 = UiKit.PALETTE.INK
	frame.BackgroundColor3 = UiKit.PALETTE.INK
	frameStroke.Color = UiKit.PALETTE.ROW_ACTIVE
	title.TextColor3 = UiKit.PALETTE.TEXT
	yours.BackgroundColor3 = UiKit.PALETTE.TRACK
	theirs.BackgroundColor3 = if os.clock() < partnerFlashUntil
		then UiKit.PALETTE.ROW_ACTIVE
		else UiKit.PALETTE.TRACK
	theirsStroke.Color = if os.clock() < partnerFlashUntil
		then UiKit.PALETTE.GOLD
		else UiKit.PALETTE.ROW
	inventory.BackgroundColor3 = UiKit.PALETTE.TRACK
	statusBanner.BackgroundColor3 = UiKit.PALETTE.CARD
	invite.BackgroundColor3 = UiKit.PALETTE.INK
	inviteStroke.Color = UiKit.PALETTE.BLUE
	inviteText.TextColor3 = UiKit.PALETTE.TEXT
	accept.BackgroundColor3 = UiKit.PALETTE.GREEN
	accept.TextColor3 = UiKit.PALETTE.TEXT
	decline.BackgroundColor3 = UiKit.PALETTE.RED
	decline.TextColor3 = UiKit.PALETTE.TEXT
	render()
end

applyPalette()
UiKit.onPaletteChanged(function()
	applyPalette()
end)

local function scaleMaxConstraint(obj: GuiObject, baseSize: number)
	local constraint = obj:FindFirstChildOfClass("UITextSizeConstraint")
	if constraint then
		constraint.MaxTextSize = if UiKit.textScale() > 1
			then UiKit.fontSize(baseSize)
			else baseSize
	end
end

local function applyTextScale()
	local bodyScaled = UiKit.fontSize(UiKit.TYPE_SCALE.BODY)
	yoursTitle.TextSize = bodyScaled
	theirsTitle.TextSize = bodyScaled
	accept.TextSize = bodyScaled
	decline.TextSize = bodyScaled
	title.TextSize = UiKit.fontSize(20)
	cancelButton.TextSize = bodyScaled
	note.TextSize = bodyScaled
	lockButton.TextSize = bodyScaled
	confirmButton.TextSize = bodyScaled
	inviteText.TextSize = bodyScaled
	scaleMaxConstraint(title, 20)
	scaleMaxConstraint(cancelButton, 14)
	scaleMaxConstraint(note, 14)
	scaleMaxConstraint(lockButton, 15)
	scaleMaxConstraint(confirmButton, 15)
	scaleMaxConstraint(inviteText, 15)
	scaleMaxConstraint(accept, 15)
	scaleMaxConstraint(decline, 15)
	local invScale = UiKit.textScale()
	local invW = if invScale > 1 then 330 else 296
	local invBtnH = if invScale > 1 then 48 else 44
	local invTxtH = if invScale > 1 then 52 else 42
	invite.Size = UDim2.fromOffset(invW, invTxtH + invBtnH + 12)
	inviteText.Size = UDim2.new(1, -16, 0, invTxtH)
	accept.Size = UDim2.new(0.5, -12, 0, invBtnH)
	accept.Position = UDim2.fromOffset(8, invTxtH + 6)
	decline.Size = UDim2.new(0.5, -12, 0, invBtnH)
	decline.Position = UDim2.new(0.5, 4, 0, invTxtH + 6)
	for _, tabBtn in tabOrder do
		tabBtn.TextSize = bodyScaled
		scaleMaxConstraint(tabBtn, 14)
	end
	layoutTrade()
	if frame.Visible then
		render()
	end
end

applyTextScale()
GuiService:GetPropertyChangedSignal("PreferredTextSize"):Connect(applyTextScale)

local function isObjectVisible(obj: GuiObject): boolean
	local cur: Instance? = obj
	while cur do
		if cur:IsA("ScreenGui") then
			return cur.Enabled
		elseif cur:IsA("GuiObject") and not cur.Visible then
			return false
		end
		cur = cur.Parent
	end
	return false
end

local priorFocus: GuiObject? = nil
local wasFrameVisible = false
local wasInviteVisible = false

local function syncDisplayOrder()
	gui.DisplayOrder = if frame.Visible or invite.Visible then 2 else 0
	backdrop.Visible = frame.Visible
	if (frame.Visible and not wasFrameVisible) or (invite.Visible and not wasInviteVisible) then
		local current = GuiService.SelectedObject
		if current and not current:IsDescendantOf(frame) and not current:IsDescendantOf(invite) then
			priorFocus = current
		end
	elseif
		((wasFrameVisible and not frame.Visible) or (wasInviteVisible and not invite.Visible))
		and not frame.Visible
		and not invite.Visible
		and isGamepadActive()
	then
		local restoreTarget = priorFocus
		priorFocus = nil
		task.defer(function()
			if
				not frame.Visible
				and not invite.Visible
				and restoreTarget
				and restoreTarget.Parent
				and (not gui.Parent or restoreTarget:IsDescendantOf(gui.Parent))
				and isObjectVisible(restoreTarget)
			then
				GuiService.SelectedObject = restoreTarget
			end
		end)
	end
	wasFrameVisible = frame.Visible
	wasInviteVisible = invite.Visible
	if not frame.Visible then
		cancelArmed = false
		if not session then
			pendingToken += 1
			isLoading = false
		end
	end
end
frame:GetPropertyChangedSignal("Visible"):Connect(syncDisplayOrder)
invite:GetPropertyChangedSignal("Visible"):Connect(syncDisplayOrder)

UiKit.enforce(gui)
UiKit.focusOnOpen(frame, function()
	return activeRetryBtn or tabButtons[tab] or lockButton
end)
UiKit.closeOnB(frame)
