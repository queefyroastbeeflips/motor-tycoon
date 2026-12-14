--!strict
-- Auction house screen (flag auction): Buy, Sell and Mine tabs. Display only: the server checks and does everything.
-- Selling: pick a thing, change the price in the box, press Sell. Buying and selling need a second press to confirm.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Remotes = require(Shared:WaitForChild("Remotes"))
local UiKit = require(script.Parent:WaitForChild("UiKit"))
local UiTheme = require(script.Parent:WaitForChild("UiTheme"))

local player = Players.LocalPlayer
local action = Remotes.get("AuctionAction")

local WHITE = UiTheme.COLOR.TextPrimary
local DARK = UiTheme.COLOR.PanelBg
local ROW = UiTheme.COLOR.CardBg
local GREEN = UiTheme.COLOR.Primary
local BLUE = UiTheme.COLOR.Secondary

local gui = Instance.new("ScreenGui")
gui.Name = "AuctionUi"
gui.ResetOnSpawn = false
-- Without this the panel (ZIndex 5, above the HUD) is drawn over its own rows and buttons.
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.Parent = player:WaitForChild("PlayerGui")

local function round(parent: Instance)
	UiTheme.corner(parent :: GuiObject, UiTheme.RADIUS.Button)
end

local function button(
	parent: Instance,
	text: string,
	color: Color3,
	size: UDim2,
	pos: UDim2
): TextButton
	local made = Instance.new("TextButton")
	made.Size = size
	made.Position = pos
	made.TextSize = 15
	made.Text = text
	UiTheme.styleButton(made, "secondary")
	made.BackgroundColor3 = color
	made.Parent = parent
	return made
end

local function text(parent: Instance, size: UDim2, pos: UDim2): TextLabel
	local made = Instance.new("TextLabel")
	made.BackgroundTransparency = 1
	made.Size = size
	made.Position = pos
	made.TextColor3 = WHITE
	made.TextXAlignment = Enum.TextXAlignment.Left
	made.TextWrapped = true
	made.Font = UiTheme.FONT.Body
	made.TextSize = 15
	made.Text = ""
	UiTheme.markStyled(made)
	made.Parent = parent
	return made
end

-- Beside the Sound button; on short phone screens it goes to the right edge under Rolls.
local openButton = button(
	gui,
	"Auction",
	Color3.fromRGB(110, 70, 150),
	UDim2.fromOffset(100, 44),
	UDim2.fromOffset(130, 290)
)
openButton.Visible = false
do
	local camera = workspace.CurrentCamera
	if camera then
		local function layout()
			local short = camera.ViewportSize.Y < 500
			openButton.AnchorPoint = Vector2.new(if short then 1 else 0, 0)
			openButton.Position = if short
				then UDim2.new(1, -14, 0, 152)
				else UDim2.fromOffset(130, 290)
		end
		camera:GetPropertyChangedSignal("ViewportSize"):Connect(layout)
		layout()
	end
end

local frame = Instance.new("Frame")
frame.Name = "AuctionPanel"
frame.Visible = false
frame.ZIndex = 5
UiTheme.stylePanel(frame, { accent = true, radius = UiTheme.RADIUS.Panel, transparency = 0.05 })
frame.Parent = gui
UiKit.fit(frame, 440, 400)

local title = text(frame, UDim2.new(1, -72, 0, 40), UDim2.fromOffset(16, 10))
title.Font = UiTheme.FONT.Display
title.TextColor3 = UiTheme.COLOR.Amber
title.Text = "AUCTION HOUSE"
title.TextSize = 20
local close = button(
	frame,
	"X",
	UiTheme.COLOR.Danger,
	UDim2.fromOffset(44, 44),
	UDim2.new(1, -54, 0, 10)
)

local tabs: { [string]: TextButton } = {}
for index, name in { "Buy", "Sell", "Mine" } do
	tabs[name] =
		button(frame, name, ROW, UDim2.new(1 / 3, -10, 0, 44), UDim2.new((index - 1) / 3, 8, 0, 52))
end

local list = Instance.new("ScrollingFrame")
list.BackgroundTransparency = 1
list.BorderSizePixel = 0
list.Position = UDim2.fromOffset(8, 102)
list.Size = UDim2.new(1, -16, 1, -178)
list.CanvasSize = UDim2.new()
list.AutomaticCanvasSize = Enum.AutomaticSize.Y
list.ScrollBarThickness = 6
list.Parent = frame
local layout = Instance.new("UIListLayout")
layout.Padding = UDim.new(0, 6)
layout.Parent = list

local note = text(frame, UDim2.new(1, -24, 0, 34), UDim2.new(0, 12, 1, -74))
local collect = button(frame, "Collect", ROW, UDim2.new(1, -16, 0, 36), UDim2.new(0, 8, 1, -40))

local state: any = nil
local tab = "Buy"
local armed: string? = nil -- the row waiting for its second press
local prices: { [string]: string } = {} -- what is typed in each sell box

local render: () -> ()

local function addRow(data: any)
	local holder = Instance.new("Frame")
	holder.Size = UDim2.new(1, -8, 0, 52)
	holder.BackgroundColor3 = ROW
	holder.Parent = list
	round(holder)
	local selling = tab == "Sell"
	local label =
		text(holder, UDim2.new(1, if selling then -184 else -104, 1, 0), UDim2.fromOffset(8, 0))
	label.TextSize = 14
	local verb = if tab == "Buy" then "Buy" elseif selling then "Sell" else "Take back"
	local go = button(
		holder,
		if armed == data.id then "Confirm" else verb,
		if tab == "Mine" then BLUE else GREEN,
		UDim2.fromOffset(88, 44),
		UDim2.new(1, -92, 0, 4)
	)
	local box: TextBox? = nil
	if selling then
		label.Text =
			string.format("%s\n%s to %s", data.name, UiKit.money(data.low), UiKit.money(data.high))
		local made = Instance.new("TextBox")
		made.Size = UDim2.fromOffset(74, 44)
		made.Position = UDim2.new(1, -172, 0, 4)
		made.BackgroundColor3 = DARK
		made.TextColor3 = WHITE
		made.Font = Enum.Font.Gotham
		made.TextSize = 16
		made.ClearTextOnFocus = false
		made.Text = prices[data.id] or tostring(math.clamp(data.value, data.low, data.high))
		made.Parent = holder
		round(made)
		made:GetPropertyChangedSignal("Text"):Connect(function()
			prices[data.id] = made.Text
		end)
		box = made
	elseif tab == "Buy" then
		label.Text =
			string.format("%s\n%s from %s", data.name, UiKit.money(data.price), data.seller)
	else
		label.Text = string.format("%s\nlisted at %s", data.name, UiKit.money(data.price))
	end
	go.Activated:Connect(function()
		if tab ~= "Mine" and armed ~= data.id then
			armed = data.id
			render()
			return
		end
		armed = nil
		if tab == "Buy" then
			action:FireServer("buy", data.sellerId, data.id)
		elseif tab == "Sell" then
			local price = tonumber(if box then box.Text else "")
			action:FireServer("list", data.kind, data.id, price)
		else
			action:FireServer("cancel", data.id)
		end
	end)
end

render = function()
	for _, child in list:GetChildren() do
		if child:IsA("Frame") or child:IsA("TextLabel") then
			child:Destroy()
		end
	end
	for name, made in tabs do
		made.BackgroundColor3 = if name == tab then BLUE else ROW
	end
	if not state then
		return
	end
	local rows = if tab == "Buy" then state.buy elseif tab == "Sell" then state.sell else state.mine
	for _, data in rows do
		addRow(data)
	end
	if #rows == 0 then
		local empty = text(list, UDim2.new(1, -8, 0, 52), UDim2.new())
		empty.Text = if tab == "Buy"
			then "Nothing for sale in this server right now."
			elseif tab == "Sell" then "You have no parts or paints to sell."
			else "You have nothing listed."
	end
	collect.Text = "Collect " .. UiKit.money(state.due)
	collect.BackgroundColor3 = if state.due > 0 then GREEN else ROW
end

for name, made in tabs do
	made.Activated:Connect(function()
		tab = name
		armed = nil
		note.Text = if name == "Sell"
			then string.format(
				"The house keeps %d%% of each sale.",
				math.floor(((state and state.fee) or 0.1) * 100 + 0.5)
			)
			else ""
		render()
	end)
end
collect.Activated:Connect(function()
	action:FireServer("collect")
end)
close.Activated:Connect(function()
	frame.Visible = false
end)
openButton.Activated:Connect(function()
	if frame.Visible then
		frame.Visible = false
	else
		action:FireServer("open")
	end
end)

Remotes.get("AuctionState").OnClientEvent:Connect(function(new: any)
	if typeof(new) ~= "table" or typeof(new.buy) ~= "table" then
		return
	end
	state = new
	armed = nil
	note.Text = new.message or note.Text
	render()
	if new.open == true then
		note.Text = ""
		frame.Visible = true
	end
end)

local function showButton()
	openButton.Visible = ReplicatedStorage:GetAttribute("AuctionActive") == true
	if not openButton.Visible then
		frame.Visible = false
	end
end
ReplicatedStorage:GetAttributeChangedSignal("AuctionActive"):Connect(showButton)
showButton()
UiKit.enforce(gui)
UiKit.closeOnB(frame)
UiKit.focusOnOpen(frame, function()
	return tabs[tab]
end)
