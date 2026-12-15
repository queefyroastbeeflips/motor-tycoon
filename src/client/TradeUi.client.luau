--!strict
-- Trade window (flag trading, docs/TRADING_SPEC.md "UI"). Display only: the server checks and does everything, and the
-- client only ever sends ids ({ kind, id }), never a name, a value or coins. Two panels (yours, theirs), tabs for
-- Vehicles, Skins, Parts and Items, a yellow flash when the other player changes their offer, and a Lock and a Confirm
-- button with a 3 second countdown. A "Trade" prompt shows on nearby players. Nothing shows unless the server has
-- turned trading on (ReplicatedStorage attribute TradingEnabled). Not built yet: the 3D preview of an offered vehicle.
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Remotes = require(Shared:WaitForChild("Remotes"))
local Strings = require(script.Parent:WaitForChild("Strings"))
local UiKit = require(script.Parent:WaitForChild("UiKit"))

local player = Players.LocalPlayer

local P = UiKit.PALETTE
local F = UiKit.FONTS
local WHITE = P.TEXT
local DARK = P.INK
local ROW = P.ROW
local GREEN = P.GREEN
local BLUE = P.BLUE
local RED = P.RED
local YELLOW = P.GOLD

local TABS =
	{ { "vehicle", "Vehicles" }, { "skin", "Skins" }, { "part", "Parts" }, { "item", "Items" } }

local gui = Instance.new("ScreenGui")
gui.Name = "TradeUi"
gui.ResetOnSpawn = false
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.Parent = player:WaitForChild("PlayerGui")

local function round(parent: Instance)
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 8)
	corner.Parent = parent
end

local function button(
	parent: Instance,
	label: string,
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
	made.TextSize = UiKit.fontSize(UiKit.TYPE_SCALE.BODY)
	made.Text = label
	made.Parent = parent
	round(made)
	return made
end

local function label(parent: Instance, size: UDim2, pos: UDim2): TextLabel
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

local function listIn(parent: Instance, pos: UDim2, size: UDim2): ScrollingFrame
	local list = Instance.new("ScrollingFrame")
	list.BackgroundColor3 = ROW
	list.BorderSizePixel = 0
	list.Position = pos
	list.Size = size
	list.Selectable = false
	list.CanvasSize = UDim2.new()
	list.AutomaticCanvasSize = Enum.AutomaticSize.Y
	list.ScrollBarThickness = 6
	list.Parent = parent
	round(list)
	local layout = Instance.new("UIListLayout")
	layout.Padding = UDim.new(0, 4)
	layout.Parent = list
	return list
end

-- ---- the window ----
local frame = Instance.new("Frame")
frame.BackgroundColor3 = DARK
frame.Visible = false
frame.ZIndex = 5
frame.Parent = gui
round(frame)
UiKit.fit(frame, 560, 460)

local title = label(frame, UDim2.new(1, -60, 0, 40), UDim2.fromOffset(12, 0))
title.TextScaled = true
do
	local limit = Instance.new("UITextSizeConstraint")
	limit.MaxTextSize = 20
	limit.MinTextSize = 12
	limit.Parent = title
end
local cancelButton = button(frame, "X", RED, UDim2.fromOffset(44, 44), UDim2.new(1, -48, 0, 2))

local yoursTitle = label(frame, UDim2.new(0.5, -14, 0, 22), UDim2.fromOffset(10, 44))
local theirsTitle = label(frame, UDim2.new(0.5, -14, 0, 22), UDim2.new(0.5, 4, 0, 44))
for _, header in { yoursTitle, theirsTitle } do
	header.TextScaled = true
	local limit = Instance.new("UITextSizeConstraint")
	limit.MaxTextSize = 14
	limit.MinTextSize = 10
	limit.Parent = header
end
local yours = listIn(frame, UDim2.fromOffset(8, 68), UDim2.new(0.5, -12, 0, 110))
local theirs = listIn(frame, UDim2.new(0.5, 4, 0, 68), UDim2.new(0.5, -12, 0, 110))

local tabButtons: { [string]: TextButton } = {}
for index, tab in TABS do
	local tabBtn = button(
		frame,
		tab[2],
		ROW,
		UDim2.new(0.25, -8, 0, 44),
		UDim2.new((index - 1) / 4, 8, 0, 184)
	)
	tabBtn.TextScaled = true
	local limit = Instance.new("UITextSizeConstraint")
	limit.MaxTextSize = 15
	limit.MinTextSize = 10
	limit.Parent = tabBtn
	tabButtons[tab[1]] = tabBtn
end
local inventory = listIn(frame, UDim2.fromOffset(8, 232), UDim2.new(1, -16, 1, -322))
local note = label(frame, UDim2.new(1, -24, 0, 34), UDim2.new(0, 12, 1, -86))
note.TextScaled = true
do
	local limit = Instance.new("UITextSizeConstraint")
	limit.MaxTextSize = 14
	limit.MinTextSize = 10
	limit.Parent = note
end
local lockButton = button(frame, "Lock", BLUE, UDim2.new(0.5, -12, 0, 44), UDim2.new(0, 8, 1, -48))
local confirmButton =
	button(frame, "Confirm", GREEN, UDim2.new(0.5, -12, 0, 44), UDim2.new(0.5, 4, 1, -48))

local function layoutTrade()
	local camera = Workspace.CurrentCamera
	local short = camera ~= nil and camera.ViewportSize.Y < 500
	if short then
		title.Size = UDim2.new(0.45, -16, 0, 36)
		title.Position = UDim2.fromOffset(10, 2)
		note.Size = UDim2.new(0.55, -56, 0, 34)
		note.Position = UDim2.new(0.45, 0, 0, 4)
		yoursTitle.Size = UDim2.new(0.45, -14, 0, 18)
		yoursTitle.Position = UDim2.fromOffset(8, 40)
		yours.Size = UDim2.new(0.45, -14, 0, 62)
		yours.Position = UDim2.fromOffset(8, 58)
		theirsTitle.Size = UDim2.new(0.45, -14, 0, 18)
		theirsTitle.Position = UDim2.fromOffset(8, 122)
		theirs.Size = UDim2.new(0.45, -14, 0, 60)
		theirs.Position = UDim2.fromOffset(8, 140)
		for index, tab in TABS do
			local tabBtn = tabButtons[tab[1]]
			tabBtn.Size = UDim2.new(0.1375, -6, 0, 44)
			tabBtn.Position = UDim2.new(0.45 + (index - 1) * 0.1375, 4, 0, 42)
		end
		inventory.Size = UDim2.new(0.55, -12, 0, 110)
		inventory.Position = UDim2.new(0.45, 4, 0, 90)
	else
		title.Size = UDim2.new(1, -60, 0, 40)
		title.Position = UDim2.fromOffset(12, 0)
		note.Size = UDim2.new(1, -24, 0, 34)
		note.Position = UDim2.new(0, 12, 1, -86)
		yoursTitle.Size = UDim2.new(0.5, -14, 0, 22)
		yoursTitle.Position = UDim2.fromOffset(10, 44)
		yours.Size = UDim2.new(0.5, -12, 0, 110)
		yours.Position = UDim2.fromOffset(8, 68)
		theirsTitle.Size = UDim2.new(0.5, -14, 0, 22)
		theirsTitle.Position = UDim2.new(0.5, 4, 0, 44)
		theirs.Size = UDim2.new(0.5, -12, 0, 110)
		theirs.Position = UDim2.new(0.5, 4, 0, 68)
		for index, tab in TABS do
			local tabBtn = tabButtons[tab[1]]
			tabBtn.Size = UDim2.new(0.25, -8, 0, 44)
			tabBtn.Position = UDim2.new((index - 1) / 4, 8, 0, 184)
		end
		inventory.Size = UDim2.new(1, -16, 1, -322)
		inventory.Position = UDim2.fromOffset(8, 232)
	end
end

do
	local sizeConn: RBXScriptConnection? = nil
	local function bindCamera(camera: Camera?)
		if sizeConn then
			sizeConn:Disconnect()
			sizeConn = nil
		end
		if camera then
			sizeConn = camera:GetPropertyChangedSignal("ViewportSize"):Connect(layoutTrade)
		end
		layoutTrade()
	end
	bindCamera(Workspace.CurrentCamera)
	Workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(function()
		bindCamera(Workspace.CurrentCamera)
	end)
end

-- ---- state ----
local session: any = nil
local shownAt = 0 -- os.clock() when the countdown was last set
local tab = "vehicle"
local lastTheirs = ""
local tradeError: string? = nil
local pendingToken = 0

local function kindOf(rows: { any }): string
	local ids = {}
	for _, row in rows do
		table.insert(ids, row.kind .. ":" .. row.id)
	end
	return table.concat(ids, ",")
end

local function sendOffer(rows: { any })
	if not session then
		return
	end
	local list = {}
	for _, row in rows do
		table.insert(list, { kind = row.kind, id = row.id })
	end
	pendingToken += 1
	local token = pendingToken
	note.Text = "Updating offer..."
	Remotes.get("TradeOffer"):FireServer(session.id, list)
	task.delay(4, function()
		if pendingToken == token and frame.Visible then
			note.Text = "Offer update timed out. Try again."
		end
	end)
end

local function clear(list: ScrollingFrame)
	for _, child in list:GetChildren() do
		if child:IsA("TextButton") or child:IsA("TextLabel") then
			child:Destroy()
		end
	end
end

local function addRow(list: ScrollingFrame, text: string, color: Color3, onTap: (() -> ())?)
	local made = Instance.new("TextButton")
	made.Size = UDim2.new(1, -8, 0, 44)
	made.BackgroundColor3 = color
	made.TextColor3 = WHITE
	made.Font = Enum.Font.GothamMedium
	made.TextScaled = true
	made.TextWrapped = true
	made.TextXAlignment = Enum.TextXAlignment.Left
	made.Text = "  " .. text
	made.AutoButtonColor = onTap ~= nil
	made.Parent = list
	round(made)
	local limit = Instance.new("UITextSizeConstraint")
	limit.MaxTextSize = 14
	limit.MinTextSize = UiKit.MIN_READABLE_TEXT
	limit.Parent = made
	if onTap then
		made.Activated:Connect(onTap)
	end
end

local function render()
	clear(yours)
	clear(theirs)
	clear(inventory)
	if tradeError then
		title.Text = "Trade error"
		note.TextColor3 = P.ERROR
		note.Text = "Error: " .. tradeError
		addRow(yours, "Offer unavailable.", ROW, nil)
		addRow(theirs, "Offer unavailable.", ROW, nil)
		addRow(inventory, "Error: " .. tradeError, RED, nil)
		return
	end
	note.TextColor3 = WHITE
	if not session then
		title.Text = "Trade"
		addRow(yours, "Loading offer...", ROW, nil)
		addRow(theirs, "Loading offer...", ROW, nil)
		addRow(inventory, "Waiting for trade data...", ROW, nil)
		return
	end
	title.Text = "Trade with " .. tostring(session.them.name)
	yoursTitle.Text = "You offer" .. (if session.you.locked then " (locked)" else "")
	theirsTitle.Text = tostring(session.them.name)
		.. " offers"
		.. (if session.them.locked then " (locked)" else "")
	for _, row in session.you.offer do
		addRow(yours, row.name, BLUE, function()
			local rest = {}
			for _, other in session.you.offer do
				if other ~= row then
					table.insert(rest, other)
				end
			end
			sendOffer(rest)
		end)
	end
	for _, row in session.them.offer do
		addRow(theirs, row.name, ROW, nil)
	end
	if #session.you.offer == 0 then
		addRow(yours, "Tap a thing below to offer it.", ROW, nil)
	end
	if #session.them.offer == 0 then
		addRow(theirs, "Nothing yet.", ROW, nil)
	end
	local offered: { [string]: boolean } = {}
	for _, row in session.you.offer do
		offered[row.kind .. ":" .. row.id] = true
	end
	for name, made in tabButtons do
		made.BackgroundColor3 = if name == tab then BLUE else ROW
	end
	local shown = 0
	for _, row in session.inventory do
		if row.kind == tab and not offered[row.kind .. ":" .. row.id] then
			shown += 1
			addRow(inventory, row.name, ROW, function()
				local more = {}
				for _, other in session.you.offer do
					table.insert(more, other)
				end
				table.insert(more, row)
				sendOffer(more)
			end)
		end
	end
	if shown == 0 then
		addRow(inventory, "Nothing here you can trade.", ROW, nil)
	end
	lockButton.Text = if session.you.locked then "Locked (Unlock)" else "Lock Offer"
	lockButton.BackgroundColor3 = if session.you.locked then YELLOW else BLUE
	lockButton.TextColor3 = if session.you.locked then P.ON_GOLD else WHITE
	-- A changed offer from the other player flashes yellow and posts a text cue.
	local sig = kindOf(session.them.offer)
	if sig ~= lastTheirs then
		lastTheirs = sig
		theirs.BackgroundColor3 = YELLOW
		task.delay(0.8, function()
			theirs.BackgroundColor3 = ROW
		end)
		note.Text = "[!] They changed the offer. Look again."
	end
	if
		frame.Visible
		and string.sub(UserInputService:GetLastInputType().Name, 1, 7) == "Gamepad"
		and not (GuiService.SelectedObject and GuiService.SelectedObject:IsDescendantOf(frame))
	then
		GuiService.SelectedObject = lockButton
	end
end

-- The Confirm button counts down from the server's `wait` and only works once it reaches zero.
local function tick()
	if not session or not frame.Visible then
		return
	end
	local left = math.max(0, session.wait - (os.clock() - shownAt))
	local ready = session.you.locked and session.them.locked and left <= 0
	if session.you.confirmed then
		confirmButton.Text = "Confirmed (Wait)"
		confirmButton.BackgroundColor3 = ROW
	elseif ready then
		confirmButton.Text = "Confirm [Ready]"
		confirmButton.BackgroundColor3 = GREEN
	elseif left > 0 then
		confirmButton.Text = string.format("Wait (%ds)", math.ceil(left))
		confirmButton.BackgroundColor3 = ROW
	else
		confirmButton.Text = "Lock First"
		confirmButton.BackgroundColor3 = ROW
	end
end

for name, made in tabButtons do
	made.Activated:Connect(function()
		tab = name
		render()
	end)
end
lockButton.Activated:Connect(function()
	if session then
		pendingToken += 1
		local token = pendingToken
		note.Text = "Updating lock..."
		Remotes.get("TradeLock"):FireServer(session.id, not session.you.locked)
		task.delay(4, function()
			if pendingToken == token and frame.Visible then
				note.Text = "Lock update timed out. Try again."
			end
		end)
	end
end)
confirmButton.Activated:Connect(function()
	if session and session.you.locked and session.them.locked and not session.you.confirmed then
		pendingToken += 1
		local token = pendingToken
		note.Text = "Confirming trade..."
		Remotes.get("TradeConfirm"):FireServer(session.id, session.version)
		task.delay(4, function()
			if pendingToken == token and frame.Visible then
				note.Text = "Confirm timed out. Try again."
			end
		end)
	end
end)
cancelButton.Activated:Connect(function()
	if session then
		Remotes.get("TradeCancel"):FireServer(session.id)
	else
		frame.Visible = false
	end
end)

Remotes.get("TradeState").OnClientEvent:Connect(function(new: any)
	pendingToken += 1
	if typeof(new) ~= "table" then
		tradeError = "Invalid trade data received."
		if frame.Visible then
			render()
		end
		return
	end
	if new.open == true then
		if typeof(new.error) == "string" and new.error ~= "" then
			tradeError = new.error
			frame.Visible = true
			render()
			return
		end
		if
			typeof(new.id) ~= "string"
			or typeof(new.you) ~= "table"
			or typeof(new.them) ~= "table"
			or typeof(new.inventory) ~= "table"
		then
			tradeError = Strings.t("TRADE_INCOMPLETE")
			frame.Visible = true
			render()
			return
		end
		tradeError = nil
		if not session or session.id ~= new.id then
			lastTheirs = ""
			note.Text = new.message or ""
		elseif typeof(new.message) == "string" then
			note.Text = new.message
		end
		session = new
		shownAt = os.clock()
		frame.Visible = true
		render()
	else
		tradeError = nil
		session = nil
		frame.Visible = false
	end
end)

task.spawn(function()
	while true do
		task.wait(0.25)
		tick()
	end
end)

-- ---- an invite ----
local invite = Instance.new("Frame")
invite.BackgroundColor3 = DARK
invite.Size = UDim2.fromOffset(280, 92)
invite.AnchorPoint = Vector2.new(0.5, 0)
invite.Position = UDim2.new(0.5, 0, 0, 70)
invite.Visible = false
invite.ZIndex = 6
invite.Parent = gui
round(invite)
local inviteText = label(invite, UDim2.new(1, -16, 0, 40), UDim2.fromOffset(8, 4))
local accept =
	button(invite, Strings.t("ACCEPT"), GREEN, UDim2.new(0.5, -12, 0, 44), UDim2.fromOffset(8, 42))
local decline =
	button(invite, Strings.t("DECLINE"), RED, UDim2.new(0.5, -12, 0, 44), UDim2.new(0.5, 4, 0, 42))
local inviteId: string? = nil

local function answer(yes: boolean)
	if inviteId then
		Remotes.get("TradeReply"):FireServer(inviteId, yes)
	end
	inviteId = nil
	invite.Visible = false
end
accept.Activated:Connect(function()
	answer(true)
end)
decline.Activated:Connect(function()
	answer(false)
end)

Remotes.get("TradeInvite").OnClientEvent:Connect(function(new: any)
	if typeof(new) ~= "table" or typeof(new.id) ~= "string" then
		return
	end
	inviteId = new.id
	inviteText.Text = tostring(new.from) .. " wants to trade."
	invite.Visible = true
	local mine = new.id
	task.delay(tonumber(new.seconds) or 30, function()
		if inviteId == mine then
			inviteId = nil
			invite.Visible = false
		end
	end)
end)

-- ---- the "Trade" prompt on other players (only a request: the server checks range and everything else) ----
local function addPrompt(other: Player, character: Model)
	if other == player then
		return
	end
	local root = character:WaitForChild("HumanoidRootPart", 10)
	if not root or not root:IsA("BasePart") then
		return
	end
	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = "TradePrompt"
	prompt.ActionText = "Trade"
	prompt.ObjectText = other.DisplayName
	prompt.KeyboardKeyCode = Enum.KeyCode.T
	prompt.GamepadKeyCode = Enum.KeyCode.ButtonR1
	prompt.HoldDuration = 0
	prompt.MaxActivationDistance = 14
	prompt.RequiresLineOfSight = false
	prompt.Parent = root
	prompt.Triggered:Connect(function()
		if not session then
			Remotes.get("TradeRequest"):FireServer(other.UserId)
		end
	end)
end

local function watch(other: Player)
	if other.Character then
		task.spawn(addPrompt, other, other.Character)
	end
	other.CharacterAdded:Connect(function(character: Model)
		addPrompt(other, character)
	end)
end

local started = false
local function start()
	if started or ReplicatedStorage:GetAttribute("TradingEnabled") ~= true then
		return
	end
	started = true
	for _, other in Players:GetPlayers() do
		watch(other)
	end
	Players.PlayerAdded:Connect(watch)
end
ReplicatedStorage:GetAttributeChangedSignal("TradingEnabled"):Connect(start)
start()

local function syncDisplayOrder()
	gui.DisplayOrder = if frame.Visible or invite.Visible then 2 else 0
end
frame:GetPropertyChangedSignal("Visible"):Connect(syncDisplayOrder)
invite:GetPropertyChangedSignal("Visible"):Connect(syncDisplayOrder)

UiKit.enforce(gui)
UiKit.focusOnOpen(frame, function()
	return lockButton
end)
UiKit.closeOnB(frame)
