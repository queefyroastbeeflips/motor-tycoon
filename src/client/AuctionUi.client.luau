--!strict
-- Auction house screen (flag auction): Buy, Sell and Mine tabs. Display only: the server checks and does everything.
-- Selling: pick a thing, change the price in the box, press Sell. Buying and selling need a second press to confirm.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local GuiService = game:GetService("GuiService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Remotes = require(Shared:WaitForChild("Remotes"))
local UiKit = require(script.Parent:WaitForChild("UiKit"))
local Strings = require(script.Parent:WaitForChild("Strings"))

local player = Players.LocalPlayer
local action = Remotes.get("AuctionAction")

local P = UiKit.PALETTE
local F = UiKit.FONTS
local WHITE = P.TEXT
local DARK = P.INK
local ROW = P.ROW
local GREEN = P.GREEN
local BLUE = P.BLUE

local gui = Instance.new("ScreenGui")
gui.Name = "AuctionUi"
gui.ResetOnSpawn = false
-- Without this the panel (ZIndex 5, above the HUD) is drawn over its own rows and buttons.
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.Parent = player:WaitForChild("PlayerGui")

local function round(parent: Instance)
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 8)
	corner.Parent = parent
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
	made.BackgroundColor3 = color
	made.TextColor3 = WHITE
	made.Font = F.BOLD
	made.TextSize = UiKit.fontSize(UiKit.TYPE_SCALE.HEADING)
	made.Text = text
	made.Parent = parent
	round(made)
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
				then UDim2.new(1, -170, 0, 202)
				else UDim2.fromOffset(130, 290)
		end
		camera:GetPropertyChangedSignal("ViewportSize"):Connect(layout)
		layout()
	end
end

local frame = Instance.new("Frame")
frame.BackgroundColor3 = DARK
frame.Visible = false
frame.ZIndex = 5
frame.Parent = gui
frame:GetPropertyChangedSignal("Visible"):Connect(function()
	gui.DisplayOrder = if frame.Visible then 2 else 0
end)
round(frame)
UiKit.fit(frame, 420, 380)

local title = text(frame, UDim2.new(1, -60, 0, 44), UDim2.fromOffset(12, 0))
title.Text = Strings.t("AUCTION_TITLE")
title.TextSize = 20
local close = button(
	frame,
	Strings.t("CLOSE"),
	Color3.fromRGB(150, 60, 60),
	UDim2.fromOffset(44, 44),
	UDim2.new(1, -48, 0, 4)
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
list.Size = UDim2.new(1, -16, 1, -190)
list.Selectable = false
list.CanvasSize = UDim2.new()
list.AutomaticCanvasSize = Enum.AutomaticSize.Y
list.ScrollBarThickness = 6
list.Parent = frame
local layout = Instance.new("UIListLayout")
layout.Padding = UDim.new(0, 6)
layout.Parent = list

local note = text(frame, UDim2.new(1, -24, 0, 28), UDim2.new(0, 12, 1, -82))
note.TextScaled = true
do
	local limit = Instance.new("UITextSizeConstraint")
	limit.MaxTextSize = 14
	limit.MinTextSize = 10
	limit.Parent = note
end
local collect = button(
	frame,
	Strings.t("AUCTION_COLLECT"),
	ROW,
	UDim2.new(1, -16, 0, 44),
	UDim2.new(0, 8, 1, -50)
)

local state: any = nil
local tab = "Buy"
local armed: string? = nil -- the row waiting for its second press
local prices: { [string]: string } = {} -- what is typed in each sell box
local isLoading = false
local errorText: string? = nil
local pendingToken = 0
local primaryControl: GuiObject? = nil

local render: () -> ()

local function requestOpen()
	pendingToken += 1
	local token = pendingToken
	isLoading = true
	errorText = nil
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

local function addRow(data: any)
	local holder = Instance.new("Frame")
	holder.Size = UDim2.new(1, -8, 0, 52)
	holder.BackgroundColor3 = ROW
	holder.Parent = list
	round(holder)
	local selling = tab == "Sell"
	local label =
		text(holder, UDim2.new(1, if selling then -184 else -104, 1, 0), UDim2.fromOffset(8, 0))
	label.TextScaled = true
	do
		local limit = Instance.new("UITextSizeConstraint")
		limit.MaxTextSize = 14
		limit.MinTextSize = UiKit.MIN_READABLE_TEXT
		limit.Parent = label
	end
	local verb = if tab == "Buy" then "Buy" elseif selling then "Sell" else "Take back"
	local isArmed = tab ~= "Mine" and armed == data.id
	local go = button(
		holder,
		if isArmed then "Confirm?" else verb,
		if isArmed then P.AMBER elseif tab == "Mine" then BLUE else GREEN,
		UDim2.fromOffset(88, 44),
		UDim2.new(1, -92, 0, 4)
	)
	if isArmed then
		go.TextColor3 = P.ON_GOLD
	end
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
	primaryControl = nil
	for name, made in tabs do
		made.BackgroundColor3 = if name == tab then BLUE else ROW
	end
	if errorText then
		local box = Instance.new("Frame")
		box.Size = UDim2.new(1, -8, 0, 108)
		box.BackgroundColor3 = ROW
		box.Parent = list
		round(box)
		local msg = text(box, UDim2.new(1, -16, 0, 44), UDim2.fromOffset(8, 8))
		msg.TextXAlignment = Enum.TextXAlignment.Center
		msg.TextColor3 = P.ERROR
		msg.Text = "Error: " .. errorText
		local retry =
			button(box, "Retry", BLUE, UDim2.fromOffset(140, 44), UDim2.new(0.5, -70, 0, 56))
		retry.Activated:Connect(function()
			requestOpen()
			render()
		end)
		primaryControl = retry
	elseif isLoading and not state then
		local loadingMsg = text(list, UDim2.new(1, -8, 0, 52), UDim2.new())
		loadingMsg.TextXAlignment = Enum.TextXAlignment.Center
		loadingMsg.TextColor3 = P.MUTED
		loadingMsg.Text = "Loading auction house..."
	elseif not state then
		local empty = text(list, UDim2.new(1, -8, 0, 52), UDim2.new())
		empty.TextXAlignment = Enum.TextXAlignment.Center
		empty.TextColor3 = P.MUTED
		empty.Text = "No auction data yet."
	else
		local rows = if tab == "Buy"
			then state.buy
			elseif tab == "Sell" then state.sell
			else state.mine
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
		collect.Text = if state.due > 0
			then "Collect " .. UiKit.money(state.due)
			else "Collect $0 (None)"
		collect.AutoButtonColor = state.due > 0
		collect.BackgroundColor3 = if state.due > 0 then GREEN else P.DISABLED
	end
	if
		frame.Visible
		and string.sub(UserInputService:GetLastInputType().Name, 1, 7) == "Gamepad"
		and not (GuiService.SelectedObject and GuiService.SelectedObject:IsDescendantOf(frame))
	then
		GuiService.SelectedObject = primaryControl or tabs[tab]
	end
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
		frame.Visible = true
		requestOpen()
		render()
	end
end)

Remotes.get("AuctionState").OnClientEvent:Connect(function(new: any)
	pendingToken += 1
	isLoading = false
	if typeof(new) ~= "table" then
		errorText = "Invalid auction data received."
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
		errorText = "Auction listings are incomplete."
		if frame.Visible then
			render()
		end
		return
	end
	errorText = nil
	state = new
	armed = nil
	if new.open == true then
		note.Text = new.message or ""
		frame.Visible = true
	elseif new.message ~= nil then
		note.Text = new.message
	end
	render()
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
