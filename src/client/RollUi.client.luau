-- Roll screen (flag rolls). Shows every outcome and its percentage before the Roll button. Display only: the server
-- decides what may be rolled, charges Bolts and picks the result. State arrives in RollState.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Remotes = require(Shared:WaitForChild("Remotes"))
local UiKit = require(script.Parent:WaitForChild("UiKit"))
local UiTheme = require(script.Parent:WaitForChild("UiTheme"))

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

local WHITE = UiTheme.COLOR.TextPrimary
local GOLD = UiTheme.COLOR.Amber

local gui = Instance.new("ScreenGui")
gui.Name = "RollUi"
gui.ResetOnSpawn = false
gui.Parent = playerGui

local function round(parent: Instance, radius: number)
	UiTheme.corner(parent :: GuiObject, radius)
end

local function makeButton(
	parent: Instance,
	label: string,
	color: Color3,
	size: UDim2,
	pos: UDim2
): TextButton
	local button = Instance.new("TextButton")
	button.Size = size
	button.Position = pos
	button.TextSize = 16
	button.Text = label
	UiTheme.styleButton(button, "secondary")
	button.BackgroundColor3 = color
	button.Parent = parent
	return button
end

local function makeText(
	parent: Instance,
	size: UDim2,
	pos: UDim2,
	textSize: number,
	color: Color3
): TextLabel
	local label = Instance.new("TextLabel")
	label.BackgroundTransparency = 1
	label.Size = size
	label.Position = pos
	label.TextColor3 = color
	label.TextXAlignment = Enum.TextXAlignment.Left
	label.TextWrapped = true
	label.Font = UiTheme.FONT.Body
	label.TextSize = textSize
	UiTheme.markStyled(label)
	label.Parent = parent
	return label
end

-- Beside the Stats button. On short phone screens the bottom button row sits there, so it goes to the right edge.
local openButton = makeButton(
	gui,
	"Rolls",
	Color3.fromRGB(150, 110, 40),
	UDim2.fromOffset(100, 44),
	UDim2.fromOffset(130, 240)
)
openButton.Visible = false
do
	local camera = workspace.CurrentCamera
	if camera then
		local function layout()
			local short = camera.ViewportSize.Y < 500
			openButton.AnchorPoint = Vector2.new(if short then 1 else 0, 0)
			openButton.Position = if short
				then UDim2.new(1, -14, 0, 100)
				else UDim2.fromOffset(130, 240)
		end
		camera:GetPropertyChangedSignal("ViewportSize"):Connect(layout)
		layout()
	end
end

local frame = Instance.new("Frame")
frame.Name = "RollPanel"
frame.Visible = false
UiTheme.stylePanel(frame, { accent = true, radius = UiTheme.RADIUS.Panel, transparency = 0.05 })
frame.Parent = gui
frame:GetPropertyChangedSignal("Visible"):Connect(function()
	gui.DisplayOrder = if frame.Visible then 1 else 0
end)

-- One tab per crate, in the order the server sends them.
local tabs: { TextButton } = {}
for i = 1, 2 do
	local tab = makeButton(
		frame,
		"",
		Color3.fromRGB(46, 49, 58),
		UDim2.fromOffset(92, 44),
		UDim2.fromOffset(14 + (i - 1) * 98, 6)
	)
	tab.Name = "Tab" .. i
	tabs[i] = tab
end
local close = makeButton(
	frame,
	"X",
	Color3.fromRGB(140, 55, 55),
	UDim2.fromOffset(44, 44),
	UDim2.new(1, -52, 0, 6)
)
close.Name = "Close"
local bolts = makeText(frame, UDim2.new(1, -28, 0, 24), UDim2.fromOffset(14, 54), 18, GOLD)

local list = Instance.new("ScrollingFrame")
list.Size = UDim2.new(1, -28, 1, -188)
list.Position = UDim2.fromOffset(14, 82)
list.BackgroundColor3 = Color3.fromRGB(40, 43, 52)
list.BorderSizePixel = 0
list.ScrollBarThickness = 8
list.AutomaticCanvasSize = Enum.AutomaticSize.Y
list.CanvasSize = UDim2.new()
list.Parent = frame
round(list, 8)

local odds = makeText(list, UDim2.new(1, -20, 0, 0), UDim2.fromOffset(8, 4), 16, WHITE)
odds.AutomaticSize = Enum.AutomaticSize.Y
odds.TextYAlignment = Enum.TextYAlignment.Top

local result = makeText(frame, UDim2.new(1, -28, 0, 44), UDim2.new(0, 14, 1, -102), 16, GOLD)
local rollButton = makeButton(
	frame,
	"Roll",
	Color3.fromRGB(50, 140, 80),
	UDim2.new(1, -28, 0, 48),
	UDim2.new(0, 14, 1, -56)
)
UiKit.enforce(gui)
UiKit.closeOnB(frame)
UiKit.focusOnOpen(frame, function()
	return rollButton
end)

-- All the odds must be readable before rolling, so a short screen (phone) gets a taller panel and tighter rows.
do
	local camera = workspace.CurrentCamera
	if camera then
		local function layout()
			local short = camera.ViewportSize.Y < 500
			UiKit.fit(frame, 460, if short then 400 else 440)
			if short then
				frame.Size = UDim2.new(0.92, 0, 1, -66) -- everything under the top bar
				frame.Position = UDim2.new(0.5, 0, 0.5, 29)
			end
			bolts.Position = if short then UDim2.new(0.5, 0, 0, 16) else UDim2.fromOffset(14, 54)
			bolts.Size = UDim2.new(if short then 0.35 else 1, if short then 0 else -28, 0, 24)
			list.Position = UDim2.fromOffset(14, if short then 54 else 82)
			list.Size = UDim2.new(1, -28, 1, if short then -144 else -188)
			odds.TextSize = if short then 14 else 16
			result.Position = UDim2.new(0, 14, 1, if short then -88 else -102)
			result.Size = UDim2.new(1, -28, 0, if short then 34 else 44)
			result.TextSize = if short then 14 else 16
		end
		camera:GetPropertyChangedSignal("ViewportSize"):Connect(layout)
		layout()
	end
end

local crateId: string? = nil
local waiting = false

openButton.Activated:Connect(function()
	if frame.Visible then
		frame.Visible = false
	else
		result.Text = ""
		Remotes.get("RollAction"):FireServer("open")
	end
end)
close.Activated:Connect(function()
	frame.Visible = false
end)
rollButton.Activated:Connect(function()
	if waiting or not crateId then
		return
	end
	waiting = true
	result.Text = "Rolling..."
	Remotes.get("RollAction"):FireServer("roll", crateId)
	-- A dropped request must not leave the button stuck.
	task.delay(5, function()
		waiting = false
	end)
end)

local last: any = nil
local selected = 1

local function render()
	local state = last
	local crate = state and (state.crates[selected] or state.crates[1])
	if not crate then
		return
	end
	crateId = crate.id
	for i, tab in tabs do
		local other = state.crates[i]
		tab.Visible = other ~= nil
		tab.Text = if other then other.tab else ""
		tab.BackgroundColor3 = if i == selected
			then Color3.fromRGB(60, 110, 170)
			else Color3.fromRGB(46, 49, 58)
	end
	bolts.Text = string.format("Gold Bolts: %d", state.bolts)
	odds.Text = table.concat(crate.lines, "\n")
	local canRoll = state.allowed == true and state.bolts >= crate.price
	rollButton.Text = if state.allowed ~= true
		then "Not available for your account"
		else string.format("Roll %s (%d Bolts)", crate.name, crate.price)
	rollButton.AutoButtonColor = canRoll
	rollButton.BackgroundColor3 = if canRoll
		then Color3.fromRGB(50, 140, 80)
		else Color3.fromRGB(85, 85, 90)
end

for i, tab in tabs do
	tab.Activated:Connect(function()
		selected = i
		result.Text = ""
		render()
	end)
end

Remotes.get("RollState").OnClientEvent:Connect(function(state: any)
	if typeof(state) ~= "table" or typeof(state.crates) ~= "table" then
		return
	end
	waiting = false
	last = state
	result.Text = state.message or ""
	render()
	if state.open == true then
		frame.Visible = true
	end
end)

local function showButton()
	openButton.Visible = ReplicatedStorage:GetAttribute("RollsActive") == true
	if not openButton.Visible then
		frame.Visible = false
	end
end
ReplicatedStorage:GetAttributeChangedSignal("RollsActive"):Connect(showButton)
showButton()
