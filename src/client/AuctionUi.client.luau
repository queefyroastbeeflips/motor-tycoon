--!strict
-- Auction house screen (flag auction): Buy, Sell and Mine tabs. Display only: the server checks and does everything.
-- Selling: pick a thing, change the price in the box, press Sell. Buying, selling and cancelling need a second press to confirm.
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
local action = Remotes.get("AuctionAction")

local F = UiKit.FONTS

local TAB_NAMES = { "Buy", "Sell", "Mine" }

local gui = Instance.new("ScreenGui")
gui.Name = "AuctionUi"
gui.ResetOnSpawn = false
-- Without this the panel (ZIndex 5, above the HUD) is drawn over its own rows and buttons.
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
	made.TextSize = UiKit.fontSize(UiKit.TYPE_SCALE.HEADING)
	made.TextWrapped = true
	made.TextTruncate = Enum.TextTruncate.AtEnd
	made.Text = labelText
	made.Parent = parent
	round(made)
	return made
end

local function text(parent: Instance, size: UDim2, pos: UDim2): TextLabel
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

-- Beside the Sound button; on short phone screens it goes to the right edge under Rolls.
local openButton = button(
	gui,
	"Auction",
	UiKit.PALETTE.CARD,
	UDim2.fromOffset(100, 44),
	UDim2.fromOffset(130, 290)
)
openButton.Visible = false
openButton.TextScaled = true
do
	local openLimit = Instance.new("UITextSizeConstraint")
	openLimit.MaxTextSize = UiKit.fontSize(UiKit.TYPE_SCALE.HEADING)
	openLimit.MinTextSize = UiKit.MIN_BODY_TEXT
	openLimit.Parent = openButton
end
local openButtonStroke = addStroke(openButton, UiKit.PALETTE.GOLD, 1.5, 0.35)
UiKit.wireFeedback(openButton, "click")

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
frame:GetPropertyChangedSignal("Visible"):Connect(function()
	gui.DisplayOrder = if frame.Visible then 2 else 0
	backdrop.Visible = frame.Visible
end)
round(frame, 10)
local frameStroke = addStroke(frame, UiKit.PALETTE.ROW_ACTIVE, 1.5, 0.3)
UiKit.fit(frame, 480, 420)

local title = text(frame, UDim2.new(1, -60, 0, 44), UDim2.fromOffset(12, 2))
title.Font = F.TITLE
title.Text = Strings.t("AUCTION_TITLE")
title.TextScaled = true
title.TextTruncate = Enum.TextTruncate.AtEnd
do
	local limit = Instance.new("UITextSizeConstraint")
	limit.MaxTextSize = 20
	limit.MinTextSize = UiKit.MIN_BODY_TEXT
	limit.Parent = title
end
local close = button(
	frame,
	Strings.t("CLOSE"),
	UiKit.PALETTE.RED,
	UDim2.fromOffset(44, 44),
	UDim2.new(1, -48, 0, 4)
)
close.TextScaled = true
do
	local closeLimit = Instance.new("UITextSizeConstraint")
	closeLimit.MaxTextSize = UiKit.fontSize(UiKit.TYPE_SCALE.HEADING)
	closeLimit.MinTextSize = UiKit.MIN_BODY_TEXT
	closeLimit.Parent = close
end
UiKit.wireFeedback(close, "click")

local tabs: { [string]: TextButton } = {}
local tabOrder: { TextButton } = {}
for index, name in TAB_NAMES do
	local tabBtn = button(
		frame,
		name,
		UiKit.PALETTE.ROW,
		UDim2.new(1 / 3, -10, 0, 44),
		UDim2.new((index - 1) / 3, 8, 0, 50)
	)
	tabBtn.TextScaled = true
	local limit = Instance.new("UITextSizeConstraint")
	limit.MaxTextSize = 15
	limit.MinTextSize = UiKit.MIN_BODY_TEXT
	limit.Parent = tabBtn
	UiKit.wireFeedback(tabBtn, "click")
	tabs[name] = tabBtn
	table.insert(tabOrder, tabBtn)
end

local list = Instance.new("ScrollingFrame")
list.BackgroundColor3 = UiKit.PALETTE.TRACK
list.BorderSizePixel = 0
list.Position = UDim2.fromOffset(8, 100)
list.Size = UDim2.new(1, -16, 1, -196)
list.Selectable = false
list.ClipsDescendants = true
list.CanvasSize = UDim2.new()
list.AutomaticCanvasSize = Enum.AutomaticSize.Y
list.ScrollBarThickness = 6
list.Parent = frame
ShopCardHelper.connectScrollIntoView(list, false, 8)
round(list)
do
	local pad = Instance.new("UIPadding")
	pad.PaddingTop = UDim.new(0, 4)
	pad.PaddingBottom = UDim.new(0, 12)
	pad.PaddingLeft = UDim.new(0, 4)
	pad.PaddingRight = UDim.new(0, 4)
	pad.Parent = list
	local layout = Instance.new("UIListLayout")
	layout.Padding = UDim.new(0, 6)
	layout.Parent = list
end

local statusBanner = Instance.new("Frame")
statusBanner.BackgroundColor3 = UiKit.PALETTE.CARD
statusBanner.Selectable = false
statusBanner.Size = UDim2.new(1, -16, 0, 38)
statusBanner.Position = UDim2.new(0, 8, 1, -90)
statusBanner.Parent = frame
round(statusBanner)
local statusStroke = addStroke(statusBanner, UiKit.PALETTE.ROW, 1, 0.35)

local note = text(statusBanner, UDim2.new(1, -16, 1, -4), UDim2.fromOffset(8, 2))
note.TextScaled = true
do
	local limit = Instance.new("UITextSizeConstraint")
	limit.MaxTextSize = 14
	limit.MinTextSize = UiKit.MIN_BODY_TEXT
	limit.Parent = note
end

local collect = button(
	frame,
	Strings.t("AUCTION_COLLECT"),
	UiKit.PALETTE.ROW,
	UDim2.new(1, -16, 0, 44),
	UDim2.new(0, 8, 1, -48)
)
collect.TextScaled = true
UiKit.wireFeedback(collect, "click")
do
	local limit = Instance.new("UITextSizeConstraint")
	limit.MaxTextSize = 15
	limit.MinTextSize = UiKit.MIN_BODY_TEXT
	limit.Parent = collect
end

local state: any = nil
local tab = "Buy"
local armed: string? = nil -- the row waiting for its second press
local prices: { [string]: string } = {} -- what is typed in each sell box
local isLoading = false
local errorText: string? = nil
local localError: string? = nil
local serverMessage = ""
local pendingToken = 0
local lastFocusIndex = 1
local activeRetryBtn: TextButton? = nil

local render: () -> ()

local function isShortViewport(): boolean
	local camera = Workspace.CurrentCamera
	return camera ~= nil and camera.ViewportSize.Y < 500
end

local function isCompactViewport(): boolean
	local camera = Workspace.CurrentCamera
	return camera ~= nil and IconSheet.isCompactCard(camera.ViewportSize.X)
end

local function layoutAuction()
	local camera = Workspace.CurrentCamera
	local short = camera ~= nil and camera.ViewportSize.Y < 500
	local scale = UiKit.textScale()
	local scaledOpenW = if scale > 1 then math.round(100 * scale) else 100
	local scaledOpenH = if scale > 1
		then math.max(44, math.round(44 * math.min(scale, 1.15)))
		else 44
	openButton.Size = UDim2.fromOffset(scaledOpenW, scaledOpenH)
	openButton.AnchorPoint = Vector2.new(if short then 1 else 0, 0)
	openButton.Position = if short then UDim2.new(1, -170, 0, 202) else UDim2.fromOffset(130, 290)

	local collectH = if scale > 1 then 48 else 44
	local collectBottom = collectH + 4
	if short then
		local bannerH = if scale > 1 then 36 else 26
		local bannerBottom = collectBottom + bannerH + 4
		title.Size = UDim2.new(1, -60, 0, 40)
		title.Position = UDim2.fromOffset(12, 2)
		close.Position = UDim2.new(1, -48, 0, 2)
		for index, name in TAB_NAMES do
			tabs[name].Position = UDim2.new((index - 1) / 3, 8, 0, 48)
		end
		list.Position = UDim2.fromOffset(8, 96)
		list.Size = UDim2.new(1, -16, 1, -(100 + bannerBottom))
		statusBanner.Size = UDim2.new(1, -16, 0, bannerH)
		statusBanner.Position = UDim2.new(0, 8, 1, -bannerBottom)
		collect.Size = UDim2.new(1, -16, 0, collectH)
		collect.Position = UDim2.new(0, 8, 1, -collectBottom)
	else
		local bannerH = if scale > 1 then 46 else 38
		local bannerBottom = collectBottom + bannerH + 4
		title.Size = UDim2.new(1, -60, 0, 44)
		title.Position = UDim2.fromOffset(12, 2)
		close.Position = UDim2.new(1, -48, 0, 4)
		for index, name in TAB_NAMES do
			tabs[name].Position = UDim2.new((index - 1) / 3, 8, 0, 50)
		end
		list.Position = UDim2.fromOffset(8, 100)
		list.Size = UDim2.new(1, -16, 1, -(106 + bannerBottom))
		statusBanner.Size = UDim2.new(1, -16, 0, bannerH)
		statusBanner.Position = UDim2.new(0, 8, 1, -bannerBottom)
		collect.Size = UDim2.new(1, -16, 0, collectH)
		collect.Position = UDim2.new(0, 8, 1, -collectBottom)
	end
end

local function updateBanner(armedHint: string?)
	if errorText then
		statusBanner.BackgroundColor3 = UiKit.PALETTE.CARD
		statusStroke.Color = UiKit.PALETTE.ERROR
		note.TextColor3 = UiKit.PALETTE.ERROR
		note.Text = TradeAuctionHelper.formatErrorBanner(errorText, Strings.t("AUCTION_LOAD_ERROR"))
		return
	end
	if localError then
		statusBanner.BackgroundColor3 = UiKit.PALETTE.CARD
		statusStroke.Color = UiKit.PALETTE.ERROR
		note.TextColor3 = UiKit.PALETTE.ERROR
		note.Text = localError
		return
	end
	if armedHint then
		statusBanner.BackgroundColor3 = UiKit.PALETTE.CARD
		statusStroke.Color = UiKit.PALETTE.WARN_TEXT
		note.TextColor3 = UiKit.PALETTE.WARN_TEXT
		note.Text = armedHint
		return
	end
	statusBanner.BackgroundColor3 = UiKit.PALETTE.CARD
	if serverMessage ~= "" then
		statusStroke.Color = UiKit.PALETTE.BLUE
		note.TextColor3 = UiKit.PALETTE.TEXT
		note.Text = serverMessage
	elseif tab == "Sell" then
		statusStroke.Color = UiKit.PALETTE.ROW
		note.TextColor3 = UiKit.PALETTE.MUTED
		note.Text = Strings.fmt(
			"AUCTION_FEE_HINT_FMT",
			math.floor(((state and state.fee) or 0.1) * 100 + 0.5)
		)
	else
		statusStroke.Color = UiKit.PALETTE.ROW
		note.TextColor3 = UiKit.PALETTE.MUTED
		note.Text = if tab == "Buy"
			then Strings.t("AUCTION_BUY_HINT")
			else Strings.t("AUCTION_MINE_HINT")
	end
end

local function requestOpen()
	pendingToken += 1
	local token = pendingToken
	isLoading = true
	errorText = nil
	localError = nil
	armed = nil
	serverMessage = Strings.t("AUCTION_LOADING_LISTINGS")
	action:FireServer("open")
	task.delay(4, function()
		if pendingToken == token and isLoading then
			isLoading = false
			errorText = Strings.t("AUCTION_LOAD_ERROR")
			if frame.Visible then
				render()
			end
		end
	end)
end

local function isGamepadActive(): boolean
	local last = UserInputService:GetLastInputType()
	return UserInputService.GamepadEnabled
		or string.sub(last.Name, 1, 7) == "Gamepad"
		or last == Enum.UserInputType.Keyboard
end

local function sendAction(kind: string, a: any?, b: any?, c: any?)
	pendingToken += 1
	local token = pendingToken
	localError = nil
	serverMessage = Strings.t("AUCTION_SENDING")
	updateBanner(nil)
	action:FireServer(kind, a, b, c)
	task.delay(4, function()
		if pendingToken == token and frame.Visible then
			errorText = Strings.t("AUCTION_TIMEOUT_ERROR")
			render()
		end
	end)
end

type RowControls = { box: TextBox?, go: TextButton }

local function addStatusCard(
	titleText: string,
	detailText: string,
	accentColor: Color3,
	tone: string?,
	retryLabel: string?,
	onRetry: (() -> ())?
): TextButton?
	local hasRetry = retryLabel ~= nil and onRetry ~= nil
	local short = isShortViewport()
	local compact = isCompactViewport()
	local scale = UiKit.textScale()
	local headingH = if scale > 1 then 26 else 22
	local detailH = if hasRetry
		then (if scale > 1 then (if compact then 48 else 38) else 28)
		else (if scale > 1 then (if compact then 42 else 34) else (if short then 22 else 28))
	local retryW = if scale > 1 then math.round(140 * scale) else 140
	local retryH = if scale > 1 then 48 else 44
	local boxH = 8 + headingH + 2 + detailH + (if hasRetry then retryH + 14 else 10)
	local box = Instance.new("Frame")
	box.Selectable = false
	box.Size = UDim2.new(1, -4, 0, boxH)
	box.BackgroundColor3 = UiKit.PALETTE.CARD
	box.Parent = list
	round(box, 8)
	addStroke(box, accentColor, 1.5, if hasRetry then 0.25 else 0.4)

	local badgeKey = TradeAuctionHelper.statusCardIcon(tone)
	local badgePos = if hasRetry then UDim2.fromOffset(8, 10) else UDim2.new(0, 8, 0.5, -18)
	IconSheet.createIconBadge(box, badgeKey, 36, badgePos, accentColor, false)

	local heading = text(box, UDim2.new(1, -60, 0, headingH), UDim2.fromOffset(52, 8))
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

	local detail = text(box, UDim2.new(1, -60, 0, detailH), UDim2.fromOffset(52, 8 + headingH + 2))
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
		local retry = button(
			box,
			retryLabel,
			UiKit.PALETTE.BLUE,
			UDim2.fromOffset(140, 44),
			UDim2.new(0.5, -70, 1, -48)
		)
		retry.Size = UDim2.fromOffset(retryW, retryH)
		retry.Position = UDim2.new(0.5, -math.floor(retryW / 2), 1, -(retryH + 6))
		retry.TextScaled = true
		local rLimit = Instance.new("UITextSizeConstraint")
		rLimit.MaxTextSize = 14
		rLimit.MinTextSize = UiKit.MIN_BODY_TEXT
		rLimit.Parent = retry
		if scale > 1 then
			rLimit.MaxTextSize = UiKit.fontSize(14)
		end
		UiKit.wireFeedback(retry, "click")
		retry.Activated:Connect(onRetry)
		return retry
	end
	return nil
end

local function addRow(data: any, rowIndex: number): (RowControls, string?)
	local info = TradeAuctionHelper.classifyItem(data)
	local rowMeta =
		TradeAuctionHelper.formatAuctionRow(tab, data, armed, state and state.fee or 0.1)
	local selling = tab == "Sell"
	local compact = isCompactViewport()
	local scale = UiKit.textScale()
	local btnH = if scale > 1 then 48 else 44
	local goW = if compact
		then (if scale > 1 then 152 else 120)
		else (if scale > 1 then 138 else 106)
	local boxW = if scale > 1 then 92 else 76
	local titleH = if scale > 1 then 40 else 28
	local subH = if scale > 1 then 30 else 22
	local metaH = if scale > 1 then 24 else 20
	local textBlockBottom = 6 + titleH + 2 + subH + 2 + metaH
	local rowHeight = if compact
		then (textBlockBottom + 8 + btnH + 6)
		else math.max(textBlockBottom + 6, btnH + 16)

	local holder = Instance.new("Frame")
	holder.Selectable = false
	holder.Size = UDim2.new(1, -4, 0, rowHeight)
	holder.BackgroundColor3 = if rowMeta.armed then UiKit.PALETTE.ROW_ACTIVE else UiKit.PALETTE.ROW
	holder.Parent = list
	round(holder, 8)
	local rowStroke = addStroke(
		holder,
		if rowMeta.armed then UiKit.PALETTE.GOLD else info.borderColor,
		TradeAuctionHelper.rowStrokeWidth(rowMeta.armed),
		if rowMeta.armed then 0 else 0.25
	)

	local iconSize = if compact then 40 else 44
	local iconPos = if compact then UDim2.fromOffset(8, 6) else UDim2.new(0, 8, 0.5, -22)
	IconSheet.createIconBadge(holder, info.iconKey, iconSize, iconPos, info.borderColor, false)

	local textX = if compact then 54 else 60
	local textWidthOffset = if compact
		then -62
		elseif selling then -(60 + goW + boxW + 18)
		else -(60 + goW + 14)

	local titleLbl =
		text(holder, UDim2.new(1, textWidthOffset, 0, titleH), UDim2.fromOffset(textX, 6))
	titleLbl.Font = F.BOLD
	titleLbl.TextTruncate = Enum.TextTruncate.AtEnd
	titleLbl.TextScaled = true
	titleLbl.Text = tostring(data.name or "Item")
	local tLimit = Instance.new("UITextSizeConstraint")
	tLimit.MaxTextSize = 14
	tLimit.MinTextSize = UiKit.MIN_BODY_TEXT
	tLimit.Parent = titleLbl
	if scale > 1 then
		tLimit.MaxTextSize = UiKit.fontSize(14)
	end

	local subLbl = text(
		holder,
		UDim2.new(1, textWidthOffset, 0, subH),
		UDim2.fromOffset(textX, 6 + titleH + 2)
	)
	subLbl.TextColor3 = UiKit.PALETTE.TEXT
	subLbl.TextTruncate = Enum.TextTruncate.AtEnd
	subLbl.TextScaled = true
	subLbl.Text = rowMeta.subtitle
	local sLimit = Instance.new("UITextSizeConstraint")
	sLimit.MaxTextSize = 14
	sLimit.MinTextSize = UiKit.MIN_BODY_TEXT
	sLimit.Parent = subLbl
	if scale > 1 then
		sLimit.MaxTextSize = UiKit.fontSize(14)
	end

	local metaLbl = text(
		holder,
		UDim2.new(1, textWidthOffset, 0, metaH),
		UDim2.fromOffset(textX, 6 + titleH + 2 + subH + 2)
	)
	metaLbl.TextColor3 = if rowMeta.armed then UiKit.PALETTE.GOLD else info.borderColor
	metaLbl.TextTruncate = Enum.TextTruncate.AtEnd
	metaLbl.TextScaled = true
	metaLbl.Text = if rowMeta.armed
		then "Confirm action ->"
		else string.format("%s  \u{00B7}  %s", info.rarityLabel, info.kindTag)
	local mLimit = Instance.new("UITextSizeConstraint")
	mLimit.MaxTextSize = UiKit.MIN_BODY_TEXT
	mLimit.MinTextSize = UiKit.MIN_BODY_TEXT
	mLimit.Parent = metaLbl
	if scale > 1 then
		mLimit.MaxTextSize = UiKit.fontSize(UiKit.MIN_BODY_TEXT)
	end

	local goColor = if rowMeta.armed
		then UiKit.PALETTE.AMBER
		elseif tab == "Mine" then UiKit.PALETTE.RED
		else UiKit.PALETTE.GREEN
	local goSize = if compact then UDim2.fromOffset(120, 44) else UDim2.fromOffset(106, 44)
	local goPos = if compact
		then UDim2.new(1, -(goW + 8), 1, -(btnH + 6))
		else UDim2.new(1, -(goW + 6), 0.5, -math.floor(btnH / 2))
	local go = button(holder, rowMeta.actionLabel, goColor, goSize, goPos)
	go.Size = UDim2.fromOffset(goW, btnH)
	go.TextScaled = true
	UiKit.wireFeedback(go, "click")
	if rowMeta.armed then
		go.TextColor3 = UiKit.PALETTE.ON_GOLD
	end
	local goLimit = Instance.new("UITextSizeConstraint")
	goLimit.MaxTextSize = 14
	goLimit.MinTextSize = UiKit.MIN_BODY_TEXT
	goLimit.Parent = go
	if scale > 1 then
		goLimit.MaxTextSize = UiKit.fontSize(14)
	end

	local box: TextBox? = nil
	if selling then
		local made = Instance.new("TextBox")
		made.Size = if compact
			then UDim2.new(1, -(goW + 24), 0, btnH)
			else UDim2.fromOffset(boxW, btnH)
		made.Position = if compact
			then UDim2.new(0, 8, 1, -(btnH + 6))
			else UDim2.new(1, -(goW + boxW + 12), 0.5, -math.floor(btnH / 2))
		made.BackgroundColor3 = UiKit.PALETTE.INK
		made.TextColor3 = UiKit.PALETTE.TEXT
		made.PlaceholderColor3 = UiKit.PALETTE.MUTED
		made.PlaceholderText = Strings.t("AUCTION_PRICE_PLACEHOLDER")
		made.Font = F.BOLD
		made.TextSize = UiKit.fontSize(UiKit.TYPE_SCALE.BODY)
		made.ClearTextOnFocus = false
		made.Text = prices[data.id]
			or tostring(math.clamp(data.value or data.low or 0, data.low or 0, data.high or 0))
		made.Parent = holder
		round(made, 6)
		local boxStroke = addStroke(made, UiKit.PALETTE.ROW_ACTIVE, 1, 0.35)
		made:GetPropertyChangedSignal("Text"):Connect(function()
			prices[data.id] = made.Text
			boxStroke.Color = UiKit.PALETTE.ROW_ACTIVE
			if armed == data.id then
				armed = nil
				holder.BackgroundColor3 = UiKit.PALETTE.ROW
				rowStroke.Color = info.borderColor
				rowStroke.Thickness = TradeAuctionHelper.rowStrokeWidth(false)
				rowStroke.Transparency = 0.25
				metaLbl.TextColor3 = info.borderColor
				metaLbl.Text = string.format("%s  \u{00B7}  %s", info.rarityLabel, info.kindTag)
				go.Text = Strings.t("AUCTION_SELL_BTN")
				go.BackgroundColor3 = UiKit.PALETTE.GREEN
				go.TextColor3 = UiKit.PALETTE.TEXT
				updateBanner(nil)
			end
		end)
		box = made
	end

	go.Activated:Connect(function()
		lastFocusIndex = rowIndex
		if tab == "Sell" then
			local checkResult = TradeAuctionHelper.validateSellPrice(
				if box then box.Text else "",
				data.low or 0,
				data.high or 0
			)
			if not checkResult.valid then
				armed = nil
				localError = checkResult.errorText
				render()
				return
			end
			if armed ~= data.id then
				armed = data.id
				localError = nil
				render()
				return
			end
			armed = nil
			sendAction("list", data.kind, data.id, checkResult.price)
		else
			if armed ~= data.id then
				armed = data.id
				localError = nil
				render()
				return
			end
			armed = nil
			if tab == "Buy" then
				sendAction("buy", data.sellerId, data.id)
			else
				sendAction("cancel", data.id)
			end
		end
	end)

	return { box = box, go = go }, rowMeta.actionHint
end

local function wireFocusOrder(rowControls: { RowControls }, retryBtn: TextButton?)
	local activeTab = tabs[tab] or tabOrder[1]
	local firstRow = rowControls[1]
	local lastRow = rowControls[#rowControls]
	local firstControl: GuiObject? = retryBtn
		or (if firstRow then (firstRow.box or firstRow.go) else nil)

	close.NextSelectionUp = close
	close.NextSelectionLeft = tabOrder[#tabOrder]
	close.NextSelectionRight = tabOrder[1]
	close.NextSelectionDown = activeTab

	for i, tabBtn in tabOrder do
		tabBtn.NextSelectionLeft = if i > 1 then tabOrder[i - 1] else close
		tabBtn.NextSelectionRight = if i < #tabOrder then tabOrder[i + 1] else close
		tabBtn.NextSelectionUp = close
		tabBtn.NextSelectionDown = firstControl or collect
	end

	if retryBtn then
		retryBtn.NextSelectionUp = activeTab
		retryBtn.NextSelectionDown = collect
		retryBtn.NextSelectionLeft = retryBtn
		retryBtn.NextSelectionRight = retryBtn
	end

	for i, ctrl in rowControls do
		local prev = rowControls[i - 1]
		local nxt = rowControls[i + 1]
		if ctrl.box then
			ctrl.box.NextSelectionUp = if prev then (prev.box or prev.go) else activeTab
			ctrl.box.NextSelectionDown = if nxt then (nxt.box or nxt.go) else collect
			ctrl.box.NextSelectionLeft = ctrl.go
			ctrl.box.NextSelectionRight = ctrl.go

			ctrl.go.NextSelectionUp = if prev then prev.go else activeTab
			ctrl.go.NextSelectionDown = if nxt then nxt.go else collect
			ctrl.go.NextSelectionLeft = ctrl.box
			ctrl.go.NextSelectionRight = ctrl.box
		else
			ctrl.go.NextSelectionUp = if prev then prev.go else activeTab
			ctrl.go.NextSelectionDown = if nxt then nxt.go else collect
			ctrl.go.NextSelectionLeft = ctrl.go
			ctrl.go.NextSelectionRight = ctrl.go
		end
	end

	collect.NextSelectionUp = retryBtn or (if lastRow then lastRow.go else activeTab)
	collect.NextSelectionDown = collect
	collect.NextSelectionLeft = collect
	collect.NextSelectionRight = collect
end

render = function()
	for _, child in list:GetChildren() do
		if child:IsA("GuiObject") then
			child:Destroy()
		end
	end
	for name, made in tabs do
		made.BackgroundColor3 = if name == tab then UiKit.PALETTE.BLUE else UiKit.PALETTE.ROW
		made.TextColor3 = UiKit.PALETTE.TEXT
	end

	local rowControls: { RowControls } = {}
	local retryBtn: TextButton? = nil
	local activeArmedHint: string? = nil
	activeRetryBtn = nil

	if errorText then
		retryBtn = addStatusCard(
			Strings.t("AUCTION_LOAD_ERROR_TITLE"),
			TradeAuctionHelper.formatErrorBanner(errorText, Strings.t("AUCTION_LOAD_ERROR")),
			UiKit.PALETTE.ERROR,
			"error",
			Strings.t("RETRY"),
			function()
				requestOpen()
				render()
			end
		)
		activeRetryBtn = retryBtn
	elseif isLoading and not state then
		addStatusCard(
			Strings.t("LOADING"),
			Strings.t("AUCTION_FETCHING"),
			UiKit.PALETTE.INFO_TEXT,
			"loading"
		)
	elseif not state then
		local emptyState = TradeAuctionHelper.emptyStateText("auction", tab)
		addStatusCard(emptyState.title, emptyState.detail, UiKit.PALETTE.MUTED, "empty")
	else
		local rows = if tab == "Buy"
			then state.buy
			elseif tab == "Sell" then state.sell
			else state.mine
		for idx, data in rows do
			local controls, hint = addRow(data, idx)
			table.insert(rowControls, controls)
			if hint then
				activeArmedHint = hint
			end
		end
		if #rows == 0 then
			local emptyState = TradeAuctionHelper.emptyStateText("auction", tab)
			addStatusCard(emptyState.title, emptyState.detail, UiKit.PALETTE.MUTED, "empty")
		end
		local due = state.due or 0
		collect.Text = if due > 0
			then Strings.fmt("AUCTION_COLLECT_DUE_FMT", UiKit.money(due))
			else Strings.t("AUCTION_COLLECT_NONE")
		collect.AutoButtonColor = due > 0
		collect.BackgroundColor3 = if due > 0 then UiKit.PALETTE.GREEN else UiKit.PALETTE.DISABLED
		collect.TextColor3 = if due > 0 then UiKit.PALETTE.TEXT else UiKit.PALETTE.MUTED
	end

	updateBanner(activeArmedHint)
	wireFocusOrder(rowControls, retryBtn)

	if
		frame.Visible
		and isGamepadActive()
		and not (GuiService.SelectedObject and GuiService.SelectedObject:IsDescendantOf(frame))
	then
		local pick: GuiObject = tabs[tab]
		if retryBtn then
			pick = retryBtn
		elseif #rowControls > 0 then
			local idx = math.min(lastFocusIndex, #rowControls)
			pick = rowControls[idx].go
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
				layoutAuction()
				if frame.Visible then
					render()
				end
			end)
		end
		layoutAuction()
	end
	bindCamera(Workspace.CurrentCamera)
	Workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(function()
		bindCamera(Workspace.CurrentCamera)
	end)
end

for name, made in tabs do
	made.Activated:Connect(function()
		tab = name
		armed = nil
		localError = nil
		serverMessage = ""
		lastFocusIndex = 1
		render()
	end)
end

collect.Activated:Connect(function()
	if state and (state.due or 0) > 0 then
		armed = nil
		sendAction("collect")
	else
		localError = nil
		serverMessage = Strings.t("AUCTION_NOTHING_TO_COLLECT")
		updateBanner(nil)
	end
end)

close.Activated:Connect(function()
	armed = nil
	frame.Visible = false
end)

openButton.Activated:Connect(function()
	if frame.Visible then
		armed = nil
		frame.Visible = false
	else
		frame.Visible = true
		requestOpen()
		render()
	end
end)

Remotes.get("AuctionState").OnClientEvent:Connect(function(new: any)
	pendingToken += 1
	isLoading = false
	localError = nil
	if typeof(new) ~= "table" then
		errorText = Strings.t("AUCTION_INVALID_DATA")
		if frame.Visible then
			render()
		end
		return
	end
	if typeof(new.error) == "string" and new.error ~= "" then
		errorText = new.error
		if frame.Visible then
			render()
		end
		return
	end
	if typeof(new.buy) ~= "table" or typeof(new.sell) ~= "table" or typeof(new.mine) ~= "table" then
		errorText = Strings.t("AUCTION_INCOMPLETE_DATA")
		if frame.Visible then
			render()
		end
		return
	end
	errorText = nil
	state = new
	armed = nil
	if new.open == true then
		serverMessage = new.message or ""
		frame.Visible = true
	elseif new.message ~= nil then
		serverMessage = new.message
	else
		serverMessage = ""
	end
	render()
end)

local function applyPalette()
	backdrop.BackgroundColor3 = UiKit.PALETTE.INK
	openButton.BackgroundColor3 = UiKit.PALETTE.CARD
	openButton.TextColor3 = UiKit.PALETTE.TEXT
	openButtonStroke.Color = UiKit.PALETTE.GOLD
	frame.BackgroundColor3 = UiKit.PALETTE.INK
	frameStroke.Color = UiKit.PALETTE.ROW_ACTIVE
	title.TextColor3 = UiKit.PALETTE.TEXT
	close.BackgroundColor3 = UiKit.PALETTE.RED
	close.TextColor3 = UiKit.PALETTE.TEXT
	list.BackgroundColor3 = UiKit.PALETTE.TRACK
	statusBanner.BackgroundColor3 = UiKit.PALETTE.CARD
	if not state then
		collect.BackgroundColor3 = UiKit.PALETTE.ROW
		collect.TextColor3 = UiKit.PALETTE.TEXT
	end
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
	local headingScaled = UiKit.fontSize(UiKit.TYPE_SCALE.HEADING)
	local bodyScaled = UiKit.fontSize(UiKit.TYPE_SCALE.BODY)
	openButton.TextSize = headingScaled
	close.TextSize = headingScaled
	title.TextSize = UiKit.fontSize(20)
	note.TextSize = bodyScaled
	collect.TextSize = bodyScaled
	scaleMaxConstraint(openButton, UiKit.TYPE_SCALE.HEADING)
	scaleMaxConstraint(close, UiKit.TYPE_SCALE.HEADING)
	scaleMaxConstraint(title, 20)
	scaleMaxConstraint(note, 14)
	scaleMaxConstraint(collect, 15)
	for _, tabBtn in tabOrder do
		tabBtn.TextSize = bodyScaled
		scaleMaxConstraint(tabBtn, 15)
	end
	layoutAuction()
	if frame.Visible then
		render()
	end
end

applyTextScale()
GuiService:GetPropertyChangedSignal("PreferredTextSize"):Connect(applyTextScale)

local function showButton()
	openButton.Visible = ReplicatedStorage:GetAttribute("AuctionActive") == true
	if not openButton.Visible then
		armed = nil
		frame.Visible = false
	end
end
ReplicatedStorage:GetAttributeChangedSignal("AuctionActive"):Connect(showButton)
showButton()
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
frame:GetPropertyChangedSignal("Visible"):Connect(function()
	if frame.Visible then
		local current = GuiService.SelectedObject
		if current and not current:IsDescendantOf(frame) then
			priorFocus = current
		end
	elseif isGamepadActive() then
		local restoreTarget = priorFocus
		priorFocus = nil
		task.defer(function()
			if not frame.Visible then
				if
					restoreTarget
					and restoreTarget.Parent
					and (not gui.Parent or restoreTarget:IsDescendantOf(gui.Parent))
					and isObjectVisible(restoreTarget)
				then
					GuiService.SelectedObject = restoreTarget
				elseif openButton.Visible then
					GuiService.SelectedObject = openButton
				end
			end
		end)
	end
end)

UiKit.enforce(gui)
UiKit.closeOnB(frame)
UiKit.focusOnOpen(frame, function()
	return activeRetryBtn or tabs[tab]
end)
