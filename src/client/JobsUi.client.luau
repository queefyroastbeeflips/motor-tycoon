--!strict
-- Daily jobs board (UPDATE1_SPECS U5, flag dailyJobs). Display only: listens to JobState and sends JobAction
-- ("open" | "claim" | "reroll"). Stays hidden while dailyJobs is off (until JobState arrives or DailyJobsActive is true).
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Remotes = require(Shared:WaitForChild("Remotes"))
local Strings = require(script.Parent:WaitForChild("Strings"))
local UiKit = require(script.Parent:WaitForChild("UiKit"))

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

type JobRow = {
	index: number,
	label: string,
	target: number,
	progress: number,
	claimed: boolean,
	reward: number,
}

type JobPayload = {
	rows: { JobRow },
	canReroll: boolean,
	error: string?,
}

local P = UiKit.PALETTE
local F = UiKit.FONTS
local WHITE = P.TEXT
local MUTED = P.MUTED
local DARK = P.INK
local ROW = P.ROW
local TRACK = P.TRACK
local GOLD = P.GOLD
local GREEN = P.GREEN
local BLUE = P.BLUE
local AMBER = P.AMBER
local RED = P.RED
local DISABLED = P.DISABLED

local gui = Instance.new("ScreenGui")
gui.Name = "JobsUi"
gui.ResetOnSpawn = false
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.Parent = playerGui

local function round(parent: Instance, radius: number)
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, radius)
	corner.Parent = parent
end

local function makeButton(
	parent: Instance,
	labelText: string,
	color: Color3,
	size: UDim2,
	pos: UDim2
): TextButton
	local btn = Instance.new("TextButton")
	btn.Size = size
	btn.Position = pos
	btn.BackgroundColor3 = color
	btn.TextColor3 = WHITE
	btn.Font = F.BOLD
	btn.TextScaled = true
	btn.Text = labelText
	btn.Parent = parent
	round(btn, 8)
	local limit = Instance.new("UITextSizeConstraint")
	limit.MaxTextSize = 16
	limit.MinTextSize = UiKit.MIN_READABLE_TEXT
	limit.Parent = btn
	return btn
end

local function makeLabel(
	parent: Instance,
	size: UDim2,
	pos: UDim2,
	maxTextSize: number,
	font: Enum.Font,
	color: Color3,
	alignX: Enum.TextXAlignment?
): TextLabel
	local lbl = Instance.new("TextLabel")
	lbl.BackgroundTransparency = 1
	lbl.Size = size
	lbl.Position = pos
	lbl.Font = font
	lbl.TextScaled = true
	lbl.TextTruncate = Enum.TextTruncate.AtEnd
	lbl.TextColor3 = color
	lbl.TextXAlignment = alignX or Enum.TextXAlignment.Left
	lbl.Text = ""
	lbl.Parent = parent
	local limit = Instance.new("UITextSizeConstraint")
	limit.MaxTextSize = maxTextSize
	limit.MinTextSize = UiKit.MIN_READABLE_TEXT
	limit.Parent = lbl
	return lbl
end

local openButton = makeButton(
	gui,
	"Jobs",
	Color3.fromRGB(70, 125, 95),
	UDim2.fromOffset(100, 44),
	UDim2.fromOffset(130, 340)
)
openButton.Name = "JobsButton"
openButton.Visible = false

do
	local sizeConn: RBXScriptConnection? = nil
	local function layoutOpen()
		local camera = Workspace.CurrentCamera
		local short = camera ~= nil and camera.ViewportSize.Y < 500
		openButton.AnchorPoint = Vector2.new(if short then 1 else 0, 0)
		openButton.Size = if short then UDim2.fromOffset(92, 44) else UDim2.fromOffset(100, 44)
		openButton.Position = if short
			then UDim2.new(1, -278, 0, 202)
			else UDim2.fromOffset(130, 340)
	end
	local function bindCamera(camera: Camera?)
		if sizeConn then
			sizeConn:Disconnect()
			sizeConn = nil
		end
		if camera then
			sizeConn = camera:GetPropertyChangedSignal("ViewportSize"):Connect(layoutOpen)
		end
		layoutOpen()
	end
	bindCamera(Workspace.CurrentCamera)
	Workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(function()
		bindCamera(Workspace.CurrentCamera)
	end)
end

local frame = Instance.new("Frame")
frame.Name = "JobsPanel"
frame.BackgroundColor3 = DARK
frame.Visible = false
frame.ZIndex = 5
frame.Parent = gui
round(frame, 10)
do
	local edge = Instance.new("UIStroke")
	edge.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	edge.Color = GOLD
	edge.Transparency = 0.45
	edge.Thickness = 1.5
	edge.Parent = frame
end
frame:GetPropertyChangedSignal("Visible"):Connect(function()
	gui.DisplayOrder = if frame.Visible then 2 else 0
end)
UiKit.fit(frame, 480, 400)

local titleLabel = makeLabel(
	frame,
	UDim2.new(1, -64, 0, 40),
	UDim2.fromOffset(14, 4),
	UiKit.TYPE_SCALE.TITLE,
	F.TITLE,
	GOLD
)
titleLabel.Text = "Mayor Cho's Daily Jobs"

local closeButton = makeButton(frame, "X", RED, UDim2.fromOffset(44, 44), UDim2.new(1, -50, 0, 4))
closeButton.Name = "Close"

local list = Instance.new("ScrollingFrame")
list.Position = UDim2.fromOffset(10, 54)
list.Size = UDim2.new(1, -20, 1, -94)
list.BackgroundTransparency = 1
list.BorderSizePixel = 0
list.ScrollBarThickness = 6
list.Selectable = false
list.ClipsDescendants = true
list.CanvasSize = UDim2.new()
list.AutomaticCanvasSize = Enum.AutomaticSize.Y
list.Parent = frame
local listLayout = Instance.new("UIListLayout")
listLayout.Padding = UDim.new(0, 8)
listLayout.SortOrder = Enum.SortOrder.LayoutOrder
listLayout.Parent = list

local footerLabel = makeLabel(
	frame,
	UDim2.new(1, -20, 0, 28),
	UDim2.new(0, 10, 1, -34),
	12,
	Enum.Font.GothamMedium,
	MUTED,
	Enum.TextXAlignment.Center
)

local jobsState: JobPayload? = nil
local isLoading = false
local errorText: string? = nil
local armedReroll: number? = nil
local pendingToken = 0
local primaryControl: GuiObject? = nil
local hasSeenState = false

local function formatResetCountdown(): string
	local now = os.time()
	local secondsLeft = 86400 - (now % 86400)
	local hours = secondsLeft // 3600
	local mins = (secondsLeft % 3600) // 60
	return string.format("Resets in %dh %02dm (UTC)", hours, mins)
end

local function clearList()
	for _, child in list:GetChildren() do
		if not child:IsA("UIListLayout") then
			child:Destroy()
		end
	end
end

local function requestOpen()
	pendingToken += 1
	local token = pendingToken
	isLoading = true
	errorText = nil
	armedReroll = nil
	Remotes.get("JobAction"):FireServer("open")
	task.delay(4, function()
		if pendingToken == token and isLoading then
			isLoading = false
			errorText = Strings.t("JOBS_LOAD_ERROR")
			if frame.Visible then
				-- Trigger redraw via event-free direct call assigned below
				openButton:SetAttribute("RefreshTick", os.clock())
			end
		end
	end)
end

local function addMessageCard(
	text: string,
	color: Color3,
	actionLabel: string?,
	onAction: (() -> ())?
)
	local card = Instance.new("Frame")
	card.Size = UDim2.new(1, -6, 0, if onAction then 112 else 68)
	card.BackgroundColor3 = ROW
	card.BorderSizePixel = 0
	card.Parent = list
	round(card, 8)

	local msg = makeLabel(
		card,
		UDim2.new(1, -20, 0, 44),
		UDim2.fromOffset(10, 8),
		14,
		Enum.Font.GothamMedium,
		color,
		Enum.TextXAlignment.Center
	)
	msg.TextWrapped = true
	msg.Text = text

	if actionLabel and onAction then
		local btn = makeButton(
			card,
			actionLabel,
			BLUE,
			UDim2.fromOffset(140, 44),
			UDim2.new(0.5, -70, 0, 58)
		)
		btn.Activated:Connect(onAction)
		primaryControl = btn
	end
end

local render: () -> ()

local function addJobRow(row: JobRow, canReroll: boolean)
	local card = Instance.new("Frame")
	card.Name = "Job" .. row.index
	card.LayoutOrder = row.index
	card.Size = UDim2.new(1, -6, 0, 82)
	card.BackgroundColor3 = ROW
	card.BorderSizePixel = 0
	card.Parent = list
	round(card, 8)

	local title = makeLabel(
		card,
		UDim2.new(1, -100, 0, 24),
		UDim2.fromOffset(8, 6),
		15,
		Enum.Font.GothamBold,
		WHITE
	)
	title.Text = row.label

	local reward = makeLabel(
		card,
		UDim2.fromOffset(84, 24),
		UDim2.new(1, -92, 0, 6),
		15,
		Enum.Font.GothamBlack,
		GOLD,
		Enum.TextXAlignment.Right
	)
	reward.Text = "+" .. UiKit.money(row.reward)

	local done = row.target > 0 and row.progress >= row.target
	local ratio = if row.target > 0 then math.clamp(row.progress / row.target, 0, 1) else 0

	local track = Instance.new("Frame")
	track.Position = UDim2.fromOffset(8, 42)
	track.Size = UDim2.new(1, -196, 0, 20)
	track.BackgroundColor3 = TRACK
	track.BorderSizePixel = 0
	track.ClipsDescendants = true
	track.Parent = card
	round(track, 6)

	local fill = Instance.new("Frame")
	fill.Size = UDim2.fromScale(ratio, 1)
	fill.BackgroundColor3 = if row.claimed then DISABLED elseif done then GREEN else BLUE
	fill.BorderSizePixel = 0
	fill.Parent = track
	round(fill, 6)

	local pctLabel = makeLabel(
		track,
		UDim2.fromScale(1, 1),
		UDim2.new(),
		12,
		Enum.Font.GothamBold,
		WHITE,
		Enum.TextXAlignment.Center
	)
	pctLabel.ZIndex = 2
	pctLabel.Text = if row.claimed
		then string.format("[Claimed] %d / %d", math.floor(row.progress), math.floor(row.target))
		elseif done then string.format(
			"[Done] %d / %d",
			math.floor(row.progress),
			math.floor(row.target)
		)
		else string.format("%d / %d", math.floor(row.progress), math.floor(row.target))

	local canSwapThis = canReroll and not row.claimed and row.progress <= 0
	local isArmed = armedReroll == row.index
	local rerollBtn = makeButton(
		card,
		if isArmed then "Confirm?" else "Reroll",
		if isArmed then AMBER elseif canSwapThis then BLUE else DISABLED,
		UDim2.fromOffset(76, 44),
		UDim2.new(1, -182, 0, 32)
	)
	if isArmed then
		rerollBtn.TextColor3 = P.ON_GOLD
	end
	rerollBtn.AutoButtonColor = canSwapThis
	rerollBtn.Activated:Connect(function()
		if not canSwapThis then
			return
		end
		if armedReroll ~= row.index then
			armedReroll = row.index
			render()
			return
		end
		armedReroll = nil
		Remotes.get("JobAction"):FireServer("reroll", row.index)
	end)

	local claimReady = done and not row.claimed
	local claimBtn = makeButton(
		card,
		if row.claimed then "Claimed" elseif claimReady then "Claim" else "In Progress",
		if claimReady then GREEN else DISABLED,
		UDim2.fromOffset(92, 44),
		UDim2.new(1, -100, 0, 32)
	)
	claimBtn.AutoButtonColor = claimReady
	claimBtn.Activated:Connect(function()
		if not claimReady then
			return
		end
		armedReroll = nil
		pendingToken += 1
		local token = pendingToken
		Remotes.get("JobAction"):FireServer("claim", row.index)
		task.delay(4, function()
			if pendingToken == token then
				errorText = "Claim did not answer in time. Please try again."
				if frame.Visible then
					render()
				end
			end
		end)
	end)

	if not primaryControl and (claimReady or canSwapThis) then
		primaryControl = if claimReady then claimBtn else rerollBtn
	end
end

render = function()
	clearList()
	primaryControl = nil

	if errorText then
		addMessageCard("Error: " .. errorText, P.ERROR, "Retry", function()
			requestOpen()
			render()
		end)
		footerLabel.Text = formatResetCountdown()
	elseif isLoading and not jobsState then
		addMessageCard("Loading daily jobs...", MUTED, nil, nil)
		footerLabel.Text = formatResetCountdown()
	elseif not jobsState or #jobsState.rows == 0 then
		addMessageCard("No daily jobs available right now.", MUTED, "Refresh", function()
			requestOpen()
			render()
		end)
		footerLabel.Text = formatResetCountdown()
	else
		for _, row in jobsState.rows do
			addJobRow(row, jobsState.canReroll)
		end
		local rerollNote = if jobsState.canReroll
			then "1 free reroll left (0 progress)"
			else "Daily reroll used"
		footerLabel.Text = formatResetCountdown() .. "  •  " .. rerollNote
	end

	if
		frame.Visible
		and string.sub(UserInputService:GetLastInputType().Name, 1, 7) == "Gamepad"
		and not (GuiService.SelectedObject and GuiService.SelectedObject:IsDescendantOf(frame))
	then
		GuiService.SelectedObject = primaryControl or closeButton
	end
end

openButton:GetAttributeChangedSignal("RefreshTick"):Connect(function()
	if frame.Visible then
		render()
	end
end)

local function syncOpenButton()
	local active = hasSeenState or ReplicatedStorage:GetAttribute("DailyJobsActive") == true
	openButton.Visible = active
	if not active then
		frame.Visible = false
	end
end
ReplicatedStorage:GetAttributeChangedSignal("DailyJobsActive"):Connect(syncOpenButton)
syncOpenButton()

openButton.Activated:Connect(function()
	if frame.Visible then
		frame.Visible = false
		return
	end
	frame.Visible = true
	requestOpen()
	render()
end)

closeButton.Activated:Connect(function()
	armedReroll = nil
	frame.Visible = false
end)

local function parseRow(raw: any, fallbackIndex: number): JobRow?
	if typeof(raw) ~= "table" then
		return nil
	end
	local label = if typeof(raw.label) == "string" then raw.label else "Daily job"
	local index = if typeof(raw.index) == "number" then raw.index else fallbackIndex
	local target = if typeof(raw.target) == "number" then math.max(1, raw.target) else 1
	local progress = if typeof(raw.progress) == "number" then math.max(0, raw.progress) else 0
	local reward = if typeof(raw.reward) == "number" then math.max(0, raw.reward) else 0
	return {
		index = index,
		label = label,
		target = target,
		progress = progress,
		claimed = raw.claimed == true,
		reward = reward,
	}
end

Remotes.get("JobState").OnClientEvent:Connect(function(payload: unknown)
	pendingToken += 1
	isLoading = false
	hasSeenState = true
	syncOpenButton()

	if typeof(payload) ~= "table" then
		errorText = "Invalid daily jobs data received."
		if frame.Visible then
			render()
		end
		return
	end

	local raw = payload :: { [any]: any }
	if typeof(raw.error) == "string" and raw.error ~= "" then
		errorText = raw.error
		if frame.Visible then
			render()
		end
		return
	end

	if typeof(raw.rows) ~= "table" then
		errorText = "Daily jobs list is missing."
		if frame.Visible then
			render()
		end
		return
	end

	local parsedRows: { JobRow } = {}
	for i, entry in raw.rows :: { any } do
		local row = parseRow(entry, i)
		if row then
			table.insert(parsedRows, row)
		end
	end

	errorText = nil
	armedReroll = nil
	jobsState = {
		rows = parsedRows,
		canReroll = raw.canReroll == true,
		error = nil,
	}
	if raw.open == true then
		frame.Visible = true
	end
	if frame.Visible then
		render()
	end
end)

-- Keep the UTC reset countdown fresh while open without rebuilding interactive rows.
task.spawn(function()
	while RunService:IsClient() do
		task.wait(30)
		if frame.Visible and jobsState and not errorText then
			local rerollNote = if jobsState.canReroll
				then "1 free reroll left (0 progress)"
				else "Daily reroll used"
			footerLabel.Text = formatResetCountdown() .. "  •  " .. rerollNote
		end
	end
end)

UiKit.enforce(gui)
UiKit.closeOnB(frame)
UiKit.focusOnOpen(frame, function()
	return primaryControl or closeButton
end)
