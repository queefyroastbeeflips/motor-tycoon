--!strict
-- Roll screen (flag rolls). Shows every outcome and its percentage before the Roll button. Display only: the server
-- decides what may be rolled, charges Bolts and picks the result. State arrives in RollState.
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Remotes = require(Shared:WaitForChild("Remotes"))
local UiKit = require(script.Parent:WaitForChild("UiKit"))
local Strings = require(script.Parent:WaitForChild("Strings"))

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

local F = UiKit.FONTS

local gui = Instance.new("ScreenGui")
gui.Name = "RollUi"
gui.ResetOnSpawn = false
gui.Parent = playerGui

local function round(parent: Instance, radius: number)
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, radius)
	corner.Parent = parent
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
	button.BackgroundColor3 = color
	button.TextColor3 = UiKit.PALETTE.TEXT
	button.Font = F.BOLD
	button.TextTruncate = Enum.TextTruncate.AtEnd
	button.TextSize = UiKit.fontSize(18)
	button.Text = label
	button.Parent = parent
	round(button, 8)
	UiKit.wireFeedback(button, "click")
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
	label.Font = F.BODY
	label.TextSize = UiKit.fontSize(textSize)
	label.Parent = parent
	return label
end

-- Beside the Stats button. On short phone screens the bottom button row sits there, so it goes to the right edge.
local openButton = makeButton(
	gui,
	Strings.t("ROLL_BUTTON"),
	UiKit.PALETTE.AMBER,
	UDim2.fromOffset(100, 44),
	UDim2.fromOffset(130, 240)
)
openButton.Visible = false
local function layoutOpen()
	local camera = Workspace.CurrentCamera
	local short = camera ~= nil and camera.ViewportSize.Y < 500
	local openW = math.clamp(math.floor(100 * math.min(UiKit.textScale(), 1.15) + 0.5), 100, 116)
	openButton.Size = UDim2.fromOffset(openW, 44)
	openButton.AnchorPoint = Vector2.new(if short then 1 else 0, 0)
	openButton.Position = if short then UDim2.new(1, -170, 0, 152) else UDim2.fromOffset(130, 240)
end
do
	local openConn: RBXScriptConnection? = nil
	local function bindOpenCamera(camera: Camera?)
		if openConn then
			openConn:Disconnect()
			openConn = nil
		end
		if camera then
			openConn = camera:GetPropertyChangedSignal("ViewportSize"):Connect(layoutOpen)
		end
		layoutOpen()
	end
	bindOpenCamera(Workspace.CurrentCamera)
	Workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(function()
		bindOpenCamera(Workspace.CurrentCamera)
	end)
end

local frame = Instance.new("Frame")
frame.BackgroundColor3 = UiKit.PALETTE.INK
frame.Visible = false
frame.Parent = gui
round(frame, 10)
frame:GetPropertyChangedSignal("Visible"):Connect(function()
	gui.DisplayOrder = if frame.Visible then 1 else 0
end)

-- One tab per crate, in the order the server sends them.
local tabs: { TextButton } = {}
for i = 1, 2 do
	local tab = makeButton(
		frame,
		"",
		UiKit.PALETTE.ROW,
		UDim2.fromOffset(92, 44),
		UDim2.fromOffset(14 + (i - 1) * 98, 6)
	)
	tab.Name = "Tab" .. i
	tabs[i] = tab
end
local close =
	makeButton(frame, "X", UiKit.PALETTE.RED, UDim2.fromOffset(44, 44), UDim2.new(1, -52, 0, 6))
close.Name = "Close"
local bolts =
	makeText(frame, UDim2.new(1, -28, 0, 24), UDim2.fromOffset(14, 54), 18, UiKit.PALETTE.GOLD)

local list = Instance.new("ScrollingFrame")
list.Size = UDim2.new(1, -28, 1, -188)
list.Position = UDim2.fromOffset(14, 82)
list.BackgroundColor3 = UiKit.PALETTE.CARD
list.BorderSizePixel = 0
list.ScrollBarThickness = 8
list.Selectable = false
list.AutomaticCanvasSize = Enum.AutomaticSize.Y
list.CanvasSize = UDim2.new()
list.Parent = frame
round(list, 8)

local odds = makeText(list, UDim2.new(1, -20, 0, 0), UDim2.fromOffset(8, 4), 16, UiKit.PALETTE.TEXT)
odds.AutomaticSize = Enum.AutomaticSize.Y
odds.TextYAlignment = Enum.TextYAlignment.Top

local retryButton = makeButton(
	list,
	Strings.t("RETRY"),
	UiKit.PALETTE.BLUE,
	UDim2.fromOffset(140, 44),
	UDim2.new(0.5, -70, 0, 52)
)
retryButton.Visible = false

local result =
	makeText(frame, UDim2.new(1, -28, 0, 44), UDim2.new(0, 14, 1, -102), 16, UiKit.PALETTE.GOLD)
result.TextScaled = true
local resultLimit = Instance.new("UITextSizeConstraint")
resultLimit.MaxTextSize = UiKit.fontSize(16)
resultLimit.MinTextSize = UiKit.MIN_READABLE_TEXT
resultLimit.Parent = result
local rollButton = makeButton(
	frame,
	Strings.t("ROLL_BTN_DEFAULT"),
	UiKit.PALETTE.GREEN,
	UDim2.new(1, -28, 0, 48),
	UDim2.new(0, 14, 1, -56)
)
UiKit.enforce(gui)
UiKit.closeOnB(frame)
UiKit.focusOnOpen(frame, function()
	return rollButton
end)

-- All the odds must be readable before rolling, so a short screen (phone) gets tighter rows while staying clear of CarryHud.
UiKit.fit(frame, 460, 440)
local function layoutModal()
	local camera = Workspace.CurrentCamera
	local short = camera ~= nil and camera.ViewportSize.Y < 500
	bolts.Position = if short then UDim2.new(0.5, 0, 0, 16) else UDim2.fromOffset(14, 54)
	bolts.Size = UDim2.new(if short then 0.35 else 1, if short then 0 else -28, 0, 24)
	local listTop = if short then 54 else 82
	local resultH = if short
		then math.max(30, UiKit.fontSize(14) + 10)
		else math.max(44, UiKit.fontSize(16) + 16)
	local rollH = 48
	local resultBottom = rollH + 12 + resultH
	result.Position = UDim2.new(0, 14, 1, -resultBottom)
	result.Size = UDim2.new(1, -28, 0, resultH)
	resultLimit.MaxTextSize = UiKit.fontSize(if short then 14 else 16)
	result.TextSize = resultLimit.MaxTextSize
	odds.TextSize = UiKit.fontSize(if short then 14 else 16)
	list.Position = UDim2.fromOffset(14, listTop)
	list.Size = UDim2.new(1, -28, 1, -(listTop + resultBottom + 6))
end
do
	local layoutConn: RBXScriptConnection? = nil
	local function bindModalCamera(camera: Camera?)
		if layoutConn then
			layoutConn:Disconnect()
			layoutConn = nil
		end
		if camera then
			layoutConn = camera:GetPropertyChangedSignal("ViewportSize"):Connect(layoutModal)
		end
		layoutModal()
	end
	bindModalCamera(Workspace.CurrentCamera)
	Workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(function()
		bindModalCamera(Workspace.CurrentCamera)
	end)
end

local crateId: string? = nil
local waiting = false
local isLoading = false
local errorText: string? = nil
local openToken = 0
local last: any = nil
local selected = 1

local render: () -> ()

local function requestOpen()
	openToken += 1
	local token = openToken
	isLoading = true
	errorText = nil
	result.Text = ""
	Remotes.get("RollAction"):FireServer("open")
	task.delay(4, function()
		if openToken == token and isLoading then
			isLoading = false
			errorText = Strings.t("ROLL_LOAD_ERROR")
			if frame.Visible then
				render()
			end
		end
	end)
end

openButton.Activated:Connect(function()
	if frame.Visible then
		frame.Visible = false
	else
		frame.Visible = true
		requestOpen()
		render()
	end
end)
retryButton.Activated:Connect(function()
	requestOpen()
	render()
end)
close.Activated:Connect(function()
	frame.Visible = false
end)
rollButton.Activated:Connect(function()
	if waiting or isLoading or errorText or not crateId then
		return
	end
	waiting = true
	result.Text = Strings.t("ROLL_WAIT")
	Remotes.get("RollAction"):FireServer("roll", crateId)
	-- A dropped request must not leave the button stuck.
	task.delay(5, function()
		if waiting then
			waiting = false
			if frame.Visible then
				result.Text = Strings.t("ROLL_TIMEOUT")
			end
		end
	end)
end)

render = function()
	local pal = UiKit.PALETTE
	retryButton.Visible = false
	close.NextSelectionLeft = nil :: any
	close.NextSelectionDown = rollButton :: any
	rollButton.NextSelectionUp = close :: any
	retryButton.NextSelectionUp = close :: any
	retryButton.NextSelectionDown = rollButton :: any
	if errorText then
		crateId = nil
		for _, tab in tabs do
			tab.Visible = false
		end
		bolts.Text = Strings.t("ROLL_BOLTS_NONE")
		odds.TextColor3 = pal.ERROR
		odds.Text = errorText
		retryButton.Visible = true
		close.NextSelectionDown = retryButton :: any
		rollButton.NextSelectionUp = retryButton :: any
		rollButton.Text = Strings.t("ROLL_UNAVAILABLE")
		rollButton.AutoButtonColor = false
		rollButton.BackgroundColor3 = pal.DISABLED
		if
			frame.Visible
			and string.sub(UserInputService:GetLastInputType().Name, 1, 7) == "Gamepad"
		then
			GuiService.SelectedObject = retryButton
		end
		return
	end
	if isLoading and not last then
		crateId = nil
		for _, tab in tabs do
			tab.Visible = false
		end
		bolts.Text = Strings.t("ROLL_BOLTS_LOADING")
		odds.TextColor3 = pal.MUTED
		odds.Text = Strings.t("LOADING")
		rollButton.Text = Strings.t("LOADING")
		rollButton.AutoButtonColor = false
		rollButton.BackgroundColor3 = pal.DISABLED
		return
	end
	local state = last
	if not state or #state.crates == 0 then
		crateId = nil
		for _, tab in tabs do
			tab.Visible = false
		end
		bolts.Text = if state and typeof(state.bolts) == "number"
			then Strings.fmt("ROLL_BOLTS_FMT", state.bolts)
			else Strings.fmt("ROLL_BOLTS_FMT", 0)
		odds.TextColor3 = pal.MUTED
		odds.Text = Strings.t("ROLL_EMPTY")
		rollButton.Text = Strings.t("ROLL_NO_CRATES")
		rollButton.AutoButtonColor = false
		rollButton.BackgroundColor3 = pal.DISABLED
		return
	end
	local crate = state.crates[selected] or state.crates[1]
	crateId = crate.id
	local visibleTabs: { TextButton } = {}
	for i, tab in tabs do
		local other = state.crates[i]
		tab.Visible = other ~= nil
		tab.Text = if other then other.tab else ""
		tab.BackgroundColor3 = if i == selected then pal.BLUE else pal.ROW
		tab.TextColor3 = pal.TEXT
		if other ~= nil then
			table.insert(visibleTabs, tab)
		end
	end
	for idx, tab in visibleTabs do
		tab.NextSelectionLeft = (if idx > 1 then visibleTabs[idx - 1] else nil) :: any
		tab.NextSelectionRight = (if idx < #visibleTabs then visibleTabs[idx + 1] else close) :: any
		tab.NextSelectionDown = rollButton :: any
	end
	if #visibleTabs > 0 then
		close.NextSelectionLeft = visibleTabs[#visibleTabs] :: any
		rollButton.NextSelectionUp = (visibleTabs[selected] or visibleTabs[1]) :: any
	end
	bolts.Text = Strings.fmt("ROLL_BOLTS_FMT", state.bolts)
	odds.TextColor3 = pal.TEXT
	odds.Text = table.concat(crate.lines, "\n")
	local canRoll = state.allowed == true and state.bolts >= crate.price
	rollButton.Text = if state.allowed ~= true
		then Strings.t("ROLL_NOT_ALLOWED")
		elseif state.bolts < crate.price then Strings.fmt(
			"ROLL_NEED_BOLTS_FMT",
			crate.price,
			state.bolts,
			crate.price
		)
		else Strings.fmt("ROLL_ROLL_CRATE_FMT", crate.name, crate.price)
	rollButton.AutoButtonColor = canRoll
	rollButton.BackgroundColor3 = if canRoll then pal.GREEN else pal.DISABLED
end

local function applyPalette()
	local pal = UiKit.PALETTE
	openButton.BackgroundColor3 = pal.AMBER
	openButton.TextColor3 = pal.TEXT
	frame.BackgroundColor3 = pal.INK
	close.BackgroundColor3 = pal.RED
	close.TextColor3 = pal.TEXT
	bolts.TextColor3 = pal.GOLD
	list.BackgroundColor3 = pal.CARD
	retryButton.BackgroundColor3 = pal.BLUE
	retryButton.TextColor3 = pal.TEXT
	result.TextColor3 = pal.GOLD
	rollButton.TextColor3 = pal.TEXT
	render()
end

UiKit.onPaletteChanged(function()
	applyPalette()
end)

for i, tab in tabs do
	tab.Activated:Connect(function()
		selected = i
		result.Text = ""
		render()
	end)
end

Remotes.get("RollState").OnClientEvent:Connect(function(state: any)
	openToken += 1
	isLoading = false
	waiting = false
	if typeof(state) ~= "table" then
		errorText = Strings.t("ROLL_INVALID_DATA")
		if frame.Visible then
			render()
		end
		return
	end
	if typeof(state.error) == "string" and state.error ~= "" then
		errorText = state.error
		if frame.Visible then
			render()
		end
		return
	end
	if typeof(state.crates) ~= "table" then
		errorText = Strings.t("ROLL_MISSING_ODDS")
		if frame.Visible then
			render()
		end
		return
	end
	errorText = nil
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

local function applyTextScale()
	local btnPx = UiKit.fontSize(18)
	openButton.TextSize = btnPx
	close.TextSize = btnPx
	retryButton.TextSize = btnPx
	rollButton.TextSize = btnPx
	for _, tab in tabs do
		tab.TextSize = btnPx
	end
	bolts.TextSize = UiKit.fontSize(18)
	layoutOpen()
	layoutModal()
	if frame.Visible then
		render()
	end
end
applyTextScale()
GuiService:GetPropertyChangedSignal("PreferredTextSize"):Connect(applyTextScale)
