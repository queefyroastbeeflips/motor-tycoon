--!strict
-- Settings panel (docs/LAUNCH_SPECS.md L4). A "Settings" corner button opens a panel with the active settings
-- (Config/Settings `shown`), client-local Colorblind palette toggle, Reset, and Promo Codes.
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Remotes = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Remotes"))
local Settings = require(
	ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"):WaitForChild("Settings")
)
local ShopCardHelper = require(script.Parent:WaitForChild("ShopCardHelper"))
local Strings = require(script.Parent:WaitForChild("Strings"))
local UiKit = require(script.Parent:WaitForChild("UiKit"))

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")
local isPhone = UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled

local F = UiKit.FONTS

local COLORBLIND_ATTR = "Client_ColorblindSafe"
local ROW_HEIGHT = 52
local CONTROL_SIZE = 44

type NavRow = {
	left: GuiObject,
	right: GuiObject,
}

local gui = Instance.new("ScreenGui")
gui.Name = "SettingsUi"
gui.ResetOnSpawn = false
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.DisplayOrder = 0
gui.Parent = playerGui

local function round(parent: Instance, radius: number)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, radius)
	c.Parent = parent
end

local function pad(parent: Instance, left: number, right: number, top: number?, bottom: number?)
	local p = Instance.new("UIPadding")
	p.PaddingLeft = UDim.new(0, left)
	p.PaddingRight = UDim.new(0, right)
	if top then
		p.PaddingTop = UDim.new(0, top)
	end
	if bottom then
		p.PaddingBottom = UDim.new(0, bottom)
	end
	p.Parent = parent
end

type ScaledConstraint = {
	constraint: UITextSizeConstraint,
	baseMax: number,
	minPx: number,
}
local scaledConstraints: { ScaledConstraint } = {}

local function constrainText(obj: TextLabel | TextButton, maxPx: number, minPx: number?)
	local target: any = obj
	target.TextScaled = true
	target.TextTruncate = Enum.TextTruncate.AtEnd
	local floorPx = minPx or UiKit.MIN_BODY_TEXT
	local limit = Instance.new("UITextSizeConstraint")
	limit.MaxTextSize = math.max(floorPx, UiKit.fontSize(maxPx))
	limit.MinTextSize = floorPx
	limit.Parent = obj
	table.insert(scaledConstraints, {
		constraint = limit,
		baseMax = maxPx,
		minPx = floorPx,
	})
end

local button = Instance.new("TextButton")
button.Name = "SettingsButton"
button.Size = UDim2.fromOffset(110, CONTROL_SIZE)
button.BackgroundColor3 = UiKit.PALETTE.BLUE
button.TextColor3 = UiKit.PALETTE.TEXT
button.Font = F.BOLD
button.Text = Strings.t("SETTINGS_BUTTON")
button.Parent = gui
round(button, 8)
pad(button, 6, 6)
constrainText(button, 16)
UiKit.wireFeedback(button, "click")

local buttonStroke = Instance.new("UIStroke")
buttonStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
buttonStroke.Thickness = 1.5
buttonStroke.Transparency = 0.25
buttonStroke.Color = UiKit.PALETTE.GOLD
buttonStroke.Parent = button

-- Under the Sound button (y 292), same column; short screens follow the other corner buttons up.
local function layoutButton()
	local camera = workspace.CurrentCamera
	local short = camera ~= nil and camera.ViewportSize.Y < 500
	local scale = math.clamp(UiKit.textScale(), 1, 1.4)
	button.Size = UDim2.fromOffset(
		math.clamp(math.floor(110 * (0.7 + 0.3 * scale) + 0.5), 110, 126),
		CONTROL_SIZE
	)
	button.Position = UDim2.fromOffset(12, if short then 256 else 344)
end
do
	local sizeConn: RBXScriptConnection? = nil
	local function bindCamera(camera: Camera?)
		if sizeConn then
			sizeConn:Disconnect()
			sizeConn = nil
		end
		if camera then
			sizeConn = camera:GetPropertyChangedSignal("ViewportSize"):Connect(layoutButton)
		end
		layoutButton()
	end
	bindCamera(workspace.CurrentCamera)
	workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(function()
		bindCamera(workspace.CurrentCamera)
	end)
end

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
panel.Name = "SettingsPanel"
panel.BackgroundColor3 = UiKit.PALETTE.INK
panel.Visible = false
panel.ZIndex = 5
panel.Parent = gui
panel:GetPropertyChangedSignal("Visible"):Connect(function()
	gui.DisplayOrder = if panel.Visible then 6 else 0
end)
round(panel, 10)
local edge = Instance.new("UIStroke")
edge.Color = UiKit.PALETTE.GOLD
edge.Thickness = 1.5
edge.Transparency = 0.3
edge.Parent = panel

local title = Instance.new("TextLabel")
title.Name = "Title"
title.Position = UDim2.fromOffset(14, 6)
title.Size = UDim2.new(1, -70, 0, CONTROL_SIZE)
title.BackgroundTransparency = 1
title.TextXAlignment = Enum.TextXAlignment.Left
title.Font = F.TITLE
title.TextColor3 = UiKit.PALETTE.GOLD
title.Text = Strings.t("SETTINGS_TITLE")
title.Parent = panel
constrainText(title, 22, 14)

local close = Instance.new("TextButton")
close.Name = "CloseButton"
close.AnchorPoint = Vector2.new(1, 0)
close.Position = UDim2.new(1, -8, 0, 6)
close.Size = UDim2.fromOffset(CONTROL_SIZE, CONTROL_SIZE)
close.BackgroundColor3 = UiKit.PALETTE.ROW
close.TextColor3 = UiKit.PALETTE.TEXT
close.Font = F.BOLD
close.Text = Strings.t("CLOSE")
close.Selectable = true
close.Parent = panel
round(close, 8)
constrainText(close, 18)
UiKit.wireFeedback(close, "click")

local list = Instance.new("ScrollingFrame")
list.Name = "SettingsList"
list.Position = UDim2.fromOffset(10, 56)
list.Size = UDim2.new(1, -20, 1, -66)
list.BackgroundTransparency = 1
list.BorderSizePixel = 0
list.ScrollBarThickness = 4
list.Selectable = false
list.CanvasSize = UDim2.new()
list.AutomaticCanvasSize = Enum.AutomaticSize.Y
list.Parent = panel
ShopCardHelper.connectScrollIntoView(list, false, 8)
local layout = Instance.new("UIListLayout")
layout.Padding = UDim.new(0, 8)
layout.SortOrder = Enum.SortOrder.LayoutOrder
layout.Parent = list
pad(list, 0, 0, 0, 12)

local function current(key: string): number | boolean
	return Settings.get(player, key, isPhone)
end

local function change(key: string, value: number | boolean)
	local cleanKey, cleanValue = Settings.clean(key, value)
	if not cleanKey or cleanValue == nil or cleanValue == current(cleanKey) then
		return
	end
	player:SetAttribute(Settings.ATTR .. cleanKey, cleanValue) -- shown now; the server's copy follows
	Remotes.get("Settings"):FireServer(cleanKey, cleanValue)
end

local sectionHeaders: { TextLabel } = {}
local rowFrames: { Frame } = {}
local rowLabels: { TextLabel } = {}
local valueLabels: { TextLabel } = {}
local actionButtons: { TextButton } = {}
local refreshers: { () -> () } = {}

local function smallButton(parent: Instance, text: string, x: UDim2, width: number): TextButton
	local pal = UiKit.PALETTE
	local b = Instance.new("TextButton")
	b.AnchorPoint = Vector2.new(1, 0.5)
	b.Position = x
	b.Size = UDim2.fromOffset(math.max(width, CONTROL_SIZE), CONTROL_SIZE)
	b.BackgroundColor3 = pal.ROW_ACTIVE
	b.TextColor3 = pal.TEXT
	b.Font = F.BOLD
	b.Text = text
	b.Selectable = true
	b.Parent = parent
	round(b, 8)
	pad(b, 4, 4)
	constrainText(b, 16)
	table.insert(actionButtons, b)
	return b
end

local function addSectionHeader(order: number, text: string)
	local header = Instance.new("TextLabel")
	header.LayoutOrder = order
	header.Size = UDim2.new(1, -6, 0, 26)
	header.BackgroundTransparency = 1
	header.TextXAlignment = Enum.TextXAlignment.Left
	header.Font = F.BOLD
	header.TextColor3 = UiKit.PALETTE.GOLD
	header.Text = text
	header.Selectable = false
	header.Parent = list
	pad(header, 4, 4)
	constrainText(header, 14)
	table.insert(sectionHeaders, header)
end

local function addRowFrame(order: number): Frame
	local row = Instance.new("Frame")
	row.LayoutOrder = order
	row.Size = UDim2.new(1, -6, 0, ROW_HEIGHT)
	row.BackgroundColor3 = UiKit.PALETTE.ROW
	row.Parent = list
	round(row, 8)
	table.insert(rowFrames, row)
	return row
end

local function addRowLabel(row: Frame, text: string, rightInset: number): TextLabel
	local name = Instance.new("TextLabel")
	name.Position = UDim2.fromOffset(10, 4)
	name.Size = UDim2.new(1, -rightInset, 1, -8)
	name.BackgroundTransparency = 1
	name.TextXAlignment = Enum.TextXAlignment.Left
	name.Font = F.BODY
	name.TextWrapped = true
	name.TextColor3 = UiKit.PALETTE.TEXT
	name.Text = text
	name.Selectable = false
	name.Parent = row
	constrainText(name, 15)
	table.insert(rowLabels, name)
	return name
end

local navRows: { NavRow } = {}
local firstControl: GuiObject? = nil

local function registerNav(left: GuiObject, right: GuiObject?)
	if not firstControl then
		firstControl = left
	end
	table.insert(navRows, { left = left, right = right or left })
end

local function addToggleRow(
	order: number,
	labelText: string,
	getState: () -> boolean,
	onToggle: () -> ()
)
	local row = addRowFrame(order)
	addRowLabel(row, labelText, 92)
	local toggle = smallButton(row, "", UDim2.new(1, -4, 0.5, 0), 76)
	UiKit.wireFeedback(toggle, "toggle")
	registerNav(toggle, toggle)
	local function refresh()
		local pal = UiKit.PALETTE
		local on = getState()
		toggle.Text = if on then Strings.t("ON") else Strings.t("OFF")
		toggle.BackgroundColor3 = if on then pal.GREEN else pal.DISABLED
		toggle.TextColor3 = pal.TEXT
	end
	toggle.Activated:Connect(onToggle)
	table.insert(refreshers, refresh)
end

addSectionHeader(0, Strings.t("SETTINGS_SECTION_GAME"))

for order, def in Settings.DEFS do
	if not def.shown then
		continue
	end
	local label = Strings.settingLabel(def)
	if def.kind == "toggle" then
		addToggleRow(order, label, function()
			return current(def.key) == true
		end, function()
			change(def.key, not (current(def.key) == true))
		end)
	else
		local row = addRowFrame(order)
		addRowLabel(row, label, 162)
		local plus = smallButton(row, Strings.t("SETTINGS_STEP_INC"), UDim2.new(1, -4, 0.5, 0), 44)
		local value = Instance.new("TextLabel")
		value.AnchorPoint = Vector2.new(1, 0.5)
		value.Position = UDim2.new(1, -50, 0.5, 0)
		value.Size = UDim2.fromOffset(52, CONTROL_SIZE)
		value.BackgroundTransparency = 1
		value.Font = F.BOLD
		value.TextColor3 = UiKit.PALETTE.GOLD
		value.Selectable = false
		value.Parent = row
		constrainText(value, 15)
		table.insert(valueLabels, value)
		local minus =
			smallButton(row, Strings.t("SETTINGS_STEP_DEC"), UDim2.new(1, -104, 0.5, 0), 44)
		UiKit.wireFeedback(plus, "click")
		UiKit.wireFeedback(minus, "click")
		registerNav(minus, plus)
		local isVolume = (def.max or 1) <= 1
		local function refresh()
			local v = current(def.key) :: number
			value.Text = if isVolume
				then Strings.fmt("SETTINGS_VALUE_PCT_FMT", math.floor(v * 100 + 0.5))
				else Strings.fmt("SETTINGS_VALUE_MULT_FMT", v)
		end
		plus.Activated:Connect(function()
			change(def.key, (current(def.key) :: number) + Settings.STEP)
		end)
		minus.Activated:Connect(function()
			change(def.key, (current(def.key) :: number) - Settings.STEP)
		end)
		table.insert(refreshers, refresh)
	end
end

-- Client-local accessibility toggle: Colorblind palette (does not touch server save schema).
addToggleRow(500, Strings.t("SETTING_COLORBLIND"), function()
	return player:GetAttribute(COLORBLIND_ATTR) == true
end, function()
	player:SetAttribute(COLORBLIND_ATTR, not (player:GetAttribute(COLORBLIND_ATTR) == true))
end)

local feedbackColorKey = "GOLD"
local feedbackLabel = Instance.new("TextLabel")
feedbackLabel.Name = "FeedbackLabel"
feedbackLabel.LayoutOrder = 1020
feedbackLabel.Size = UDim2.new(1, -6, 0, 0)
feedbackLabel.AutomaticSize = Enum.AutomaticSize.Y
feedbackLabel.BackgroundTransparency = 1
feedbackLabel.Font = F.BODY
feedbackLabel.TextSize = UiKit.fontSize(UiKit.MIN_BODY_TEXT)
feedbackLabel.TextWrapped = true
feedbackLabel.TextXAlignment = Enum.TextXAlignment.Left
feedbackLabel.TextColor3 = UiKit.PALETTE.GOLD
feedbackLabel.Text = ""
feedbackLabel.Visible = false
feedbackLabel.Selectable = false
feedbackLabel.Parent = list
pad(feedbackLabel, 6, 6, 2, 2)

local function showFeedback(text: string, colorKey: string)
	feedbackColorKey = colorKey
	feedbackLabel.Text = text
	feedbackLabel.TextColor3 = UiKit.PALETTE[colorKey] or UiKit.PALETTE.GOLD
	feedbackLabel.Visible = true
end

local function clearFeedback()
	feedbackLabel.Text = ""
	feedbackLabel.Visible = false
end

local function refreshAll()
	for _, refresh in refreshers do
		refresh()
	end
end

-- Reset button row (clears server-backed settings and client-local colorblind palette).
local resetRow: Frame
local resetBtn: TextButton
do
	local row = Instance.new("Frame")
	row.LayoutOrder = 900
	row.Size = UDim2.new(1, -6, 0, ROW_HEIGHT)
	row.BackgroundTransparency = 1
	row.Parent = list
	resetRow = row

	resetBtn = Instance.new("TextButton")
	resetBtn.Name = "ResetButton"
	resetBtn.Position = UDim2.fromOffset(0, 4)
	resetBtn.Size = UDim2.new(1, 0, 0, CONTROL_SIZE)
	resetBtn.BackgroundColor3 = UiKit.PALETTE.RED
	resetBtn.TextColor3 = UiKit.PALETTE.TEXT
	resetBtn.Font = F.BOLD
	resetBtn.Text = Strings.t("RESET")
	resetBtn.Selectable = true
	resetBtn.Parent = row
	round(resetBtn, 8)
	pad(resetBtn, 8, 8)
	constrainText(resetBtn, 16)
	UiKit.wireFeedback(resetBtn, "click")
	registerNav(resetBtn, resetBtn)

	resetBtn.Activated:Connect(function()
		for _, def in Settings.DEFS do
			player:SetAttribute(Settings.ATTR .. def.key, nil)
		end
		player:SetAttribute(COLORBLIND_ATTR, false)
		Remotes.get("Settings"):FireServer("reset")
		refreshAll()
		showFeedback(Strings.t("SETTINGS_RESET_DONE"), "GOLD")
	end)
end

-- Promo Codes (DETAILS_BOOK 13): type a code, the server checks it and answers via Notify/Celebrate.
addSectionHeader(1000, Strings.t("SETTINGS_SECTION_CODES"))
local codeBox: TextBox
do
	local row = addRowFrame(1010)
	local box = Instance.new("TextBox")
	box.Name = "CodeBox"
	box.Position = UDim2.fromOffset(8, 4)
	box.Size = UDim2.new(1, -104, 1, -8)
	box.BackgroundColor3 = UiKit.PALETTE.INK
	box.TextColor3 = UiKit.PALETTE.TEXT
	box.PlaceholderText = Strings.t("SETTINGS_CODE_PLACEHOLDER")
	box.PlaceholderColor3 = UiKit.PALETTE.MUTED
	box.Font = F.BODY
	box.TextScaled = true
	box.TextXAlignment = Enum.TextXAlignment.Left
	box.Text = ""
	box.ClearTextOnFocus = false
	box.Selectable = true
	box.Parent = row
	round(box, 6)
	pad(box, 8, 8)
	local boxLimit = Instance.new("UITextSizeConstraint")
	boxLimit.MaxTextSize = UiKit.fontSize(15)
	boxLimit.MinTextSize = UiKit.MIN_BODY_TEXT
	boxLimit.Parent = box
	table.insert(scaledConstraints, {
		constraint = boxLimit,
		baseMax = 15,
		minPx = UiKit.MIN_BODY_TEXT,
	})
	codeBox = box

	local redeem = smallButton(row, Strings.t("SETTINGS_REDEEM"), UDim2.new(1, -4, 0.5, 0), 88)
	UiKit.wireFeedback(redeem, "click")
	registerNav(box, redeem)

	local function send()
		local trimmed = string.match(box.Text, "^%s*(.-)%s*$") or ""
		if #trimmed == 0 then
			showFeedback(Strings.t("SETTINGS_CODE_EMPTY"), "ERROR")
			return
		end
		if #trimmed > 40 then
			showFeedback(Strings.t("SETTINGS_CODE_TOO_LONG"), "ERROR")
			return
		end
		Remotes.get("RedeemCode"):FireServer(trimmed)
		box.Text = ""
		showFeedback(Strings.t("SETTINGS_CODE_SENT"), "GOLD")
	end

	redeem.Activated:Connect(send)
	box.FocusLost:Connect(function(enter: boolean)
		if enter then
			send()
		end
	end)
end

local function applyPalette()
	local pal = UiKit.PALETTE
	backdrop.BackgroundColor3 = pal.INK
	button.BackgroundColor3 = pal.BLUE
	button.TextColor3 = pal.TEXT
	panel.BackgroundColor3 = pal.INK
	edge.Color = pal.GOLD
	title.TextColor3 = pal.GOLD
	close.BackgroundColor3 = pal.ROW
	close.TextColor3 = pal.TEXT
	for _, header in sectionHeaders do
		header.TextColor3 = pal.GOLD
	end
	for _, row in rowFrames do
		row.BackgroundColor3 = pal.ROW
	end
	for _, nameLabel in rowLabels do
		nameLabel.TextColor3 = pal.TEXT
	end
	for _, valLabel in valueLabels do
		valLabel.TextColor3 = pal.GOLD
	end
	for _, actBtn in actionButtons do
		actBtn.BackgroundColor3 = pal.ROW_ACTIVE
		actBtn.TextColor3 = pal.TEXT
	end
	buttonStroke.Color = pal.GOLD
	resetBtn.BackgroundColor3 = pal.RED
	resetBtn.TextColor3 = pal.TEXT
	codeBox.BackgroundColor3 = pal.INK
	codeBox.TextColor3 = pal.TEXT
	codeBox.PlaceholderColor3 = pal.MUTED
	feedbackLabel.TextColor3 = pal[feedbackColorKey] or pal.GOLD
	refreshAll()
end

UiKit.onPaletteChanged(function()
	applyPalette()
end)

local function applyTextScale()
	for _, entry in scaledConstraints do
		entry.constraint.MaxTextSize = math.max(entry.minPx, UiKit.fontSize(entry.baseMax))
	end
	feedbackLabel.TextSize = math.max(UiKit.MIN_BODY_TEXT, UiKit.fontSize(UiKit.MIN_BODY_TEXT))
	layoutButton()
	local headerH = math.max(26, UiKit.fontSize(16) + 10)
	for _, header in sectionHeaders do
		header.Size = UDim2.new(1, -6, 0, headerH)
	end
	local rowH = math.max(ROW_HEIGHT, UiKit.fontSize(30) + 20)
	for _, row in rowFrames do
		row.Size = UDim2.new(1, -6, 0, rowH)
	end
	resetRow.Size = UDim2.new(1, -6, 0, rowH)
end

applyTextScale()
GuiService:GetPropertyChangedSignal("PreferredTextSize"):Connect(applyTextScale)

-- Deterministic D-pad / gamepad SelectionGroup traversal across close + settings + codes.
if #navRows > 0 then
	close.NextSelectionDown = navRows[1].right
	for i, entry in navRows do
		local upLeft: GuiObject = if i == 1 then close else navRows[i - 1].left
		entry.left.NextSelectionUp = upLeft
		if i < #navRows then
			entry.left.NextSelectionDown = navRows[i + 1].left
		end
		if entry.right ~= entry.left then
			entry.left.NextSelectionRight = entry.right
			entry.right.NextSelectionLeft = entry.left
			entry.right.NextSelectionUp = if i == 1 then close else navRows[i - 1].right
			if i < #navRows then
				entry.right.NextSelectionDown = navRows[i + 1].right
			end
		end
	end
end

UiKit.fit(panel, 380, 520)
UiKit.enforce(gui)
UiKit.focusOnOpen(panel, function(): GuiObject?
	return firstControl or close
end)
UiKit.closeOnB(panel)

refreshAll()

local lastExternalFocus: GuiObject? = nil

panel:GetPropertyChangedSignal("Visible"):Connect(function()
	backdrop.Visible = panel.Visible
	if panel.Visible then
		list.CanvasPosition = Vector2.zero
		local currentSel = GuiService.SelectedObject
		if currentSel and not currentSel:IsDescendantOf(panel) then
			lastExternalFocus = currentSel
		end
		clearFeedback()
		refreshAll()
	else
		local restoreTarget = lastExternalFocus
		lastExternalFocus = nil
		task.defer(function()
			if
				not panel.Visible
				and (
					GuiService.SelectedObject == nil
					or GuiService.SelectedObject:IsDescendantOf(panel)
				)
			then
				if
					restoreTarget
					and restoreTarget.Parent
					and restoreTarget:IsDescendantOf(playerGui)
				then
					GuiService.SelectedObject = restoreTarget
				elseif button.Visible then
					GuiService.SelectedObject = button
				end
			end
		end)
	end
end)
button.Activated:Connect(function()
	panel.Visible = not panel.Visible
end)
close.Activated:Connect(function()
	panel.Visible = false
end)
player.AttributeChanged:Connect(function(attr: string)
	if
		panel.Visible
		and (string.sub(attr, 1, #Settings.ATTR) == Settings.ATTR or attr == COLORBLIND_ATTR)
	then
		refreshAll()
	end
end)

-- Other players' name tags (TitleService's TitleTag above the head).
local function applyNameplates()
	local show = current("showNameplates") == true
	for _, other in Players:GetPlayers() do
		if other ~= player and other.Character then
			local head = other.Character:FindFirstChild("Head")
			local tag = head and head:FindFirstChild("TitleTag")
			if tag and tag:IsA("BillboardGui") and tag.Enabled ~= show then
				tag.Enabled = show
			end
		end
	end
end
player:GetAttributeChangedSignal(Settings.ATTR .. "showNameplates"):Connect(applyNameplates)
task.spawn(function()
	while true do
		applyNameplates()
		task.wait(1)
	end
end)
