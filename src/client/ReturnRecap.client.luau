--!strict
-- A short, reopenable recap of work and rewards from the last visit.
local Players = game:GetService("Players")
local GuiService = game:GetService("GuiService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local UiKit = require(script.Parent:WaitForChild("UiKit"))
local UiTheme = require(script.Parent:WaitForChild("UiTheme"))

local shared = ReplicatedStorage:WaitForChild("Shared")
local Remotes = require(shared:WaitForChild("Remotes"))
local ReturnRecap = require(shared:WaitForChild("Config"):WaitForChild("ReturnRecap"))
local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

local gui = Instance.new("ScreenGui")
gui.Name = "ReturnRecap"
gui.ResetOnSpawn = false
gui.DisplayOrder = 12
gui.Enabled = false
gui.Parent = playerGui

local menuButton = Instance.new("TextButton")
menuButton.Name = "LastVisitButton"
menuButton.Text = "Last visit"
menuButton.Size = UDim2.fromOffset(104, 44)
menuButton.Parent = gui -- HudDock moves this into its menu
menuButton.Visible = false

local panel = Instance.new("Frame")
panel.Name = "RecapPanel"
panel.Visible = false
panel.Active = true
UiTheme.stylePanel(panel, { accent = true, radius = UiTheme.RADIUS.Panel, transparency = 0.05 })
panel.Parent = gui
UiKit.fit(panel, 480, 396)

local title = Instance.new("TextLabel")
title.BackgroundTransparency = 1
title.Position = UDim2.fromOffset(16, 10)
title.Size = UDim2.new(1, -74, 0, 40)
title.Font = UiTheme.FONT.Display
title.Text = "LAST VISIT"
title.TextColor3 = UiTheme.COLOR.Amber
title.TextSize = 20
title.TextXAlignment = Enum.TextXAlignment.Left
UiTheme.markStyled(title)
title.Parent = panel

local close = UiKit.addCloseButton(panel)
UiTheme.styleButton(close, "danger")
close.Position = UDim2.new(1, -54, 0, 10)
UiKit.closeOnB(panel)
UiKit.focusOnOpen(panel, function()
	return close
end)

local list = Instance.new("ScrollingFrame")
list.Position = UDim2.fromOffset(12, 58)
list.Size = UDim2.new(1, -24, 1, -70)
list.AutomaticCanvasSize = Enum.AutomaticSize.Y
list.CanvasSize = UDim2.fromOffset(0, 0)
list.ScrollingDirection = Enum.ScrollingDirection.Y
list.ScrollBarThickness = 5
list.ScrollBarImageColor3 = UiTheme.COLOR.Amber
list.Active = true
list.BackgroundTransparency = 1
UiTheme.markStyled(list)
list.Parent = panel
local layout = Instance.new("UIListLayout")
layout.Padding = UDim.new(0, 8)
layout.SortOrder = Enum.SortOrder.LayoutOrder
layout.Parent = list

type View = { frame: Frame, label: TextLabel, go: TextButton, destination: string? }
local views: { View } = {}
for i = 1, ReturnRecap.ROW_COUNT do
	local frame = Instance.new("Frame")
	frame.LayoutOrder = i
	frame.Size = UDim2.new(1, -8, 0, 54)
	frame.AutomaticSize = Enum.AutomaticSize.Y
	frame.Visible = false
	UiTheme.styleCard(frame, UiTheme.RADIUS.Card)
	frame.Parent = list

	local label = Instance.new("TextLabel")
	label.Position = UDim2.fromOffset(12, 5)
	label.Size = UDim2.new(1, -24, 0, 44)
	label.AutomaticSize = Enum.AutomaticSize.Y
	label.BackgroundTransparency = 1
	label.Font = UiTheme.FONT.Body
	label.TextColor3 = UiTheme.COLOR.TextPrimary
	label.TextSize = math.round(15 * UiKit.textScale())
	label.TextWrapped = true
	label.TextXAlignment = Enum.TextXAlignment.Left
	UiTheme.markStyled(label)
	label.Parent = frame

	local go = Instance.new("TextButton")
	go.AnchorPoint = Vector2.new(1, 0)
	go.Position = UDim2.new(1, -6, 0, 5)
	go.Size = UDim2.fromOffset(64, 44)
	go.Text = "Track"
	go.TextSize = 14
	UiTheme.styleButton(go, "amber")
	go.Parent = frame

	local view: View = { frame = frame, label = label, go = go }
	views[i] = view
	go.Activated:Connect(function()
		if view.destination then
			Remotes.get("RecapWaypoint"):FireServer(view.destination)
			panel.Visible = false
		end
	end)
end

local opened = false
local function refresh()
	local rows = ReturnRecap.rows(function(key)
		return player:GetAttribute(key)
	end, UiKit.money)
	local bySlot: { [number]: ReturnRecap.Row } = {}
	for _, row in rows do
		bySlot[row.slot] = row
	end
	for slot, view in views do
		local row = bySlot[slot]
		view.frame.Visible = row ~= nil
		if row then
			view.destination = row.destination
			view.label.Text = row.text
			view.label.Size = UDim2.new(1, if row.destination then -80 else -20, 0, 44)
			view.go.Visible = row.destination ~= nil
		else
			view.destination = nil
		end
	end
	gui.Enabled = #rows > 0
	if not gui.Enabled then
		panel.Visible = false
	elseif
		not opened
		and player:GetAttribute("SaveStatus") == "ready"
		and not playerGui:FindFirstChild("LoadingScreen")
	then
		opened = true
		local character = player.Character
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		-- A late reward can go straight into Last visit while the player is driving or using another panel.
		if
			not (humanoid and (humanoid.SeatPart or humanoid.MoveDirection.Magnitude > 0))
			and not UiKit.hasOpenPanel()
			and not UserInputService:GetFocusedTextBox()
			and not GuiService.SelectedObject
			and not player:GetAttribute("BuildingYard")
			and not player:GetAttribute("PlacingMachine")
		then
			panel.Visible = true
		end
	end
end

menuButton.Activated:Connect(function()
	opened = true
	list.CanvasPosition = Vector2.zero
	panel.Visible = gui.Enabled
end)
for _, key in ReturnRecap.ATTRIBUTES do
	player:GetAttributeChangedSignal(key):Connect(refresh)
end
player:GetAttributeChangedSignal("SaveStatus"):Connect(refresh)
playerGui.ChildRemoved:Connect(function(child)
	if child.Name == "LoadingScreen" then
		refresh()
	end
end)
refresh()
