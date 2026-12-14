--!strict
-- Trade window (flag trading, docs/TRADING_SPEC.md "UI"). Display only: the server checks and does everything, and the
-- client only ever sends ids ({ kind, id }), never a name, a value or coins. Two panels (yours, theirs), tabs for
-- Vehicles, Skins, Parts and Items, a yellow flash when the other player changes their offer, and a Lock and a Confirm
-- button with a 3 second countdown. A "Trade" prompt shows on nearby players. Nothing shows unless the server has
-- turned trading on (ReplicatedStorage attribute TradingEnabled). Not built yet: the 3D preview of an offered vehicle.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Remotes = require(Shared:WaitForChild("Remotes"))
local UiKit = require(script.Parent:WaitForChild("UiKit"))
local UiTheme = require(script.Parent:WaitForChild("UiTheme"))

local player = Players.LocalPlayer

local WHITE = UiTheme.COLOR.TextPrimary
local DARK = UiTheme.COLOR.PanelBg
local ROW = UiTheme.COLOR.CardBg
local GREEN = UiTheme.COLOR.Primary
local BLUE = UiTheme.COLOR.Secondary
local RED = UiTheme.COLOR.Danger
local YELLOW = UiTheme.COLOR.Amber

local TABS =
	{ { "vehicle", "Vehicles" }, { "skin", "Skins" }, { "part", "Parts" }, { "item", "Items" } }

local gui = Instance.new("ScreenGui")
gui.Name = "TradeUi"
gui.ResetOnSpawn = false
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.Parent = player:WaitForChild("PlayerGui")

local function round(parent: Instance)
	UiTheme.corner(parent :: GuiObject, UiTheme.RADIUS.Button)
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
	made.TextSize = 15
	made.Text = label
	UiTheme.styleButton(made, "secondary")
	made.BackgroundColor3 = color
	made.Parent = parent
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
	made.Font = UiTheme.FONT.Body
	made.TextSize = 14
	made.Text = ""
	UiTheme.markStyled(made)
	made.Parent = parent
	return made
end

local function listIn(parent: Instance, pos: UDim2, size: UDim2): ScrollingFrame
	local list = Instance.new("ScrollingFrame")
	list.BorderSizePixel = 0
	list.Position = pos
	list.Size = size
	list.CanvasSize = UDim2.new()
	list.AutomaticCanvasSize = Enum.AutomaticSize.Y
	list.ScrollBarThickness = 5
	list.ScrollBarImageColor3 = UiTheme.COLOR.Amber
	UiTheme.styleCard(list, UiTheme.RADIUS.Button)
	list.Parent = parent
	local layout = Instance.new("UIListLayout")
	layout.Padding = UDim.new(0, 4)
	layout.Parent = list
	return list
end

-- ---- the window ----
local frame = Instance.new("Frame")
frame.Name = "TradePanel"
frame.Visible = false
frame.ZIndex = 5
UiTheme.stylePanel(frame, { accent = true, radius = UiTheme.RADIUS.Panel, transparency = 0.05 })
frame.Parent = gui
UiKit.fit(frame, 580, 470)

local title = label(frame, UDim2.new(1, -72, 0, 40), UDim2.fromOffset(16, 10))
title.Font = UiTheme.FONT.Display
title.TextColor3 = UiTheme.COLOR.Amber
title.TextSize = 20
local cancelButton = button(frame, "X", RED, UDim2.fromOffset(44, 44), UDim2.new(1, -54, 0, 10))

local yoursTitle = label(frame, UDim2.new(0.5, -14, 0, 22), UDim2.fromOffset(10, 44))
local theirsTitle = label(frame, UDim2.new(0.5, -14, 0, 22), UDim2.new(0.5, 4, 0, 44))
local yours = listIn(frame, UDim2.fromOffset(8, 68), UDim2.new(0.5, -12, 0, 110))
local theirs = listIn(frame, UDim2.new(0.5, 4, 0, 68), UDim2.new(0.5, -12, 0, 110))

local tabButtons: { [string]: TextButton } = {}
for index, tab in TABS do
	tabButtons[tab[1]] = button(
		frame,
		tab[2],
		ROW,
		UDim2.new(0.25, -8, 0, 40),
		UDim2.new((index - 1) / 4, 8, 0, 184)
	)
end
local inventory = listIn(frame, UDim2.fromOffset(8, 228), UDim2.new(1, -16, 1, -318))
local note = label(frame, UDim2.new(1, -24, 0, 34), UDim2.new(0, 12, 1, -86))
local lockButton = button(frame, "Lock", BLUE, UDim2.new(0.5, -12, 0, 44), UDim2.new(0, 8, 1, -48))
local confirmButton =
	button(frame, "Confirm", GREEN, UDim2.new(0.5, -12, 0, 44), UDim2.new(0.5, 4, 1, -48))

-- ---- state ----
local session: any = nil
local shownAt = 0 -- os.clock() when the countdown was last set
local tab = "vehicle"
local lastTheirs = ""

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
	Remotes.get("TradeOffer"):FireServer(session.id, list)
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
	made.Size = UDim2.new(1, -8, 0, 40)
	made.BackgroundColor3 = color
	made.TextColor3 = WHITE
	made.Font = Enum.Font.GothamMedium
	made.TextSize = 14
	made.TextWrapped = true
	made.TextXAlignment = Enum.TextXAlignment.Left
	made.Text = "  " .. text
	made.AutoButtonColor = onTap ~= nil
	made.Parent = list
	round(made)
	if onTap then
		made.Activated:Connect(onTap)
	end
end

local function render()
	clear(yours)
	clear(theirs)
	clear(inventory)
	if not session then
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
	lockButton.Text = if session.you.locked then "Unlock" else "Lock"
	lockButton.BackgroundColor3 = if session.you.locked then YELLOW else BLUE
	-- A changed offer from the other player flashes yellow so it cannot be missed.
	local sig = kindOf(session.them.offer)
	if sig ~= lastTheirs then
		lastTheirs = sig
		theirs.BackgroundColor3 = YELLOW
		task.delay(0.8, function()
			theirs.BackgroundColor3 = ROW
		end)
		note.Text = "They changed the offer. Look again."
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
		confirmButton.Text = "Waiting for them"
		confirmButton.BackgroundColor3 = ROW
	elseif ready then
		confirmButton.Text = "Confirm"
		confirmButton.BackgroundColor3 = GREEN
	elseif left > 0 then
		confirmButton.Text = string.format("Confirm (%d)", math.ceil(left))
		confirmButton.BackgroundColor3 = ROW
	else
		confirmButton.Text = "Confirm"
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
		Remotes.get("TradeLock"):FireServer(session.id, not session.you.locked)
	end
end)
confirmButton.Activated:Connect(function()
	if session and session.you.locked and session.them.locked and not session.you.confirmed then
		Remotes.get("TradeConfirm"):FireServer(session.id, session.version)
	end
end)
cancelButton.Activated:Connect(function()
	if session then
		Remotes.get("TradeCancel"):FireServer(session.id)
	end
end)

Remotes.get("TradeState").OnClientEvent:Connect(function(new: any)
	if typeof(new) ~= "table" then
		return
	end
	if new.open == true and typeof(new.id) == "string" and typeof(new.you) == "table" then
		if not session or session.id ~= new.id then
			lastTheirs = ""
			note.Text = ""
		end
		session = new
		shownAt = os.clock()
		frame.Visible = true
		render()
	else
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
local accept = button(invite, "Accept", GREEN, UDim2.new(0.5, -12, 0, 44), UDim2.fromOffset(8, 42))
local decline = button(invite, "Decline", RED, UDim2.new(0.5, -12, 0, 44), UDim2.new(0.5, 4, 0, 42))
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

UiKit.enforce(gui)
UiKit.focusOnOpen(frame, function()
	return lockButton
end)
