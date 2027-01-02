--!strict
-- Convoy screen (Convoys v2 UI, flag convoyV2). Display only: listens to ConvoyState (server -> client) and stays
-- completely hidden when no order is open and no receipt is pending.
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Remotes = require(Shared:WaitForChild("Remotes"))
local ConvoyHelper = require(script.Parent:WaitForChild("ConvoyHelper"))
local ShopCardHelper = require(script.Parent:WaitForChild("ShopCardHelper"))
local Strings = require(script.Parent:WaitForChild("Strings"))
local UiKit = require(script.Parent:WaitForChild("UiKit"))

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

type OrderLine = {
	material: string,
	name: string,
	qty: number,
	delivered: number,
	unitWeight: number,
}

type OpenOrder = {
	lines: { OrderLine },
	orderWeight: number,
	deliveredWeight: number,
	reward: number,
	bonusNow: number,
	bonusMax: number,
	secondsLeft: number,
	contributors: number,
	yourWeight: number,
	yourPercent: number,
	receivedAt: number,
}

type ReceiptRow = {
	userId: number,
	name: string,
	weight: number,
	percent: number,
	amount: number,
	leftEarly: boolean,
}

type Receipt = {
	complete: boolean,
	total: number,
	bonus: number,
	rows: { ReceiptRow },
}

local F = UiKit.FONTS

local function scaledSize(base: number): number
	return UiKit.fontSize(base)
end

local function asNumber(value: unknown, fallback: number): number
	if typeof(value) == "number" and value == value then
		return value
	end
	return fallback
end

local function asString(value: unknown, fallback: string): string
	if typeof(value) == "string" then
		return value
	end
	return fallback
end

local function formatClock(seconds: number): string
	local clamped = math.max(0, math.floor(seconds + 0.5))
	return string.format("%d:%02d", clamped // 60, clamped % 60)
end

local function timerColor(seconds: number): Color3
	if seconds <= 0 then
		return UiKit.PALETTE.RED
	elseif seconds < 60 then
		return UiKit.PALETTE.AMBER
	end
	return UiKit.PALETTE.TEXT
end

local function round(parent: Instance, radius: number)
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, radius)
	corner.Parent = parent
end

local function goldEdge(parent: Instance, transparency: number): UIStroke
	local stroke = Instance.new("UIStroke")
	stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	stroke.Color = UiKit.PALETTE.GOLD
	stroke.Transparency = transparency
	stroke.Thickness = 1.5
	stroke.Parent = parent
	return stroke
end

local function makeLabel(
	parent: Instance,
	size: UDim2,
	pos: UDim2,
	baseTextSize: number,
	font: Enum.Font,
	color: Color3,
	alignX: Enum.TextXAlignment?
): TextLabel
	local lbl = Instance.new("TextLabel")
	lbl.BackgroundTransparency = 1
	lbl.Size = size
	lbl.Position = pos
	lbl.Font = font
	lbl.TextSize = scaledSize(baseTextSize)
	lbl.TextColor3 = color
	lbl.TextXAlignment = alignX or Enum.TextXAlignment.Left
	lbl.TextTruncate = Enum.TextTruncate.AtEnd
	lbl.Text = ""
	lbl.Parent = parent
	return lbl
end

local function makeButton(
	parent: Instance,
	labelText: string,
	color: Color3,
	size: UDim2,
	pos: UDim2
): TextButton
	local btn = Instance.new("TextButton")
	btn.Size = size
	btn.Position = pos
	btn.BackgroundColor3 = color
	btn.TextColor3 = UiKit.PALETTE.TEXT
	btn.Font = F.BOLD
	btn.TextSize = scaledSize(15)
	btn.TextWrapped = true
	btn.TextTruncate = Enum.TextTruncate.AtEnd
	btn.Text = labelText
	btn.Parent = parent
	round(btn, 8)
	return btn
end

-- ---- ScreenGui & Compact HUD Chip ----
local gui = Instance.new("ScreenGui")
gui.Name = "ConvoyUi"
gui.ResetOnSpawn = false
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.Parent = playerGui

local hudChip = Instance.new("TextButton")
hudChip.Name = "ConvoyChip"
hudChip.BackgroundColor3 = UiKit.PALETTE.INK
hudChip.BackgroundTransparency = 0.08
hudChip.AutoButtonColor = true
hudChip.Text = ""
hudChip.Visible = false
hudChip.AnchorPoint = Vector2.new(1, 0)
hudChip.Position = UDim2.new(1, -14, 0, 56)
hudChip.Size = UDim2.fromOffset(172, 48)
hudChip.Parent = gui
UiKit.wireFeedback(hudChip, "click")
round(hudChip, 10)
local chipStroke = goldEdge(hudChip, 0.4)

local chipTop = makeLabel(
	hudChip,
	UDim2.new(1, -16, 0, 20),
	UDim2.fromOffset(8, 4),
	14,
	Enum.Font.GothamBold,
	UiKit.PALETTE.TEXT
)
chipTop.TextScaled = true
do
	local chipTopLim = Instance.new("UITextSizeConstraint")
	chipTopLim.MinTextSize = UiKit.MIN_BODY_TEXT
	chipTopLim.MaxTextSize = scaledSize(14)
	chipTopLim.Parent = chipTop
end
local chipBottom = makeLabel(
	hudChip,
	UDim2.new(1, -16, 0, 18),
	UDim2.fromOffset(8, 22),
	UiKit.MIN_BODY_TEXT,
	Enum.Font.GothamMedium,
	UiKit.PALETTE.GOLD
)
chipBottom.TextScaled = true
do
	local chipLim = Instance.new("UITextSizeConstraint")
	chipLim.MinTextSize = UiKit.MIN_BODY_TEXT
	chipLim.MaxTextSize = scaledSize(UiKit.MIN_BODY_TEXT)
	chipLim.Parent = chipBottom
end
local chipTrack = Instance.new("Frame")
chipTrack.BackgroundColor3 = UiKit.PALETTE.TRACK
chipTrack.BorderSizePixel = 0
chipTrack.Position = UDim2.new(0, 8, 1, -7)
chipTrack.Size = UDim2.new(1, -16, 0, 4)
chipTrack.Parent = hudChip
round(chipTrack, 2)

local chipFill = Instance.new("Frame")
chipFill.BackgroundColor3 = UiKit.PALETTE.BLUE
chipFill.BorderSizePixel = 0
chipFill.Size = UDim2.fromScale(0, 1)
chipFill.Parent = chipTrack
round(chipFill, 2)

-- ---- Main Convoy Panel & Modal Backdrop ----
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

local panel = Instance.new("Frame")
panel.Name = "ConvoyPanel"
panel.BackgroundColor3 = UiKit.PALETTE.INK
panel.Selectable = false
panel.Visible = false
panel.ZIndex = 5
panel.Parent = gui
round(panel, 12)
local panelStroke = goldEdge(panel, 0.45)
UiKit.fit(panel, ConvoyHelper.PANEL_MAX_W, ConvoyHelper.PANEL_MAX_H)

local titleLabel = makeLabel(
	panel,
	UDim2.new(1, -64, 0, 40),
	UDim2.fromOffset(14, 4),
	19,
	Enum.Font.GothamBold,
	UiKit.PALETTE.TEXT
)
titleLabel.TextWrapped = true
titleLabel.TextScaled = true
do
	local titleLim = Instance.new("UITextSizeConstraint")
	titleLim.MinTextSize = UiKit.MIN_BODY_TEXT
	titleLim.MaxTextSize = scaledSize(19)
	titleLim.Parent = titleLabel
end
local closeButton =
	makeButton(panel, "X", UiKit.PALETTE.RED, UDim2.fromOffset(44, 44), UDim2.new(1, -48, 0, 2))
UiKit.wireFeedback(closeButton, "click")

local summaryCard = Instance.new("Frame")
summaryCard.BackgroundColor3 = UiKit.PALETTE.CARD
summaryCard.BorderSizePixel = 0
summaryCard.Selectable = false
summaryCard.Position = UDim2.fromOffset(10, 50)
summaryCard.Size = UDim2.new(1, -20, 0, 76)
summaryCard.Parent = panel
round(summaryCard, 10)

local sumTopLeft = makeLabel(
	summaryCard,
	UDim2.new(0.56, -12, 0, 32),
	UDim2.fromOffset(10, 4),
	14,
	Enum.Font.GothamBold,
	UiKit.PALETTE.TEXT
)
local sumTopRight = makeLabel(
	summaryCard,
	UDim2.new(0.44, -10, 0, 32),
	UDim2.new(0.56, 0, 0, 4),
	14,
	Enum.Font.GothamBold,
	UiKit.PALETTE.GOLD,
	Enum.TextXAlignment.Right
)
local sumBottomLeft = makeLabel(
	summaryCard,
	UDim2.new(0.5, -10, 0, 34),
	UDim2.fromOffset(10, 38),
	14,
	Enum.Font.GothamMedium,
	UiKit.PALETTE.MUTED
)
local sumBottomRight = makeLabel(
	summaryCard,
	UDim2.new(0.5, -10, 0, 34),
	UDim2.new(0.5, 0, 0, 38),
	14,
	Enum.Font.GothamMedium,
	UiKit.PALETTE.TEXT,
	Enum.TextXAlignment.Right
)
for _, sumLbl in { sumTopLeft, sumTopRight, sumBottomLeft, sumBottomRight } do
	sumLbl.TextWrapped = true
	sumLbl.TextScaled = true
	local sumLim = Instance.new("UITextSizeConstraint")
	sumLim.MinTextSize = UiKit.MIN_BODY_TEXT
	sumLim.MaxTextSize = scaledSize(14)
	sumLim.Parent = sumLbl
end

local scrollList = Instance.new("ScrollingFrame")
scrollList.BackgroundTransparency = 1
scrollList.BorderSizePixel = 0
scrollList.ClipsDescendants = true
scrollList.Position = UDim2.fromOffset(10, 134)
scrollList.Size = UDim2.new(1, -20, 1, -172)
scrollList.CanvasSize = UDim2.new()
scrollList.AutomaticCanvasSize = Enum.AutomaticSize.Y
scrollList.ScrollBarThickness = 6
scrollList.Selectable = false
scrollList.Parent = panel

local listLayout = Instance.new("UIListLayout")
listLayout.Padding = UDim.new(0, 6)
listLayout.SortOrder = Enum.SortOrder.LayoutOrder
listLayout.Parent = scrollList
local scrollPad = Instance.new("UIPadding")
scrollPad.PaddingBottom = UDim.new(0, 12)
scrollPad.Parent = scrollList
ShopCardHelper.connectScrollIntoView(scrollList, false, 8)

local footerLabel = makeLabel(
	panel,
	UDim2.new(1, -20, 0, 28),
	UDim2.new(0, 10, 1, -34),
	14,
	Enum.Font.GothamMedium,
	UiKit.PALETTE.MUTED,
	Enum.TextXAlignment.Center
)
footerLabel.TextWrapped = true
footerLabel.TextScaled = true
do
	local footerLim = Instance.new("UITextSizeConstraint")
	footerLim.MinTextSize = UiKit.MIN_BODY_TEXT
	footerLim.MaxTextSize = scaledSize(14)
	footerLim.Parent = footerLabel
end

local receiptFooter = Instance.new("Frame")
receiptFooter.Name = "ReceiptFooter"
receiptFooter.BackgroundTransparency = 1
receiptFooter.BorderSizePixel = 0
receiptFooter.Selectable = false
receiptFooter.Position = UDim2.new(0, 10, 1, -56)
receiptFooter.Size = UDim2.new(1, -20, 0, 48)
receiptFooter.Visible = false
receiptFooter.Parent = panel

local doneButton = makeButton(
	receiptFooter,
	Strings.t("CONVOY_DONE"),
	UiKit.PALETTE.GREEN,
	UDim2.fromOffset(180, 44),
	UDim2.new(0.5, -90, 0.5, -22)
)
doneButton.TextScaled = true
do
	local doneLim = Instance.new("UITextSizeConstraint")
	doneLim.MinTextSize = UiKit.MIN_BODY_TEXT
	doneLim.MaxTextSize = scaledSize(15)
	doneLim.Parent = doneButton
end
doneButton.Visible = false
UiKit.wireFeedback(doneButton, "click")

-- ---- Responsive Phone & Panel Layout ----
local isPhoneChip = UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled
local currentViewMode: ConvoyHelper.ViewMode = "order"
local currentRowCount = 0

local function updateModalFocusLinks()
	closeButton.NextSelectionUp = closeButton
	closeButton.NextSelectionLeft = closeButton
	closeButton.NextSelectionRight = closeButton
	doneButton.NextSelectionUp = closeButton
	doneButton.NextSelectionDown = doneButton
	doneButton.NextSelectionLeft = doneButton
	doneButton.NextSelectionRight = doneButton
	if currentViewMode == "receipt" and doneButton.Visible then
		closeButton.NextSelectionDown = doneButton
	else
		closeButton.NextSelectionDown = closeButton
		if panel.Visible and GuiService.SelectedObject == doneButton then
			GuiService.SelectedObject = closeButton
		end
	end
end

local function applyPanelLayout(mode: ConvoyHelper.ViewMode, rowCount: number?)
	currentViewMode = mode
	if typeof(rowCount) == "number" then
		currentRowCount = rowCount
	end

	local camera = Workspace.CurrentCamera
	local viewport = if camera then camera.ViewportSize else Vector2.new(1920, 1080)
	local absSize = panel.AbsoluteSize
	local layout = if absSize.X > 0 and absSize.Y > 0
		then ConvoyHelper.computeForPanelSize(
			mode,
			absSize.X,
			absSize.Y,
			currentRowCount,
			viewport.X,
			viewport.Y
		)
		else ConvoyHelper.computeLayout(mode, viewport.X, viewport.Y, currentRowCount)

	summaryCard.Position = UDim2.fromOffset(layout.sidePadding, layout.summaryTop)
	summaryCard.Size = UDim2.new(1, -layout.sidePadding * 2, 0, layout.summaryHeight)

	scrollList.ClipsDescendants = layout.clipsDescendants
	scrollList.Position = UDim2.fromOffset(layout.sidePadding, layout.scrollListTop)
	scrollList.Size = UDim2.new(1, -layout.sidePadding * 2, 1, -layout.scrollListBottomTrim)

	if mode == "receipt" then
		footerLabel.Visible = false
		receiptFooter.Visible = true
		receiptFooter.Position =
			UDim2.new(0, layout.sidePadding, 1, -(layout.footerHeight + layout.footerBottomPad))
		receiptFooter.Size = UDim2.new(1, -layout.sidePadding * 2, 0, layout.footerHeight)
		doneButton.Visible = layout.doneVisible
		doneButton.Size = UDim2.fromOffset(layout.doneWidth, layout.doneHeight)
		doneButton.Position = UDim2.new(
			0.5,
			-math.floor(layout.doneWidth / 2),
			0.5,
			-math.floor(layout.doneHeight / 2)
		)
	else
		footerLabel.Visible = true
		footerLabel.Position =
			UDim2.new(0, layout.sidePadding, 1, -(layout.footerHeight + layout.footerBottomPad))
		footerLabel.Size = UDim2.new(1, -layout.sidePadding * 2, 0, layout.footerHeight)
		receiptFooter.Visible = false
		doneButton.Visible = false
	end
	updateModalFocusLinks()
end

panel:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
	applyPanelLayout(currentViewMode)
end)

local function bindCameraLayout(camera: Camera)
	local function layout()
		local short = camera.ViewportSize.Y < 500
		if short then
			-- Sit below Minimap (100px) + ExploredLabel on landscape phones without overlapping CarryHud (266..296).
			hudChip.Position = UDim2.new(1, -14, 0, 152)
			hudChip.Size = UDim2.fromOffset(148, 46)
		else
			-- Sit below Minimap + ExploredLabel in the top-right column.
			hudChip.Position = UDim2.new(1, -14, 0, if isPhoneChip then 184 else 234)
			hudChip.Size = UDim2.fromOffset(172, 48)
		end
		applyPanelLayout(currentViewMode)
	end
	camera:GetPropertyChangedSignal("ViewportSize"):Connect(layout)
	layout()
end

if Workspace.CurrentCamera then
	bindCameraLayout(Workspace.CurrentCamera)
end
Workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(function()
	if Workspace.CurrentCamera then
		bindCameraLayout(Workspace.CurrentCamera)
	end
end)

-- ---- State & Sanitization ----
local openOrder: OpenOrder? = nil
local pendingReceipt: Receipt? = nil

local function parseOpenOrder(raw: { [any]: any }): OpenOrder
	local lines: { OrderLine } = {}
	if typeof(raw.lines) == "table" then
		for _, entry in raw.lines :: { any } do
			if typeof(entry) == "table" then
				local material = asString(entry.material, "")
				local name = asString(entry.name, if material ~= "" then material else "Material")
				local qty = math.max(0, asNumber(entry.qty, 0))
				local delivered = math.max(0, asNumber(entry.delivered, 0))
				local unitWeight = math.max(0, asNumber(entry.unitWeight, 0))
				table.insert(lines, {
					material = material,
					name = name,
					qty = qty,
					delivered = delivered,
					unitWeight = unitWeight,
				})
			end
		end
	end

	return {
		lines = lines,
		orderWeight = math.max(0, asNumber(raw.orderWeight, 0)),
		deliveredWeight = math.max(0, asNumber(raw.deliveredWeight, 0)),
		reward = math.max(0, asNumber(raw.reward, 0)),
		bonusNow = math.max(0, asNumber(raw.bonusNow, 0)),
		bonusMax = math.max(0, asNumber(raw.bonusMax, 0)),
		secondsLeft = math.max(0, asNumber(raw.secondsLeft, 0)),
		contributors = math.max(0, asNumber(raw.contributors, 0)),
		yourWeight = math.max(0, asNumber(raw.yourWeight, 0)),
		yourPercent = math.max(0, asNumber(raw.yourPercent, 0)),
		receivedAt = os.clock(),
	}
end

local function parseReceipt(raw: { [any]: any }): Receipt
	local rows: { ReceiptRow } = {}
	if typeof(raw.rows) == "table" then
		for _, entry in raw.rows :: { any } do
			if typeof(entry) == "table" then
				local leftEarly = entry.leftEarly == true
				table.insert(rows, {
					userId = asNumber(entry.userId, -1),
					name = asString(entry.name, if leftEarly then "Left early" else "Player"),
					weight = math.max(0, asNumber(entry.weight, 0)),
					percent = math.max(0, asNumber(entry.percent, 0)),
					amount = math.max(0, asNumber(entry.amount, 0)),
					leftEarly = leftEarly,
				})
			end
		end
	end

	return {
		complete = raw.complete == true,
		total = math.max(0, asNumber(raw.total, 0)),
		bonus = math.max(0, asNumber(raw.bonus, 0)),
		rows = rows,
	}
end

-- ---- Rendering ----
local function clearList()
	scrollList.CanvasPosition = Vector2.zero
	for _, child in scrollList:GetChildren() do
		if not child:IsA("UIListLayout") then
			child:Destroy()
		end
	end
end

local function liveSecondsLeft(order: OpenOrder): number
	return math.max(0, order.secondsLeft - (os.clock() - order.receivedAt))
end

local function updateHudChip()
	if not openOrder then
		hudChip.Visible = false
		return
	end
	hudChip.Visible = true
	local secs = liveSecondsLeft(openOrder)
	chipTop.Text = Strings.t("CONVOY_PREFIX") .. formatClock(secs)
	chipTop.TextColor3 = timerColor(secs)

	local bonusPct = math.floor(openOrder.bonusNow * 100 + 0.5)
	local yourPct = math.floor(openOrder.yourPercent + 0.5)
	if bonusPct > 0 then
		chipBottom.Text = Strings.fmt("CONVOY_WEIGHT_FMT", yourPct, bonusPct)
		chipBottom.TextColor3 = UiKit.PALETTE.GREEN
	else
		chipBottom.Text = Strings.fmt("CONVOY_REWARD_FMT", yourPct, UiKit.money(openOrder.reward))
		chipBottom.TextColor3 = UiKit.PALETTE.GOLD
	end

	local ratio = if openOrder.orderWeight > 0
		then math.clamp(openOrder.deliveredWeight / openOrder.orderWeight, 0, 1)
		else 0
	chipFill.Size = UDim2.fromScale(ratio, 1)
	chipFill.BackgroundColor3 = if ratio >= 1 then UiKit.PALETTE.GREEN else UiKit.PALETTE.BLUE
end

local function addOrderLineRow(line: OrderLine, index: number)
	local largeText = UiKit.textScale() > 1
	local nameH = if largeText then 40 else 30
	local trackY = nameH + 8
	local trackH = if largeText then 22 else 18
	local rowH = trackY + trackH + 8

	local row = Instance.new("Frame")
	row.Name = "Line" .. index
	row.LayoutOrder = index
	row.BackgroundColor3 = UiKit.PALETTE.CARD
	row.BorderSizePixel = 0
	row.Selectable = false
	row.Size = UDim2.new(1, 0, 0, rowH)
	row.Parent = scrollList
	round(row, 8)

	local nameText = if line.unitWeight > 0
		then string.format("%s (%d kg)", line.name, math.floor(line.unitWeight + 0.5))
		else line.name
	local nameLabel = makeLabel(
		row,
		UDim2.new(0.62, -10, 0, nameH),
		UDim2.fromOffset(10, 4),
		14,
		Enum.Font.GothamBold,
		UiKit.PALETTE.TEXT
	)
	nameLabel.TextWrapped = true
	nameLabel.TextScaled = true
	do
		local nameLim = Instance.new("UITextSizeConstraint")
		nameLim.MinTextSize = UiKit.MIN_BODY_TEXT
		nameLim.MaxTextSize = scaledSize(14)
		nameLim.Parent = nameLabel
	end
	nameLabel.Text = nameText

	local done = line.qty > 0 and line.delivered >= line.qty
	local countLabel = makeLabel(
		row,
		UDim2.new(0.38, -10, 0, nameH),
		UDim2.new(0.62, 0, 0, 4),
		14,
		Enum.Font.GothamBold,
		if done then UiKit.PALETTE.GREEN else UiKit.PALETTE.TEXT,
		Enum.TextXAlignment.Right
	)
	countLabel.TextScaled = true
	do
		local cntLim = Instance.new("UITextSizeConstraint")
		cntLim.MinTextSize = UiKit.MIN_BODY_TEXT
		cntLim.MaxTextSize = scaledSize(14)
		cntLim.Parent = countLabel
	end
	countLabel.Text = string.format("%d / %d", math.floor(line.delivered), math.floor(line.qty))

	local ratio = if line.qty > 0 then math.clamp(line.delivered / line.qty, 0, 1) else 0
	local track = Instance.new("Frame")
	track.BackgroundColor3 = UiKit.PALETTE.TRACK
	track.BorderSizePixel = 0
	track.Position = UDim2.fromOffset(10, trackY)
	track.Size = UDim2.new(1, -20, 0, trackH)
	track.Parent = row
	round(track, 6)

	local fill = Instance.new("Frame")
	fill.BackgroundColor3 = if done then UiKit.PALETTE.GREEN else UiKit.PALETTE.BLUE
	fill.BorderSizePixel = 0
	fill.Size = UDim2.fromScale(ratio, 1)
	fill.Parent = track
	round(fill, 6)

	local pctLabel = makeLabel(
		track,
		UDim2.fromScale(1, 1),
		UDim2.new(),
		11,
		Enum.Font.GothamBold,
		UiKit.PALETTE.TEXT,
		Enum.TextXAlignment.Center
	)
	pctLabel.ZIndex = 2
	pctLabel.Text = string.format("%d%%", math.floor(ratio * 100 + 0.5))
end

local function addReceiptHeader()
	local header = Instance.new("Frame")
	header.Name = "Header"
	header.LayoutOrder = 0
	header.BackgroundTransparency = 1
	header.Selectable = false
	header.Size = UDim2.new(1, 0, 0, math.max(24, UiKit.fontSize(UiKit.MIN_BODY_TEXT) + 8))
	header.Parent = scrollList

	local cols = {
		{
			size = UDim2.new(0.44, -6, 1, 0),
			pos = UDim2.fromOffset(8, 0),
			text = Strings.t("CONVOY_COL_CONTRIBUTOR"),
			align = nil :: Enum.TextXAlignment?,
		},
		{
			size = UDim2.fromScale(0.18, 1),
			pos = UDim2.fromScale(0.44, 0),
			text = Strings.t("CONVOY_COL_WEIGHT"),
			align = Enum.TextXAlignment.Right,
		},
		{
			size = UDim2.fromScale(0.14, 1),
			pos = UDim2.fromScale(0.62, 0),
			text = Strings.t("CONVOY_COL_SHARE"),
			align = Enum.TextXAlignment.Right,
		},
		{
			size = UDim2.new(0.24, -8, 1, 0),
			pos = UDim2.fromScale(0.76, 0),
			text = Strings.t("CONVOY_COL_PAYOUT"),
			align = Enum.TextXAlignment.Right,
		},
	}
	for _, col in cols do
		local lbl = makeLabel(
			header,
			col.size,
			col.pos,
			UiKit.MIN_BODY_TEXT,
			Enum.Font.GothamBold,
			UiKit.PALETTE.MUTED,
			col.align
		)
		lbl.TextScaled = true
		lbl.TextWrapped = true
		local colLim = Instance.new("UITextSizeConstraint")
		colLim.MinTextSize = UiKit.MIN_BODY_TEXT
		colLim.MaxTextSize = scaledSize(UiKit.MIN_BODY_TEXT)
		colLim.Parent = lbl
		lbl.Text = col.text
	end
end

local function addReceiptRow(entry: ReceiptRow, index: number)
	local largeText = UiKit.textScale() > 1
	local isYou = entry.userId == player.UserId
	local row = Instance.new("Frame")
	row.Name = "Row" .. index
	row.LayoutOrder = index
	row.BackgroundColor3 = if isYou
		then UiKit.PALETTE.ROW_ACTIVE
		elseif index % 2 == 0 then UiKit.PALETTE.ROW_ALT
		else UiKit.PALETTE.CARD
	row.BorderSizePixel = 0
	row.Selectable = false
	row.Size = UDim2.new(1, 0, 0, if largeText then 48 else 40)
	row.Parent = scrollList
	round(row, 8)

	local displayName = entry.name
	if entry.leftEarly then
		if not string.find(string.lower(displayName), "left early", 1, true) then
			displayName = displayName .. " " .. Strings.t("CONVOY_LEFT_EARLY_TAG")
		end
	elseif isYou then
		displayName = displayName .. " " .. Strings.t("CONVOY_YOU_TAG")
	end

	local colName = makeLabel(
		row,
		UDim2.new(0.44, -6, 1, 0),
		UDim2.fromOffset(8, 0),
		14,
		if isYou then Enum.Font.GothamBold else Enum.Font.GothamMedium,
		if entry.leftEarly then UiKit.PALETTE.AMBER else UiKit.PALETTE.TEXT
	)
	colName.TextWrapped = true
	colName.Text = displayName

	local colWeight = makeLabel(
		row,
		UDim2.fromScale(0.18, 1),
		UDim2.fromScale(0.44, 0),
		14,
		Enum.Font.GothamMedium,
		UiKit.PALETTE.MUTED,
		Enum.TextXAlignment.Right
	)
	colWeight.Text = string.format("%d kg", math.floor(entry.weight + 0.5))

	local colShare = makeLabel(
		row,
		UDim2.fromScale(0.14, 1),
		UDim2.fromScale(0.62, 0),
		14,
		Enum.Font.GothamMedium,
		UiKit.PALETTE.TEXT,
		Enum.TextXAlignment.Right
	)
	colShare.Text = string.format("%d%%", math.floor(entry.percent + 0.5))

	local payoutText = if entry.leftEarly and entry.amount <= 0
		then Strings.t("CONVOY_SETTLED")
		else UiKit.money(entry.amount)
	local payoutColor = if entry.leftEarly and entry.amount <= 0
		then UiKit.PALETTE.MUTED
		else UiKit.PALETTE.GREEN
	local colPayout = makeLabel(
		row,
		UDim2.new(0.24, -8, 1, 0),
		UDim2.fromScale(0.76, 0),
		14,
		Enum.Font.GothamBold,
		payoutColor,
		Enum.TextXAlignment.Right
	)
	colPayout.Text = payoutText

	for _, cell in { colName, colWeight, colShare, colPayout } do
		cell.TextScaled = true
		local cellLim = Instance.new("UITextSizeConstraint")
		cellLim.MinTextSize = UiKit.MIN_BODY_TEXT
		cellLim.MaxTextSize = scaledSize(14)
		cellLim.Parent = cell
	end
end

local function renderOrderView(order: OpenOrder)
	clearList()
	titleLabel.Text = Strings.t("CONVOY_ORDER_TITLE")
	titleLabel.TextColor3 = UiKit.PALETTE.TEXT

	applyPanelLayout("order", #order.lines)
	sumBottomLeft.Visible = true
	sumBottomRight.Visible = true

	local secs = liveSecondsLeft(order)
	local driverWord = if order.contributors == 1
		then Strings.t("CONVOY_DRIVER_SINGULAR")
		else Strings.t("CONVOY_DRIVER_PLURAL")
	sumTopLeft.Text = Strings.fmt(
		"CONVOY_TIME_DRIVERS_FMT",
		formatClock(secs),
		math.floor(order.contributors + 0.5),
		driverWord
	)
	sumTopLeft.TextColor3 = timerColor(secs)
	sumTopRight.Text = Strings.fmt("CONVOY_BASE_FMT", UiKit.money(order.reward))
	sumTopRight.TextColor3 = UiKit.PALETTE.GOLD

	local nowPct = math.floor(order.bonusNow * 100 + 0.5)
	local maxPct = math.floor(order.bonusMax * 100 + 0.5)
	sumBottomLeft.Text = if order.bonusMax > 0
		then Strings.fmt("CONVOY_TEAM_BONUS_CAP_FMT", nowPct, maxPct)
		else Strings.fmt("CONVOY_TEAM_BONUS_FMT", nowPct)
	sumBottomLeft.TextColor3 = if nowPct > 0 then UiKit.PALETTE.GREEN else UiKit.PALETTE.MUTED

	sumBottomRight.Text = Strings.fmt(
		"CONVOY_YOUR_SHARE_FMT",
		math.floor(order.yourPercent + 0.5),
		math.floor(order.yourWeight + 0.5)
	)
	sumBottomRight.TextColor3 = UiKit.PALETTE.TEXT

	if #order.lines == 0 then
		local empty = makeLabel(
			scrollList,
			UDim2.new(1, 0, 0, 44),
			UDim2.new(),
			14,
			Enum.Font.GothamMedium,
			UiKit.PALETTE.MUTED,
			Enum.TextXAlignment.Center
		)
		empty.Text = Strings.t("CONVOY_NO_ITEMS")
	else
		for index, line in order.lines do
			addOrderLineRow(line, index)
		end
	end

	footerLabel.Text = Strings.fmt(
		"CONVOY_LOADED_FOOTER_FMT",
		math.floor(order.deliveredWeight + 0.5),
		math.floor(order.orderWeight + 0.5)
	)
end

local function renderReceiptView(receipt: Receipt)
	clearList()
	titleLabel.Text = if receipt.complete
		then Strings.t("CONVOY_COMPLETE_TITLE")
		else Strings.t("CONVOY_EXPIRED_TITLE")
	titleLabel.TextColor3 = if receipt.complete then UiKit.PALETTE.GREEN else UiKit.PALETTE.AMBER

	applyPanelLayout("receipt", #receipt.rows)
	sumBottomLeft.Visible = false
	sumBottomRight.Visible = false

	sumTopLeft.Text = Strings.fmt("CONVOY_TOTAL_PAYOUT_FMT", UiKit.money(receipt.total))
	sumTopLeft.TextColor3 = UiKit.PALETTE.GOLD

	local bonusPct = math.floor(receipt.bonus * 100 + 0.5)
	sumTopRight.Text = if bonusPct > 0
		then Strings.fmt("CONVOY_BONUS_FMT", bonusPct)
		else Strings.t("CONVOY_BONUS_NONE")
	sumTopRight.TextColor3 = if bonusPct > 0 then UiKit.PALETTE.GREEN else UiKit.PALETTE.MUTED

	if #receipt.rows == 0 then
		local empty = makeLabel(
			scrollList,
			UDim2.new(1, 0, 0, 44),
			UDim2.new(),
			14,
			Enum.Font.GothamMedium,
			UiKit.PALETTE.MUTED,
			Enum.TextXAlignment.Center
		)
		empty.Text = Strings.t("CONVOY_NO_DELIVERIES")
	else
		addReceiptHeader()
		for index, entry in receipt.rows do
			addReceiptRow(entry, index)
		end
	end
end

local function renderPanel()
	if pendingReceipt then
		renderReceiptView(pendingReceipt)
	elseif openOrder then
		renderOrderView(openOrder)
	else
		clearList()
	end
end

-- ---- Interaction & Remote Wiring ----
local function dismissPanel()
	pendingReceipt = nil
	panel.Visible = false
	updateHudChip()
end

closeButton.Activated:Connect(dismissPanel)
doneButton.Activated:Connect(dismissPanel)

hudChip.Activated:Connect(function()
	if pendingReceipt then
		renderPanel()
		panel.Visible = true
		return
	end
	if not openOrder then
		panel.Visible = false
		return
	end
	if panel.Visible then
		panel.Visible = false
	else
		renderPanel()
		panel.Visible = true
	end
end)

local function isGamepadActive(): boolean
	local last = UserInputService:GetLastInputType()
	return UserInputService.GamepadEnabled
		or string.sub(last.Name, 1, 7) == "Gamepad"
		or last == Enum.UserInputType.Keyboard
end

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

local lastExternalFocus: GuiObject? = nil

panel:GetPropertyChangedSignal("Visible"):Connect(function()
	gui.DisplayOrder = if panel.Visible then 2 else 0
	backdrop.Visible = panel.Visible
	if panel.Visible then
		local current = GuiService.SelectedObject
		if current and not current:IsDescendantOf(panel) then
			lastExternalFocus = current
		end
	end
	if not panel.Visible and pendingReceipt then
		pendingReceipt = nil
	end
	updateModalFocusLinks()
	updateHudChip()
	if not panel.Visible and isGamepadActive() then
		local restoreTarget = lastExternalFocus
		lastExternalFocus = nil
		task.defer(function()
			if not panel.Visible then
				if
					restoreTarget
					and restoreTarget.Parent
					and restoreTarget:IsDescendantOf(playerGui)
					and isObjectVisible(restoreTarget)
				then
					GuiService.SelectedObject = restoreTarget
				elseif hudChip.Visible then
					GuiService.SelectedObject = hudChip
				end
			end
		end)
	end
end)

Remotes.get("ConvoyState").OnClientEvent:Connect(function(payload: unknown)
	if typeof(payload) ~= "table" then
		return
	end
	local data = payload :: { [any]: any }
	if data.open == true then
		openOrder = parseOpenOrder(data)
		updateHudChip()
		if panel.Visible and not pendingReceipt then
			renderPanel()
		end
	elseif data.open == false then
		openOrder = nil
		if typeof(data.receipt) == "table" then
			pendingReceipt = parseReceipt(data.receipt :: { [any]: any })
			renderPanel()
			panel.Visible = true
		elseif not pendingReceipt then
			panel.Visible = false
		end
		updateHudChip()
	end
end)

-- Live 1-second timer tick between the server's 5s ConvoyState broadcasts.
local elapsed = 0
RunService.Heartbeat:Connect(function(dt: number)
	if not openOrder then
		return
	end
	elapsed += dt
	if elapsed < 1 then
		return
	end
	elapsed = 0
	updateHudChip()
	if panel.Visible and not pendingReceipt and openOrder then
		local secs = liveSecondsLeft(openOrder)
		local driverWord = if openOrder.contributors == 1
			then Strings.t("CONVOY_DRIVER_SINGULAR")
			else Strings.t("CONVOY_DRIVER_PLURAL")
		sumTopLeft.Text = Strings.fmt(
			"CONVOY_TIME_DRIVERS_FMT",
			formatClock(secs),
			math.floor(openOrder.contributors + 0.5),
			driverWord
		)
		sumTopLeft.TextColor3 = timerColor(secs)
	end
end)

local function applyPalette()
	hudChip.BackgroundColor3 = UiKit.PALETTE.INK
	chipStroke.Color = UiKit.PALETTE.GOLD
	chipTrack.BackgroundColor3 = UiKit.PALETTE.TRACK
	backdrop.BackgroundColor3 = UiKit.PALETTE.INK
	panel.BackgroundColor3 = UiKit.PALETTE.INK
	panelStroke.Color = UiKit.PALETTE.GOLD
	closeButton.BackgroundColor3 = UiKit.PALETTE.RED
	closeButton.TextColor3 = UiKit.PALETTE.TEXT
	summaryCard.BackgroundColor3 = UiKit.PALETTE.CARD
	footerLabel.TextColor3 = UiKit.PALETTE.MUTED
	doneButton.BackgroundColor3 = UiKit.PALETTE.GREEN
	doneButton.TextColor3 = UiKit.PALETTE.TEXT
	updateHudChip()
	if panel.Visible then
		renderPanel()
	end
end

applyPalette()
UiKit.onPaletteChanged(function()
	applyPalette()
end)

local function scaleMaxConstraint(obj: GuiObject, baseSize: number)
	local lim = obj:FindFirstChildOfClass("UITextSizeConstraint")
	if lim then
		lim.MaxTextSize = scaledSize(baseSize)
	end
end

local function applyTextScale()
	chipTop.TextSize = scaledSize(UiKit.MIN_BODY_TEXT)
	chipBottom.TextSize = scaledSize(UiKit.MIN_BODY_TEXT)
	scaleMaxConstraint(chipTop, UiKit.MIN_BODY_TEXT)
	scaleMaxConstraint(chipBottom, UiKit.MIN_BODY_TEXT)
	titleLabel.TextSize = scaledSize(19)
	scaleMaxConstraint(titleLabel, 19)
	closeButton.TextSize = scaledSize(15)
	sumTopLeft.TextSize = scaledSize(14)
	sumTopRight.TextSize = scaledSize(14)
	sumBottomLeft.TextSize = scaledSize(14)
	sumBottomRight.TextSize = scaledSize(14)
	scaleMaxConstraint(sumTopLeft, 14)
	scaleMaxConstraint(sumTopRight, 14)
	scaleMaxConstraint(sumBottomLeft, 14)
	scaleMaxConstraint(sumBottomRight, 14)
	footerLabel.TextSize = scaledSize(14)
	scaleMaxConstraint(footerLabel, 14)
	doneButton.TextSize = scaledSize(15)
	scaleMaxConstraint(doneButton, 15)
	updateHudChip()
	if panel.Visible then
		renderPanel()
	end
end

applyTextScale()
GuiService:GetPropertyChangedSignal("PreferredTextSize"):Connect(applyTextScale)

UiKit.enforce(gui)
UiKit.closeOnB(panel)
UiKit.focusOnOpen(panel, function()
	return if pendingReceipt then doneButton else closeButton
end)
updateModalFocusLinks()
