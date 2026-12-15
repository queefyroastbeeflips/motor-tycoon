--!strict
-- Stats and titles panel (button "Stats"). Display only: choosing a title goes to the server through TitleAction and
-- the server checks it is earned. State arrives in TitleState.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local GuiService = game:GetService("GuiService")
local UserInputService = game:GetService("UserInputService")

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
button.AnchorPoint = Vector2.new(0, 0)
button.Position = UDim2.fromOffset(12, 240)
button.Size = UDim2.fromOffset(110, 44)
button.BackgroundColor3 = Color3.fromRGB(70, 90, 140)
button.TextColor3 = Color3.new(1, 1, 1)
button.Font = Enum.Font.GothamBold
button.TextSize = 18
button.Text = "Stats"
button.Parent = gui
-- Short phone screens: move up so this stays clear of the bottom button row (planner Q29).
do
	local camera = workspace.CurrentCamera
	if camera then
		local function layout()
			button.Position = UDim2.fromOffset(12, if camera.ViewportSize.Y < 500 then 100 else 240)
		end
		camera:GetPropertyChangedSignal("ViewportSize"):Connect(layout)
		layout()
	end
end
local buttonCorner = Instance.new("UICorner")
buttonCorner.CornerRadius = UDim.new(0, 8)
buttonCorner.Parent = button

local UiKit = require(script.Parent:WaitForChild("UiKit"))
local Strings = require(script.Parent:WaitForChild("Strings"))
local P = UiKit.PALETTE
local F = UiKit.FONTS

local frame = Instance.new("Frame")
frame.AnchorPoint = Vector2.new(0.5, 0.5)
frame.Position = UDim2.new(0.5, 0, 0.5, 40) -- below the goal banner
frame.Size = UDim2.fromOffset(460, 486)
frame.BackgroundColor3 = P.INK
frame.Visible = false
-- While open, draw above the main HUD's bottom buttons (short phones, QA 51). Closed, leave the order alone so the
-- Stats button never sits on top of the Yard panel.
frame:GetPropertyChangedSignal("Visible"):Connect(function()
	gui.DisplayOrder = if frame.Visible then 1 else 0
end)
frame.Parent = gui
UiKit.fit(frame, 460, 420)
UiKit.enforce(gui)
UiKit.closeOnB(frame)
UiKit.focusOnOpen(frame, function()
	for _, d in frame:GetDescendants() do
		if d:IsA("GuiButton") and d.Visible and d.Name ~= "Close" then
			return d
		end
	end
	return frame:FindFirstChild("Close") :: GuiObject?
end)
local frameCorner = Instance.new("UICorner")
frameCorner.CornerRadius = UDim.new(0, 10)
frameCorner.Parent = frame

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
	l.TextColor3 = Color3.new(1, 1, 1)
	l.TextXAlignment = Enum.TextXAlignment.Left
	l.Font = if bold then F.BOLD else F.REGULAR
	l.TextSize = UiKit.fontSize(textSize)
	l.Parent = parent
	return l
end

local titleLabel = text(frame, UDim2.new(0.55, -20, 0, 34), UDim2.fromOffset(14, 8), 22, true)
titleLabel.Text = "Stats and Titles"
titleLabel.TextScaled = true
do
	local limit = Instance.new("UITextSizeConstraint")
	limit.MaxTextSize = 22
	limit.MinTextSize = 12
	limit.Parent = titleLabel
end

local close = Instance.new("TextButton")
close.Name = "Close"
close.Size = UDim2.fromOffset(44, 44)
close.Position = UDim2.new(1, -50, 0, 4)
close.BackgroundTransparency = 1
close.TextColor3 = Color3.new(1, 1, 1)
close.Font = Enum.Font.GothamBold
close.TextSize = 22
close.Text = "X"
close.Parent = frame

-- This session's time sits in the title row; cards and titles scroll together so short phone screens keep both usable.
local stats = text(frame, UDim2.new(0.45, -54, 0, 24), UDim2.new(0.55, 0, 0, 13), 14, false)
stats.TextXAlignment = Enum.TextXAlignment.Right
stats.TextColor3 = Color3.fromRGB(160, 166, 178)
stats.TextScaled = true
do
	local limit = Instance.new("UITextSizeConstraint")
	limit.MaxTextSize = 14
	limit.MinTextSize = 10
	limit.Parent = stats
end

local bodyScroll = Instance.new("ScrollingFrame")
bodyScroll.Position = UDim2.fromOffset(14, 52)
bodyScroll.Size = UDim2.new(1, -28, 1, -60)
bodyScroll.BackgroundTransparency = 1
bodyScroll.BorderSizePixel = 0
bodyScroll.ScrollBarThickness = 6
bodyScroll.Selectable = false
bodyScroll.CanvasSize = UDim2.new()
bodyScroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
bodyScroll.Parent = frame
local bodyLayout = Instance.new("UIListLayout")
bodyLayout.Padding = UDim.new(0, 8)
bodyLayout.SortOrder = Enum.SortOrder.LayoutOrder
bodyLayout.Parent = bodyScroll

local cards = Instance.new("Frame")
cards.LayoutOrder = 1
cards.Size = UDim2.new(1, -8, 0, 196)
cards.BackgroundTransparency = 1
cards.Parent = bodyScroll
local cardGrid = Instance.new("UIGridLayout")
cardGrid.CellSize = UDim2.new(0.333, -6, 0, 60)
cardGrid.CellPadding = UDim2.fromOffset(6, 8)
cardGrid.SortOrder = Enum.SortOrder.LayoutOrder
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
	card.BackgroundColor3 = P.CARD
	card.Parent = cards
	Instance.new("UICorner").Parent = card
	local value = Instance.new("TextLabel")
	value.Position = UDim2.fromOffset(6, 5)
	value.Size = UDim2.new(1, -12, 0, 30)
	value.BackgroundTransparency = 1
	value.Font = F.TITLE
	value.TextColor3 = P.GOLD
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
	label.Font = F.BODY
	label.TextColor3 = P.MUTED
	label.TextScaled = true
	label.Text = caption
	label.Parent = card
	local captionLimit = Instance.new("UITextSizeConstraint")
	captionLimit.MaxTextSize = 13
	captionLimit.Parent = label
	table.insert(cardValues, value)
end

local list = Instance.new("Frame")
list.LayoutOrder = 2
list.Size = UDim2.new(1, -8, 0, 0)
list.AutomaticSize = Enum.AutomaticSize.Y
list.BackgroundTransparency = 1
list.Parent = bodyScroll
local layout = Instance.new("UIListLayout")
layout.Padding = UDim.new(0, 4)
layout.Parent = list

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

local lastState: any = nil
local isLoading = false
local errorText: string? = nil
local pendingToken = 0
local primaryControl: GuiObject? = nil

local render: (state: any) -> ()

local function requestOpen()
	pendingToken += 1
	local token = pendingToken
	isLoading = true
	errorText = nil
	Remotes.get("TitleAction"):FireServer("open")
	task.delay(4, function()
		if pendingToken == token and isLoading then
			isLoading = false
			errorText = Strings.t("STATS_LOAD_ERROR")
			if frame.Visible then
				render(lastState)
			end
		end
	end)
end

local function clearTitles()
	for _, child in list:GetChildren() do
		if child:IsA("GuiObject") then
			child:Destroy()
		end
	end
end

local function addMessageRow(message: string, color: Color3, showRetry: boolean)
	local box = Instance.new("Frame")
	box.Size = UDim2.new(1, 0, 0, if showRetry then 96 else 52)
	box.BackgroundColor3 = P.ROW
	box.Parent = list
	Instance.new("UICorner", box).CornerRadius = UDim.new(0, 6)

	local msg = text(box, UDim2.new(1, -16, 0, 38), UDim2.fromOffset(8, 6), 14, false)
	msg.TextXAlignment = Enum.TextXAlignment.Center
	msg.TextColor3 = color
	msg.TextWrapped = true
	msg.Text = message

	if showRetry then
		local retry = Instance.new("TextButton")
		retry.Size = UDim2.fromOffset(140, 44)
		retry.Position = UDim2.new(0.5, -70, 0, 46)
		retry.BackgroundColor3 = P.BLUE
		retry.TextColor3 = P.TEXT
		retry.Font = F.BOLD
		retry.TextSize = 15
		retry.Text = Strings.t("RETRY")
		retry.Parent = box
		Instance.new("UICorner", retry).CornerRadius = UDim.new(0, 8)
		retry.Activated:Connect(function()
			requestOpen()
			render(lastState)
		end)
		primaryControl = retry
	end
end

render = function(state: any)
	clearTitles()
	primaryControl = nil
	if errorText then
		stats.Text = Strings.t("UNAVAILABLE")
		addMessageRow(Strings.fmt("STATS_ERROR_PREFIX_FMT", errorText), P.ERROR, true)
	elseif isLoading and not state then
		stats.Text = Strings.t("LOADING")
		addMessageRow(Strings.t("STATS_LOADING_LIST"), P.MUTED, false)
	elseif not state then
		stats.Text = "-"
		addMessageRow(Strings.t("STATS_EMPTY"), P.MUTED, true)
	else
		stats.Text = Strings.fmt("STATS_SESSION_FMT", minutes(state.session or 0))
		local numbers = {
			money(state.earned or 0),
			tostring(state.stripped or 0),
			tostring(state.contracts or 0),
			tostring(state.codex or 0),
			tostring(state.tier or 0),
			tostring(state.bestStreak or 0),
			if typeof(state.bestLap) == "number" then LapRun.format(state.bestLap) else "-",
			if typeof(state.bestJump) == "number"
				then string.format("%d studs", state.bestJump)
				else "-",
			if typeof(state.bestSale) == "number" then money(state.bestSale) else "-",
		}
		for index, value in cardValues do
			value.Text = numbers[index]
		end
		local titles = if typeof(state.titles) == "table" then state.titles else {}
		if #titles == 0 then
			addMessageRow("No titles unlocked yet. Keep playing to earn titles!", P.MUTED, false)
		else
			for i, title in titles do
				local row = Instance.new("TextButton")
				row.LayoutOrder = i
				row.Size = UDim2.new(1, 0, 0, 44)
				row.AutoButtonColor = title.earned
				row.BackgroundColor3 = if title.id == state.selected
					then Color3.fromRGB(60, 110, 70)
					elseif title.earned then P.ROW
					else P.INK
				row.TextColor3 = if title.earned then P.TEXT else P.MUTED
				row.Font = F.BODY
				row.TextScaled = true
				row.TextTruncate = Enum.TextTruncate.AtEnd
				row.TextXAlignment = Enum.TextXAlignment.Left
				local tag = if title.id == state.selected
					then "[Worn]"
					elseif title.earned then "[Earned]"
					else "[Locked]"
				row.Text = string.format(
					"  %s %s  -  %s",
					tag,
					title.name,
					if title.id == state.selected
						then "Equipped"
						elseif title.earned then "Tap to wear"
						else title.how
				)
				row.Parent = list
				local rowLimit = Instance.new("UITextSizeConstraint")
				rowLimit.MaxTextSize = 15
				rowLimit.MinTextSize = UiKit.MIN_READABLE_TEXT
				rowLimit.Parent = row
				local corner = Instance.new("UICorner")
				corner.CornerRadius = UDim.new(0, 6)
				corner.Parent = row
				row.Activated:Connect(function()
					if title.earned then
						Remotes.get("TitleAction"):FireServer("select", title.id)
					end
				end)
				if not primaryControl and title.earned then
					primaryControl = row
				end
			end
		end
	end
	if
		frame.Visible
		and string.sub(UserInputService:GetLastInputType().Name, 1, 7) == "Gamepad"
		and not (GuiService.SelectedObject and GuiService.SelectedObject:IsDescendantOf(frame))
	then
		GuiService.SelectedObject = primaryControl or close
	end
end

Remotes.get("TitleState").OnClientEvent:Connect(function(state: any)
	pendingToken += 1
	isLoading = false
	if typeof(state) ~= "table" then
		errorText = "Invalid stats data received."
		if frame.Visible then
			render(lastState)
		end
		return
	end
	if typeof(state.error) == "string" and state.error ~= "" then
		errorText = state.error
		if frame.Visible then
			render(lastState)
		end
		return
	end
	errorText = nil
	lastState = state
	if state.open then
		frame.Visible = true
	end
	render(state)
end)

button.Activated:Connect(function()
	if frame.Visible then
		frame.Visible = false
	else
		frame.Visible = true
		requestOpen()
		render(lastState)
	end
end)
close.Activated:Connect(function()
	frame.Visible = false
end)
