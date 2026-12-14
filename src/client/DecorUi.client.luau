--!strict
-- Yard decor shows the selected spot and keeps the same controls when the server refreshes ownership.
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Remotes = require(Shared:WaitForChild("Remotes"))
local Decor = require(Shared:WaitForChild("Config"):WaitForChild("Decor"))
local UiKit = require(script.Parent:WaitForChild("UiKit"))
local UiTheme = require(script.Parent:WaitForChild("UiTheme"))
local player = Players.LocalPlayer

local CARD = UiTheme.COLOR.CardBg
local BLUE = UiTheme.COLOR.Secondary
local GREEN = UiTheme.COLOR.Primary
local MUTED = UiTheme.COLOR.Disabled
local WHITE = UiTheme.COLOR.TextPrimary
local GREY = UiTheme.COLOR.TextSecondary

local gui = Instance.new("ScreenGui")
gui.Name = "DecorUi"
gui.ResetOnSpawn = false
gui.Parent = player:WaitForChild("PlayerGui")

local frame = Instance.new("Frame")
frame.Name = "DecorPanel"
frame.Visible = false
UiTheme.stylePanel(frame, { accent = true, radius = UiTheme.RADIUS.Panel, transparency = 0.05 })
frame.Parent = gui
UiKit.fit(frame, 540, 470)
UiKit.closeOnB(frame)
local close = UiKit.addCloseButton(frame)
close.Name = "CloseDecor"
UiTheme.styleButton(close, "danger")
close.Position = UDim2.new(1, -54, 0, 10)

local function text(parent: Instance, content: string, size: number, bold: boolean): TextLabel
	local label = Instance.new("TextLabel")
	label.BackgroundTransparency = 1
	label.TextXAlignment = Enum.TextXAlignment.Left
	label.TextColor3 = if bold then WHITE else GREY
	label.Font = if bold then UiTheme.FONT.Heading else UiTheme.FONT.Body
	label.TextScaled = true
	label.TextTruncate = Enum.TextTruncate.AtEnd
	label.Text = content
	UiTheme.markStyled(label)
	local limit = Instance.new("UITextSizeConstraint")
	limit.MinTextSize = 11
	limit.MaxTextSize = size
	limit.Parent = label
	label.Parent = parent
	return label
end

local function button(parent: Instance, content: string, size: UDim2): TextButton
	local control = Instance.new("TextButton")
	control.Size = size
	control.TextSize = 15
	control.Text = content
	UiTheme.styleButton(control, "ghost")
	control.Parent = parent
	return control
end

local title = text(frame, "YARD DECOR", 22, true)
title.Font = UiTheme.FONT.Display
title.TextColor3 = UiTheme.COLOR.Amber
title.Position = UDim2.fromOffset(16, 10)
title.Size = UDim2.new(1, -78, 0, 40)

local slots = Instance.new("ScrollingFrame")
slots.Position = UDim2.fromOffset(10, 56)
slots.Size = UDim2.new(1, -20, 0, 52)
slots.BackgroundTransparency = 1
slots.BorderSizePixel = 0
slots.Active = true
slots.Selectable = false
slots.ScrollBarThickness = 4
slots.ScrollingDirection = Enum.ScrollingDirection.X
slots.AutomaticCanvasSize = Enum.AutomaticSize.X
slots.CanvasSize = UDim2.new()
slots.Parent = frame
local slotLayout = Instance.new("UIListLayout")
slotLayout.FillDirection = Enum.FillDirection.Horizontal
slotLayout.SortOrder = Enum.SortOrder.LayoutOrder
slotLayout.Padding = UDim.new(0, 6)
slotLayout.Parent = slots

local status = text(frame, "", 14, true)
status.Position = UDim2.fromOffset(12, 110)
status.Size = UDim2.new(1, -24, 0, 24)

local list = Instance.new("ScrollingFrame")
list.Size = UDim2.new(1, -20, 1, -146)
list.Position = UDim2.fromOffset(10, 138)
list.BackgroundTransparency = 1
list.BorderSizePixel = 0
list.Active = true
list.Selectable = false
list.ScrollBarThickness = 6
list.ScrollingDirection = Enum.ScrollingDirection.Y
list.AutomaticCanvasSize = Enum.AutomaticSize.Y
list.CanvasSize = UDim2.new()
list.Parent = frame
local layout = Instance.new("UIListLayout")
layout.Padding = UDim.new(0, 5)
layout.SortOrder = Enum.SortOrder.LayoutOrder
layout.Parent = list

local function fitContents()
	local compact = frame.AbsoluteSize.Y < 230
	title.Size = UDim2.new(1, -78, 0, if compact then 22 else 44)
	status.Position = UDim2.fromOffset(12, if compact then 27 else 110)
	status.Size = UDim2.new(1, if compact then -76 else -24, 0, 24)
	slots.Position = UDim2.fromOffset(10, if compact then 53 else 56)
	slots.Size = UDim2.new(1, -20, 0, if compact then 48 else 52)
	local listTop = if compact then 103 else 138
	local bottom = if compact then 4 else 8
	list.Position = UDim2.fromOffset(10, listTop)
	list.Size = UDim2.new(1, -20, 1, -listTop - bottom)
end
frame:GetPropertyChangedSignal("AbsoluteSize"):Connect(fitContents)
fitContents()

type State = { owned: { [string]: boolean }, placed: { [number]: string } }
local state: State = { owned = {}, placed = {} }
local selected = 1
local chips: { TextButton } = {}
local actions: { [string]: TextButton } = {}
local clear = button(list, "Clear this spot", UDim2.new(1, -8, 0, 44))
clear.LayoutOrder = 0
UiTheme.styleButton(clear, "danger")
clear.Visible = false

local function refresh()
	local current = state.placed[selected]
	local decoration = if current then Decor.byId(current) else nil
	status.Text = string.format(
		"%s · %s",
		Decor.SLOT_NAMES[selected],
		if decoration then decoration.name else "Empty"
	)
	local canClear = decoration ~= nil
	if not canClear and GuiService.SelectedObject == clear then
		GuiService.SelectedObject = chips[selected]
	end
	clear.Visible = canClear
	local firstItem = Decor.LIST[1]
	local firstAction = if firstItem then actions[firstItem.id] else close
	for slot, chip in chips do
		chip.BackgroundColor3 = if slot == selected then BLUE else CARD
		chip.NextSelectionDown = if canClear then clear else firstAction
	end
	local tierValue = player:GetAttribute("Tier")
	local tier = if typeof(tierValue) == "number" then tierValue else 0
	for _, item in Decor.LIST do
		local action = actions[item.id]
		local owned = state.owned[item.id] == true
		local placed = current == item.id
		local locked = not owned and tier < item.unlockTier
		action.Text = if placed
			then "Placed"
			elseif owned then "Place"
			elseif locked then string.format("Tier %d", item.unlockTier)
			else "Buy " .. UiKit.money(item.price)
		action.BackgroundColor3 = if placed or locked then MUTED elseif owned then BLUE else GREEN
		action.AutoButtonColor = not placed and not locked
	end
end

for slot = 1, Decor.SLOT_COUNT do
	local chip = button(slots, tostring(slot), UDim2.fromOffset(46, 44))
	chip.LayoutOrder = slot
	chips[slot] = chip
	chip.Activated:Connect(function()
		selected = slot
		refresh()
	end)
	chip.SelectionGained:Connect(function()
		-- Ensure controller focus stays in view when the row extends past a short phone.
		local left = slots.CanvasPosition.X + chip.AbsolutePosition.X - slots.AbsolutePosition.X
		local width = slots.AbsoluteWindowSize.X
		local right = left + chip.AbsoluteSize.X
		if left < slots.CanvasPosition.X then
			slots.CanvasPosition = Vector2.new(left, 0)
		elseif right > slots.CanvasPosition.X + width then
			slots.CanvasPosition = Vector2.new(right - width, 0)
		end
	end)
end

for slot, chip in chips do
	chip.NextSelectionLeft = chips[slot - 1] or chip
	chip.NextSelectionRight = chips[slot + 1] or chip
	chip.NextSelectionUp = close
end

clear.Activated:Connect(function()
	if state.placed[selected] then
		Remotes.get("DecorAction"):FireServer("place", selected, "")
	end
end)

for order, item in Decor.LIST do
	local row = Instance.new("Frame")
	row.Size = UDim2.new(1, -8, 0, 58)
	row.LayoutOrder = order
	UiTheme.styleCard(row, UiTheme.RADIUS.Card)
	row.Parent = list

	local name = text(row, item.name, 16, true)
	name.Position = UDim2.fromOffset(9, 5)
	name.Size = UDim2.new(1, -119, 0, 24)
	local detail = text(row, item.blurb, 13, false)
	detail.Position = UDim2.fromOffset(9, 31)
	detail.Size = UDim2.new(1, -119, 0, 18)

	local action = button(row, "", UDim2.fromOffset(100, 44))
	action.Position = UDim2.new(1, -107, 0, 7)
	action.TextWrapped = true
	actions[item.id] = action
	action.Activated:Connect(function()
		if state.placed[selected] == item.id then
			return
		end
		if state.owned[item.id] then
			Remotes.get("DecorAction"):FireServer("place", selected, item.id)
		else
			local tier = player:GetAttribute("Tier")
			if (if typeof(tier) == "number" then tier else 0) >= item.unlockTier then
				Remotes.get("DecorAction"):FireServer("buy", item.id)
			end
		end
	end)
end

UiKit.focusOnOpen(frame, function()
	return chips[selected]
end)

player:GetAttributeChangedSignal("Tier"):Connect(function()
	if frame.Visible then
		refresh()
	end
end)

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
	if data.open == true or frame.Visible then
		refresh()
		frame.Visible = true
	end
end)
