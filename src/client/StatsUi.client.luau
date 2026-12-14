--!strict
-- Stats and titles panel (button "Stats"). Display only: choosing a title goes to the server through TitleAction and
-- the server checks it is earned. State arrives in TitleState.
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local UiKit = require(script.Parent:WaitForChild("UiKit"))
local UiTheme = require(script.Parent:WaitForChild("UiTheme"))
local Remotes = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Remotes"))
local LapRun =
	require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"):WaitForChild("LapRun"))

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

local gui = Instance.new("ScreenGui")
gui.Name = "StatsUi"
gui.ResetOnSpawn = false
gui.Parent = playerGui

local button = Instance.new("TextButton")
button.Name = "StatsButton"
button.AnchorPoint = Vector2.new(0, 0)
button.Size = UDim2.fromOffset(110, 44)
button.TextSize = 16
button.Text = "Stats"
UiTheme.styleButton(button, "secondary")
button.Parent = gui

local frame = Instance.new("Frame")
frame.Name = "StatsPanel"
frame.AnchorPoint = Vector2.new(0.5, 0.5)
frame.Position = UDim2.new(0.5, 0, 0.5, 40) -- below the goal banner
frame.Size = UDim2.fromOffset(480, 486)
frame.Visible = false
-- While open, draw above the main HUD's bottom buttons (short phones, QA 51). Closed, leave the order alone so the
-- Stats button never sits on top of the Yard panel.
frame:GetPropertyChangedSignal("Visible"):Connect(function()
	gui.DisplayOrder = if frame.Visible then 1 else 0
end)
UiTheme.stylePanel(frame, { accent = true, radius = UiTheme.RADIUS.Panel, transparency = 0.05 })
frame.Parent = gui
UiKit.fit(frame, 480, 440)
UiKit.enforce(gui)
UiKit.closeOnB(frame)

local function text(
	parent: Instance,
	size: UDim2,
	pos: UDim2,
	textSize: number,
	bold: boolean
): TextLabel
	local l = Instance.new("TextLabel")
	l.BackgroundTransparency = 1
	l.Size = size
	l.Position = pos
	l.TextColor3 = UiTheme.COLOR.TextPrimary
	l.TextXAlignment = Enum.TextXAlignment.Left
	l.Font = if bold then UiTheme.FONT.Heading else UiTheme.FONT.Body
	l.TextSize = textSize
	UiTheme.markStyled(l)
	l.Parent = parent
	return l
end

local heading = text(frame, UDim2.new(1, -72, 0, 40), UDim2.fromOffset(16, 10), 22, true)
heading.Font = UiTheme.FONT.Display
heading.TextColor3 = UiTheme.COLOR.Amber
heading.Text = "STATS & TITLES"
heading.TextScaled = true
local headingLimit = Instance.new("UITextSizeConstraint")
headingLimit.MaxTextSize = 22
headingLimit.Parent = heading
local close = UiKit.addCloseButton(frame)
UiTheme.styleButton(close, "danger")
close.Position = UDim2.new(1, -54, 0, 10)

-- Keep all cards and titles in one scrollable region, including on short landscape phones.
local body = Instance.new("ScrollingFrame")
body.Name = "StatsScroll"
body.Position = UDim2.fromOffset(14, 58)
body.Size = UDim2.new(1, -28, 1, -70)
body.BackgroundTransparency = 1
body.BorderSizePixel = 0
body.ScrollBarThickness = 5
body.ScrollBarImageColor3 = UiTheme.COLOR.Amber
body.ScrollingDirection = Enum.ScrollingDirection.Y
body.Selectable = false
body.Active = true
body.AutomaticCanvasSize = Enum.AutomaticSize.Y
body.CanvasSize = UDim2.fromOffset(0, 0)
UiTheme.markStyled(body)
body.Parent = frame
local bodyLayout = Instance.new("UIListLayout")
bodyLayout.Padding = UDim.new(0, 8)
bodyLayout.SortOrder = Enum.SortOrder.LayoutOrder
bodyLayout.Parent = body

local stats = text(body, UDim2.new(1, -8, 0, 20), UDim2.fromOffset(0, 0), 14, false)
stats.LayoutOrder = 1
stats.TextColor3 = Color3.fromRGB(160, 166, 178)
local streak = text(body, UDim2.new(1, -8, 0, 36), UDim2.fromOffset(0, 0), 14, true)
streak.Name = "DailySummary"
streak.LayoutOrder = 2
streak.TextWrapped = true
streak.TextColor3 = Color3.fromRGB(255, 220, 120)
streak.Visible = false

local cards = Instance.new("Frame")
cards.LayoutOrder = 3
cards.Size = UDim2.new(1, -8, 0, 196)
cards.BackgroundTransparency = 1
cards.Parent = body
local cardGrid = Instance.new("UIGridLayout")
cardGrid.CellSize = UDim2.new(0.333, -6, 0, 60)
cardGrid.CellPadding = UDim2.fromOffset(6, 8)
cardGrid.SortOrder = Enum.SortOrder.LayoutOrder
cardGrid.FillDirectionMaxCells = 3
cardGrid.Parent = cards
local cardValues: { TextLabel } = {}
for index, caption in
	{
		"Total earned",
		"Wrecks stripped",
		"Contracts done",
		"Codex entries",
		"Tier",
		"Best streak",
		"Best Speedway lap",
		"Longest jump",
		"Biggest sale",
	}
do
	local card = Instance.new("Frame")
	card.LayoutOrder = index
	card.BackgroundColor3 = Color3.fromRGB(42, 46, 58)
	card.Parent = cards
	Instance.new("UICorner").Parent = card
	local value = Instance.new("TextLabel")
	value.Position = UDim2.fromOffset(6, 5)
	value.Size = UDim2.new(1, -12, 0, 30)
	value.BackgroundTransparency = 1
	value.Font = Enum.Font.GothamBlack
	value.TextColor3 = Color3.fromRGB(255, 205, 60)
	value.TextScaled = true
	value.Text = "-"
	value.Parent = card
	local limit = Instance.new("UITextSizeConstraint")
	limit.MaxTextSize = 24
	limit.Parent = value
	local label = Instance.new("TextLabel")
	label.Position = UDim2.fromOffset(6, 37)
	label.Size = UDim2.new(1, -12, 0, 18)
	label.BackgroundTransparency = 1
	label.Font = Enum.Font.GothamMedium
	label.TextColor3 = Color3.fromRGB(190, 195, 205)
	label.TextScaled = true
	label.Text = caption
	label.Parent = card
	local captionLimit = Instance.new("UITextSizeConstraint")
	captionLimit.MaxTextSize = 13
	captionLimit.Parent = label
	table.insert(cardValues, value)
end

local list = Instance.new("Frame")
list.Name = "Titles"
list.LayoutOrder = 4
list.Size = UDim2.new(1, -8, 0, 0)
list.BackgroundTransparency = 1
list.AutomaticSize = Enum.AutomaticSize.Y
list.Parent = body
local layout = Instance.new("UIListLayout")
layout.Padding = UDim.new(0, 4)
layout.SortOrder = Enum.SortOrder.LayoutOrder
layout.Parent = list
local titleButtons: { [string]: TextButton } = {}

local function titleFocus(): TextButton
	local best = close
	local order = math.huge
	for _, item in titleButtons do
		if item.Selectable and item.LayoutOrder < order then
			best, order = item, item.LayoutOrder
		end
	end
	return best
end
UiKit.focusOnOpen(frame, titleFocus)

local function money(n: number): string
	local s = tostring(math.floor(n))
	local out = ""
	for i = 1, #s do
		out ..= string.sub(s, i, i)
		local left = #s - i
		if left > 0 and left % 3 == 0 then
			out ..= ","
		end
	end
	return "$" .. out
end

local function minutes(seconds: number): string
	return string.format("%d min", math.floor(seconds / 60))
end

local function updateDaily()
	local days = player:GetAttribute("DailyStreak")
	local nextCash = player:GetAttribute("DailyNext")
	streak.Visible = typeof(days) == "number" and days > 0
	if typeof(days) == "number" and days > 0 then
		streak.Text = if typeof(nextCash) == "number"
			then string.format("Daily streak %d  ·  Next reward %s", days, money(nextCash))
			else string.format("Daily streak %d", days)
	end
end
for _, attribute in { "DailyStreak", "DailyNext" } do
	player:GetAttributeChangedSignal(attribute):Connect(updateDaily)
end
updateDaily()

local function render(state: any)
	stats.Text = "This session: " .. minutes(state.session)
	local numbers = {
		money(state.earned),
		tostring(state.stripped),
		tostring(state.contracts),
		tostring(state.codex),
		tostring(state.tier),
		tostring(state.bestStreak),
		if typeof(state.bestLap) == "number" then LapRun.format(state.bestLap) else "-",
		if typeof(state.bestJump) == "number"
			then string.format("%d studs", state.bestJump)
			else "-",
		if typeof(state.bestSale) == "number" then money(state.bestSale) else "-",
	}
	for index, value in cardValues do
		value.Text = numbers[index]
	end
	local selected = GuiService.SelectedObject
	local selectedTitle = selected and selected:IsDescendantOf(list)
	local present: { [string]: boolean } = {}
	for i, title in state.titles do
		local id = title.id
		local row = titleButtons[id]
		if not row then
			local made = Instance.new("TextButton")
			made.Size = UDim2.new(1, 0, 0, 48)
			made.TextWrapped = true
			made.Font = Enum.Font.Gotham
			made.TextSize = 15
			made.TextXAlignment = Enum.TextXAlignment.Left
			Instance.new("UICorner").Parent = made
			local padding = Instance.new("UIPadding")
			padding.PaddingLeft = UDim.new(0, 9)
			padding.PaddingRight = UDim.new(0, 9)
			padding.Parent = made
			made.Activated:Connect(function()
				if made.Selectable then
					Remotes.get("TitleAction"):FireServer("select", id)
				end
			end)
			titleButtons[id] = made
			made.Parent = list
			row = made
		end
		present[id] = true
		row.LayoutOrder = i
		row.Selectable = title.earned == true
		row.AutoButtonColor = row.Selectable
		row.BackgroundColor3 = if title.id == state.selected
			then Color3.fromRGB(60, 110, 70)
			elseif title.earned then Color3.fromRGB(48, 52, 62)
			else Color3.fromRGB(36, 38, 44)
		row.TextColor3 = if title.earned then Color3.new(1, 1, 1) else Color3.fromRGB(140, 140, 150)
		row.Text = string.format(
			"%s  %s",
			title.name,
			if title.id == state.selected
				then "(worn)"
				elseif title.earned then "Wear title"
				else title.how
		)
	end
	for id, row in titleButtons do
		if not present[id] then
			titleButtons[id] = nil
			row:Destroy()
		end
	end
	if frame.Visible and selectedTitle and selected and (not selected.Parent or not selected.Selectable)
		and UiKit.inputMode() == "gamepad"
	then
		GuiService.SelectedObject = titleFocus()
	end
end

Remotes.get("TitleState").OnClientEvent:Connect(function(state: any)
	render(state)
	if state.open and not frame.Visible then
		body.CanvasPosition = Vector2.zero
		frame.Visible = true
	end
end)

button.Activated:Connect(function()
	if frame.Visible then
		frame.Visible = false
	else
		Remotes.get("TitleAction"):FireServer("open")
	end
end)
