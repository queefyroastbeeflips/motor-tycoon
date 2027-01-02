--!strict
-- Yard decor panel (opened by the board beside your yard gate). Display only: Buy and Place go to the server through
-- DecorAction and the server decides everything. State arrives in DecorState.
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Remotes = require(Shared:WaitForChild("Remotes"))
local Decor = require(Shared:WaitForChild("Config"):WaitForChild("Decor"))

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

local gui = Instance.new("ScreenGui")
gui.Name = "DecorUi"
gui.ResetOnSpawn = false
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.Parent = playerGui

local ShopCardHelper = require(script.Parent:WaitForChild("ShopCardHelper"))
local Strings = require(script.Parent:WaitForChild("Strings"))
local UiKit = require(script.Parent:WaitForChild("UiKit"))
local F = UiKit.FONTS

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
frame.AnchorPoint = Vector2.new(0.5, 0.5)
frame.Position = UDim2.new(0.5, 0, 0.5, 40) -- below the goal banner
frame.Size = UDim2.fromOffset(540, 470)
frame.BackgroundColor3 = UiKit.PALETTE.INK
frame.Visible = false
frame.ZIndex = 5
frame.Parent = gui
local lastExternalFocus: GuiObject? = nil
local list: ScrollingFrame
frame:GetPropertyChangedSignal("Visible"):Connect(function()
	gui.DisplayOrder = if frame.Visible then 2 else 0
	backdrop.Visible = frame.Visible
	if frame.Visible then
		list.CanvasPosition = Vector2.zero
		local currentSel = GuiService.SelectedObject
		if currentSel and not currentSel:IsDescendantOf(frame) then
			lastExternalFocus = currentSel
		end
	else
		local restoreTarget = lastExternalFocus
		lastExternalFocus = nil
		if restoreTarget then
			task.defer(function()
				if
					not frame.Visible
					and restoreTarget.Parent
					and restoreTarget:IsDescendantOf(playerGui)
					and (
						GuiService.SelectedObject == nil
						or GuiService.SelectedObject:IsDescendantOf(frame)
					)
				then
					GuiService.SelectedObject = restoreTarget
				end
			end)
		end
	end
end)
local firstFocusControl: GuiObject? = nil
UiKit.fit(frame, 540, 470)
UiKit.enforce(gui)
UiKit.closeOnB(frame)
UiKit.focusOnOpen(frame, function()
	return firstFocusControl or frame:FindFirstChild("Close") :: GuiObject?
end)
local corner = Instance.new("UICorner")
corner.CornerRadius = UDim.new(0, 10)
corner.Parent = frame
local frameStroke = Instance.new("UIStroke")
frameStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
frameStroke.Color = UiKit.PALETTE.GOLD
frameStroke.Thickness = 1.5
frameStroke.Transparency = 0.35
frameStroke.Parent = frame

local function text(
	parent: Instance,
	content: string,
	size: UDim2,
	pos: UDim2,
	color: Color3,
	bold: boolean?
): TextLabel
	local l = Instance.new("TextLabel")
	l.Size = size
	l.Position = pos
	l.BackgroundTransparency = 1
	l.TextXAlignment = Enum.TextXAlignment.Left
	l.TextWrapped = true
	l.TextTruncate = Enum.TextTruncate.AtEnd
	l.TextColor3 = color
	l.TextScaled = true
	l.Font = if bold then F.BOLD else F.REGULAR
	l.Text = content
	l.Parent = parent
	local limit = Instance.new("UITextSizeConstraint")
	limit.MaxTextSize = UiKit.fontSize(if bold then 20 else 16)
	limit.MinTextSize = UiKit.MIN_BODY_TEXT
	limit.Parent = l
	return l
end

local titleLabel = text(
	frame,
	Strings.t("DECOR_TITLE"),
	UDim2.new(1, -70, 0, 36),
	UDim2.fromOffset(12, 6),
	UiKit.PALETTE.GOLD,
	true
)

local close = Instance.new("TextButton")
close.Name = "Close"
close.Size = UDim2.fromOffset(44, 44)
close.Position = UDim2.new(1, -50, 0, 4)
close.BackgroundColor3 = UiKit.PALETTE.RED
close.TextColor3 = UiKit.PALETTE.TEXT
close.Font = F.BOLD
close.TextScaled = true
close.TextWrapped = true
close.Text = "X"
close.Parent = frame
local closeLimit = Instance.new("UITextSizeConstraint")
closeLimit.MaxTextSize = UiKit.fontSize(20)
closeLimit.MinTextSize = UiKit.MIN_BODY_TEXT
closeLimit.Parent = close
Instance.new("UICorner", close).CornerRadius = UDim.new(0, 8)
UiKit.wireFeedback(close, "click")
close.Activated:Connect(function()
	frame.Visible = false
end)

-- Spot chips: 8 buttons in two rows of four.
local chips = Instance.new("Frame")
chips.Size = UDim2.new(1, -20, 0, 94)
chips.Position = UDim2.fromOffset(10, 50)
chips.BackgroundTransparency = 1
chips.Parent = frame
local chipGrid = Instance.new("UIGridLayout")
chipGrid.CellSize = UDim2.new(0.25, -6, 0, 44)
chipGrid.CellPadding = UDim2.fromOffset(6, 6)
chipGrid.Parent = chips

list = Instance.new("ScrollingFrame")
list.Size = UDim2.new(1, -20, 1, -184)
list.Position = UDim2.fromOffset(10, 150)
list.BackgroundTransparency = 1
list.BorderSizePixel = 0
list.ScrollBarThickness = 6
list.Selectable = false
list.AutomaticCanvasSize = Enum.AutomaticSize.Y
list.CanvasSize = UDim2.new()
list.Parent = frame
ShopCardHelper.connectScrollIntoView(list, false, 8)
local layout = Instance.new("UIListLayout")
layout.Padding = UDim.new(0, 5)
layout.Parent = list
local listPad = Instance.new("UIPadding")
listPad.PaddingBottom = UDim.new(0, 12)
listPad.Parent = list

local status =
	text(frame, "", UDim2.new(1, -20, 0, 24), UDim2.new(0, 10, 1, -28), UiKit.PALETTE.MUTED)

type State = { owned: { [string]: boolean }, placed: { [number]: string } }
local state: State = { owned = {}, placed = {} }
local selected = 1

local function nameOf(id: string?): string
	local item = if id then Decor.byId(id) else nil
	return if item then item.name else Strings.t("DECOR_EMPTY")
end

local render: () -> ()

local function renderChips(): { GuiObject }
	local pal = UiKit.PALETTE
	local chipButtons: { GuiObject } = {}
	for _, child in chips:GetChildren() do
		if child:IsA("TextButton") then
			child:Destroy()
		end
	end
	for slot = 1, Decor.SLOT_COUNT do
		local chip = Instance.new("TextButton")
		chip.LayoutOrder = slot
		chip.TextScaled = true
		chip.TextWrapped = true
		chip.Font = F.REGULAR
		chip.TextColor3 = pal.TEXT
		chip.BackgroundColor3 = if slot == selected then pal.BLUE else pal.ROW
		chip.Text = string.format("%d: %s", slot, nameOf(state.placed[slot]))
		chip.Parent = chips
		local chipCorner = Instance.new("UICorner")
		chipCorner.CornerRadius = UDim.new(0, 6)
		chipCorner.Parent = chip
		chip.TextTruncate = Enum.TextTruncate.AtEnd
		local chipLim = Instance.new("UITextSizeConstraint")
		chipLim.MaxTextSize = UiKit.fontSize(15)
		chipLim.MinTextSize = UiKit.MIN_BODY_TEXT
		chipLim.Parent = chip
		UiKit.wireFeedback(chip, "click")
		chip.Activated:Connect(function()
			selected = slot
			render()
		end)
		table.insert(chipButtons, chip)
	end
	UiKit.wireFocusOrder(chipButtons, 4, false)
	return chipButtons
end

function render()
	local pal = UiKit.PALETTE
	local chipButtons = renderChips()
	local listButtons: { GuiObject } = {}
	for _, child in list:GetChildren() do
		if child:IsA("GuiObject") then
			child:Destroy()
		end
	end
	local tierValue = player:GetAttribute("Tier")
	local tier = if typeof(tierValue) == "number" then tierValue else 0
	status.Text = Strings.fmt("DECOR_SPOT_FMT", selected, Decor.SLOT_NAMES[selected])

	local clear = Instance.new("TextButton")
	clear.LayoutOrder = 0
	clear.Size = UDim2.new(1, -8, 0, math.max(44, UiKit.fontSize(16) + 26))
	clear.BackgroundColor3 = pal.ROW
	clear.TextColor3 = pal.TEXT
	clear.TextScaled = true
	clear.TextWrapped = true
	clear.TextTruncate = Enum.TextTruncate.AtEnd
	clear.Font = F.BOLD
	clear.Text = Strings.t("DECOR_CLEAR_SPOT")
	clear.Parent = list
	local clearCorner = Instance.new("UICorner")
	clearCorner.CornerRadius = UDim.new(0, 6)
	clearCorner.Parent = clear
	local clearLim = Instance.new("UITextSizeConstraint")
	clearLim.MaxTextSize = UiKit.fontSize(16)
	clearLim.MinTextSize = UiKit.MIN_BODY_TEXT
	clearLim.Parent = clear
	UiKit.wireFeedback(clear, "click")
	clear.Activated:Connect(function()
		Remotes.get("DecorAction"):FireServer("place", selected, "")
	end)
	table.insert(listButtons, clear)

	local rowH = math.max(52, math.floor(52 * math.min(UiKit.textScale(), 1.35) + 0.5))
	for i, item in Decor.LIST do
		local owned = state.owned[item.id] == true
		local here = state.placed[selected] == item.id
		local locked = not owned and tier < item.unlockTier
		local row = Instance.new("Frame")
		row.LayoutOrder = i
		row.Size = UDim2.new(1, -8, 0, rowH)
		row.BackgroundColor3 = if here then pal.ROW_ACTIVE else pal.CARD
		row.Parent = list
		local rowCorner = Instance.new("UICorner")
		rowCorner.CornerRadius = UDim.new(0, 6)
		rowCorner.Parent = row
		text(row, item.name, UDim2.new(1, -130, 0.5, 0), UDim2.fromOffset(8, 2), pal.TEXT, true)
		text(row, item.blurb, UDim2.new(1, -130, 0.4, 0), UDim2.new(0, 8, 0.56, 0), pal.MUTED)

		local button = Instance.new("TextButton")
		button.Size = UDim2.fromOffset(110, 44)
		button.Position = UDim2.new(1, -118, 0.5, -22)
		button.TextColor3 = pal.TEXT
		button.TextScaled = true
		button.TextWrapped = true
		button.TextTruncate = Enum.TextTruncate.AtEnd
		button.Font = F.BOLD
		button.Parent = row
		local buttonCorner = Instance.new("UICorner")
		buttonCorner.CornerRadius = UDim.new(0, 6)
		buttonCorner.Parent = button
		local btnLim = Instance.new("UITextSizeConstraint")
		btnLim.MaxTextSize = UiKit.fontSize(15)
		btnLim.MinTextSize = UiKit.MIN_BODY_TEXT
		btnLim.Parent = button
		if here then
			button.Text = Strings.t("DECOR_PLACED_BTN")
			button.BackgroundColor3 = pal.DISABLED
			button.AutoButtonColor = false
		elseif owned then
			button.Text = Strings.t("DECOR_PLACE_BTN")
			button.BackgroundColor3 = pal.BLUE
			UiKit.wireFeedback(button, "click")
			button.Activated:Connect(function()
				Remotes.get("DecorAction"):FireServer("place", selected, item.id)
			end)
		elseif locked then
			button.Text = Strings.fmt("DECOR_TIER_FMT", item.unlockTier)
			button.BackgroundColor3 = pal.DISABLED
			button.AutoButtonColor = false
		else
			button.Text = Strings.fmt("DECOR_BUY_FMT", UiKit.money(item.price))
			button.BackgroundColor3 = pal.GREEN
			UiKit.wireFeedback(button, "click")
			button.Activated:Connect(function()
				Remotes.get("DecorAction"):FireServer("buy", item.id)
			end)
		end
		table.insert(listButtons, button)
	end
	UiKit.wireFocusOrder(listButtons, 1, false)
	if #chipButtons > 0 then
		for i = 1, math.min(4, #chipButtons) do
			chipButtons[i].NextSelectionUp = close :: any
		end
		for i = 5, #chipButtons do
			chipButtons[i].NextSelectionDown = clear :: any
		end
		local topRight = chipButtons[math.min(4, #chipButtons)]
		close.NextSelectionLeft = topRight :: any
		close.NextSelectionDown = topRight :: any
		clear.NextSelectionUp = (chipButtons[5] or chipButtons[1]) :: any
	end
	firstFocusControl = chipButtons[1] or listButtons[1] or close
	if
		frame.Visible
		and string.sub(UserInputService:GetLastInputType().Name, 1, 7) == "Gamepad"
		and not (GuiService.SelectedObject and GuiService.SelectedObject:IsDescendantOf(frame))
	then
		GuiService.SelectedObject = firstFocusControl or close
	end
end

local function applyPalette()
	local pal = UiKit.PALETTE
	backdrop.BackgroundColor3 = pal.INK
	frame.BackgroundColor3 = pal.INK
	frameStroke.Color = pal.GOLD
	titleLabel.TextColor3 = pal.GOLD
	status.TextColor3 = pal.MUTED
	close.BackgroundColor3 = pal.RED
	close.TextColor3 = pal.TEXT
	if frame.Visible then
		render()
	end
end

UiKit.onPaletteChanged(applyPalette)

local function applyTextScale()
	local titleLim = titleLabel:FindFirstChildOfClass("UITextSizeConstraint")
	if titleLim then
		titleLim.MaxTextSize = UiKit.fontSize(20)
	end
	closeLimit.MaxTextSize = UiKit.fontSize(20)
	local statusLim = status:FindFirstChildOfClass("UITextSizeConstraint")
	if statusLim then
		statusLim.MaxTextSize = UiKit.fontSize(16)
	end
	local titleH = math.max(36, UiKit.fontSize(20) + 10)
	titleLabel.Size = UDim2.new(1, -70, 0, titleH)
	local chipsTop = 6 + titleH + 8
	local chipCellH = math.max(44, math.floor(44 * math.min(UiKit.textScale(), 1.25) + 0.5))
	local chipsH = chipCellH * 2 + 6
	chipGrid.CellSize = UDim2.new(0.25, -6, 0, chipCellH)
	chips.Position = UDim2.fromOffset(10, chipsTop)
	chips.Size = UDim2.new(1, -20, 0, chipsH)
	local statusH = math.max(24, UiKit.fontSize(16) + 6)
	status.Size = UDim2.new(1, -20, 0, statusH)
	status.Position = UDim2.new(0, 10, 1, -(statusH + 4))
	local listTop = chipsTop + chipsH + 6
	list.Position = UDim2.fromOffset(10, listTop)
	list.Size = UDim2.new(1, -20, 1, -(listTop + statusH + 10))
	if frame.Visible then
		render()
	end
end
applyTextScale()
GuiService:GetPropertyChangedSignal("PreferredTextSize"):Connect(applyTextScale)

Remotes.get("DecorState").OnClientEvent:Connect(function(payload: unknown)
	if typeof(payload) ~= "table" then
		return
	end
	local data = payload :: { owned: unknown, placed: unknown, open: unknown }
	if typeof(data.owned) == "table" and typeof(data.placed) == "table" then
		state = {
			owned = data.owned :: { [string]: boolean },
			placed = data.placed :: { [number]: string },
		}
	end
	if data.open == true then
		frame.Visible = true
	end
	if frame.Visible then
		render()
	end
end)
