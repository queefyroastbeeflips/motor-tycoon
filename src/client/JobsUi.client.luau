--!strict
-- Daily jobs board (UPDATE1_SPECS U5, flag dailyJobs). Display only: listens to JobState and sends JobAction
-- ("open" | "claim" | "reroll"). Stays hidden while DailyJobsActive is missing or false.
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Remotes = require(Shared:WaitForChild("Remotes"))
local JobsHelper = require(script.Parent:WaitForChild("JobsHelper"))
local ShopCardHelper = require(script.Parent:WaitForChild("ShopCardHelper"))
local Strings = require(script.Parent:WaitForChild("Strings"))
local UiKit = require(script.Parent:WaitForChild("UiKit"))

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

type JobRow = JobsHelper.JobRow

type JobPayload = {
	rows: { JobRow },
	canReroll: boolean,
	error: string?,
}

local F = UiKit.FONTS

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
	btn.TextColor3 = UiKit.PALETTE.TEXT
	btn.Font = F.BOLD
	btn.TextScaled = true
	btn.TextWrapped = true
	btn.TextTruncate = Enum.TextTruncate.AtEnd
	btn.Text = labelText
	btn.Parent = parent
	round(btn, 8)
	local limit = Instance.new("UITextSizeConstraint")
	limit.MaxTextSize = UiKit.fontSize(16)
	limit.MinTextSize = UiKit.MIN_BODY_TEXT
	limit.Parent = btn
	UiKit.wireFeedback(btn, "click")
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
	limit.MaxTextSize = UiKit.fontSize(maxTextSize)
	limit.MinTextSize = UiKit.MIN_BODY_TEXT
	limit.Parent = lbl
	return lbl
end

local openButton = makeButton(
	gui,
	Strings.t("JOBS_BUTTON"),
	UiKit.PALETTE.GREEN,
	UDim2.fromOffset(100, 44),
	UDim2.fromOffset(130, 340)
)
openButton.Name = "JobsButton"
openButton.Visible = false

local layoutOpen: () -> ()
do
	local sizeConn: RBXScriptConnection? = nil
	layoutOpen = function()
		local camera = Workspace.CurrentCamera
		local short = camera ~= nil and camera.ViewportSize.Y < 500
		local openW = math.clamp(math.floor(92 * math.min(UiKit.textScale(), 1.15) + 0.5), 92, 106)
		openButton.AnchorPoint = Vector2.new(if short then 1 else 0, 0)
		openButton.Size = if short
			then UDim2.fromOffset(openW, 44)
			else UDim2.fromOffset(math.max(100, openW), 44)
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

local backdrop = Instance.new("Frame")
backdrop.Name = "ModalBackdrop"
backdrop.Size = UDim2.fromScale(1, 1)
backdrop.BackgroundColor3 = UiKit.PALETTE.INK
backdrop.BackgroundTransparency = 0.45
backdrop.BorderSizePixel = 0
backdrop.Active = true
backdrop.Selectable = false
backdrop.Visible = false
backdrop.ZIndex = 4
backdrop.Parent = gui

local frame = Instance.new("Frame")
frame.Name = "JobsPanel"
frame.BackgroundColor3 = UiKit.PALETTE.INK
frame.Visible = false
frame.ZIndex = 5
frame.Parent = gui
round(frame, 10)
local edge = Instance.new("UIStroke")
edge.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
edge.Color = UiKit.PALETTE.GOLD
edge.Transparency = 0.45
edge.Thickness = 1.5
edge.Parent = frame
local lastExternalFocus: GuiObject? = nil
frame:GetPropertyChangedSignal("Visible"):Connect(function()
	gui.DisplayOrder = if frame.Visible then 2 else 0
	backdrop.Visible = frame.Visible
	if frame.Visible then
		local currentSel = GuiService.SelectedObject
		if currentSel and not currentSel:IsDescendantOf(frame) then
			lastExternalFocus = currentSel
		end
	else
		local restoreTarget = lastExternalFocus
		lastExternalFocus = nil
		if restoreTarget then
			task.defer(function()
				if
					not frame.Visible
					and restoreTarget.Parent
					and restoreTarget:IsDescendantOf(playerGui)
					and (
						GuiService.SelectedObject == nil
						or GuiService.SelectedObject:IsDescendantOf(frame)
					)
				then
					GuiService.SelectedObject = restoreTarget
				end
			end)
		end
	end
end)
UiKit.fit(frame, 480, 400)

local titleLabel = makeLabel(
	frame,
	UDim2.new(1, -64, 0, 40),
	UDim2.fromOffset(14, 4),
	UiKit.TYPE_SCALE.TITLE,
	F.TITLE,
	UiKit.PALETTE.GOLD
)
titleLabel.Text = Strings.t("JOBS_TITLE")

local closeButton =
	makeButton(frame, "X", UiKit.PALETTE.RED, UDim2.fromOffset(44, 44), UDim2.new(1, -50, 0, 4))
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
ShopCardHelper.connectScrollIntoView(list, false, 8)
local listLayout = Instance.new("UIListLayout")
listLayout.Padding = UDim.new(0, 8)
listLayout.SortOrder = Enum.SortOrder.LayoutOrder
listLayout.Parent = list
local listPad = Instance.new("UIPadding")
listPad.PaddingBottom = UDim.new(0, 12)
listPad.Parent = list

local footerLabel = makeLabel(
	frame,
	UDim2.new(1, -20, 0, 36),
	UDim2.new(0, 10, 1, -42),
	UiKit.MIN_BODY_TEXT,
	Enum.Font.GothamMedium,
	UiKit.PALETTE.MUTED,
	Enum.TextXAlignment.Center
)
footerLabel.TextWrapped = true

local jobsState: JobPayload? = nil
local isLoading = false
local errorText: string? = nil
local armedReroll: number? = nil
local pendingToken = 0
local primaryControl: GuiObject? = nil
local messageControl: GuiObject? = nil
local rowFocusControls: { { reroll: TextButton, claim: TextButton } } = {}

local render: () -> ()

local function formatResetCountdown(): string
	local now = os.time()
	local secondsLeft = 86400 - (now % 86400)
	local hours = secondsLeft // 3600
	local mins = (secondsLeft % 3600) // 60
	return Strings.fmt("JOBS_RESET_FMT", hours, mins)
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
	task.delay(JobsHelper.TIMEOUT_SECONDS, function()
		if pendingToken == token and isLoading then
			isLoading = false
			errorText = Strings.t("JOBS_LOAD_ERROR")
			if frame.Visible then
				render()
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
	local pal = UiKit.PALETTE
	local msgH = math.max(48, UiKit.fontSize(UiKit.MIN_BODY_TEXT) * 3 + 16)
	local card = Instance.new("Frame")
	card.Size = UDim2.new(1, -6, 0, if onAction then msgH + 68 else msgH + 24)
	card.BackgroundColor3 = pal.ROW
	card.BorderSizePixel = 0
	card.Parent = list
	round(card, 8)

	local msg = makeLabel(
		card,
		UDim2.new(1, -20, 0, msgH),
		UDim2.fromOffset(10, 8),
		UiKit.MIN_BODY_TEXT,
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
			pal.BLUE,
			UDim2.fromOffset(140, 44),
			UDim2.new(0.5, -70, 0, 14 + msgH)
		)
		btn.Activated:Connect(onAction)
		primaryControl = btn
		messageControl = btn
	end
end

local function addJobRow(row: JobRow, canReroll: boolean)
	local pal = UiKit.PALETTE
	local titleH = math.max(28, UiKit.fontSize(15) * 2 + 6)
	local trackH = math.max(22, UiKit.fontSize(UiKit.MIN_BODY_TEXT) + 8)
	local trackY = 10 + titleH
	local controlsY = trackY + trackH + 8
	local cardH = controlsY + 44 + 8
	local card = Instance.new("Frame")
	card.Name = "Job" .. row.index
	card.LayoutOrder = row.index
	card.Size = UDim2.new(1, -6, 0, cardH)
	card.BackgroundColor3 = pal.ROW
	card.BorderSizePixel = 0
	card.Parent = list
	round(card, 8)

	local title = makeLabel(
		card,
		UDim2.new(1, -100, 0, titleH),
		UDim2.fromOffset(8, 6),
		15,
		Enum.Font.GothamBold,
		pal.TEXT
	)
	title.TextWrapped = true
	title.Text = row.label

	local reward = makeLabel(
		card,
		UDim2.fromOffset(84, titleH),
		UDim2.new(1, -92, 0, 6),
		15,
		Enum.Font.GothamBlack,
		pal.GOLD,
		Enum.TextXAlignment.Right
	)
	reward.Text = "+" .. UiKit.money(row.reward)

	local rowState = JobsHelper.buildRowState(row, canReroll, armedReroll)

	local track = Instance.new("Frame")
	track.Position = UDim2.fromOffset(8, trackY)
	track.Size = UDim2.new(1, -16, 0, trackH)
	track.BackgroundColor3 = pal.TRACK
	track.BorderSizePixel = 0
	track.ClipsDescendants = true
	track.Parent = card
	round(track, 6)

	local fill = Instance.new("Frame")
	fill.Size = UDim2.fromScale(rowState.ratio, 1)
	fill.BackgroundColor3 = rowState.fillColor
	fill.BorderSizePixel = 0
	fill.Parent = track
	round(fill, 6)

	local pctLabel = makeLabel(
		track,
		UDim2.fromScale(1, 1),
		UDim2.new(),
		UiKit.MIN_BODY_TEXT,
		Enum.Font.GothamBold,
		pal.TEXT,
		Enum.TextXAlignment.Center
	)
	pctLabel.ZIndex = 2
	pctLabel.Text = rowState.progressText

	local rerollState = rowState.rerollState
	local rerollBtn = makeButton(
		card,
		rerollState.label,
		rerollState.backgroundColor,
		UDim2.fromOffset(84, 44),
		UDim2.new(1, -190, 0, controlsY)
	)
	rerollBtn.TextColor3 = rerollState.textColor
	rerollBtn.AutoButtonColor = rerollState.autoButtonColor
	rerollBtn.Activated:Connect(function()
		local shouldFire, nextArmed =
			JobsHelper.stepReroll(rerollState.canSwap, armedReroll, row.index)
		if shouldFire then
			armedReroll = nil
			Remotes.get("JobAction"):FireServer("reroll", row.index)
		elseif nextArmed ~= armedReroll then
			armedReroll = nextArmed
			render()
		end
	end)

	local claimState = rowState.claimState
	local claimBtn = makeButton(
		card,
		claimState.label,
		claimState.backgroundColor,
		UDim2.fromOffset(96, 44),
		UDim2.new(1, -104, 0, controlsY)
	)
	claimBtn.AutoButtonColor = claimState.autoButtonColor
	claimBtn.Activated:Connect(function()
		if not claimState.ready then
			return
		end
		armedReroll = nil
		pendingToken += 1
		local token = pendingToken
		Remotes.get("JobAction"):FireServer("claim", row.index)
		task.delay(JobsHelper.TIMEOUT_SECONDS, function()
			if pendingToken == token then
				errorText = Strings.t("JOBS_CLAIM_TIMEOUT")
				if frame.Visible then
					render()
				end
			end
		end)
	end)

	if not primaryControl and (claimState.ready or rerollState.canSwap) then
		primaryControl = if claimState.ready then claimBtn else rerollBtn
	end
	table.insert(rowFocusControls, { reroll = rerollBtn, claim = claimBtn })
end

render = function()
	clearList()
	primaryControl = nil
	messageControl = nil
	table.clear(rowFocusControls)

	local boardState = JobsHelper.resolveBoardState({
		isLoading = isLoading,
		errorText = errorText,
		rows = if jobsState then jobsState.rows else nil,
		canReroll = if jobsState then jobsState.canReroll else nil,
	})

	local pal = UiKit.PALETTE
	if boardState == "error" then
		addMessageCard("Error: " .. (errorText :: string), pal.ERROR, Strings.t("RETRY"), function()
			requestOpen()
			render()
		end)
		footerLabel.Text = formatResetCountdown()
	elseif boardState == "loading" then
		addMessageCard(Strings.t("LOADING"), pal.MUTED, nil, nil)
		footerLabel.Text = formatResetCountdown()
	elseif boardState == "empty" then
		addMessageCard(Strings.t("JOBS_EMPTY"), pal.MUTED, Strings.t("RETRY"), function()
			requestOpen()
			render()
		end)
		footerLabel.Text = formatResetCountdown()
	else
		local state = jobsState :: JobPayload
		for _, row in state.rows do
			addJobRow(row, state.canReroll)
		end
		local rerollNote = if state.canReroll
			then Strings.t("JOBS_REROLL_LEFT")
			else Strings.t("JOBS_REROLL_USED")
		footerLabel.Text = formatResetCountdown() .. "  •  " .. rerollNote
	end

	if messageControl then
		closeButton.NextSelectionDown = messageControl :: any
		messageControl.NextSelectionUp = closeButton :: any
	elseif #rowFocusControls > 0 then
		closeButton.NextSelectionDown = (primaryControl or rowFocusControls[1].claim) :: any
		for i, entry in rowFocusControls do
			entry.reroll.NextSelectionRight = entry.claim :: any
			entry.claim.NextSelectionLeft = entry.reroll :: any
			local prevRow = if i > 1 then rowFocusControls[i - 1] else nil
			local nextRow = if i < #rowFocusControls then rowFocusControls[i + 1] else nil
			entry.reroll.NextSelectionUp = (if prevRow then prevRow.reroll else closeButton) :: any
			entry.claim.NextSelectionUp = (if prevRow then prevRow.claim else closeButton) :: any
			entry.reroll.NextSelectionDown = (if nextRow then nextRow.reroll else nil) :: any
			entry.claim.NextSelectionDown = (if nextRow then nextRow.claim else nil) :: any
		end
	else
		closeButton.NextSelectionDown = nil :: any
	end

	if
		frame.Visible
		and string.sub(UserInputService:GetLastInputType().Name, 1, 7) == "Gamepad"
		and not (GuiService.SelectedObject and GuiService.SelectedObject:IsDescendantOf(frame))
	then
		GuiService.SelectedObject = primaryControl or closeButton
	end
end

local function syncOpenButton(): boolean
	local active = JobsHelper.isBoardActive(ReplicatedStorage:GetAttribute("DailyJobsActive"))
	openButton.Visible = active
	if not active then
		frame.Visible = false
	end
	return active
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
	local active = syncOpenButton()

	if typeof(payload) ~= "table" then
		errorText = Strings.t("JOBS_INVALID_DATA")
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
		errorText = Strings.t("JOBS_MISSING_LIST")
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
	if raw.open == true and active then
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
				then Strings.t("JOBS_REROLL_LEFT")
				else Strings.t("JOBS_REROLL_USED")
			footerLabel.Text = formatResetCountdown() .. "  •  " .. rerollNote
		end
	end
end)

local function applyPalette()
	local pal = UiKit.PALETTE
	backdrop.BackgroundColor3 = pal.INK
	openButton.BackgroundColor3 = pal.GREEN
	openButton.TextColor3 = pal.TEXT
	frame.BackgroundColor3 = pal.INK
	edge.Color = pal.GOLD
	titleLabel.TextColor3 = pal.GOLD
	closeButton.BackgroundColor3 = pal.RED
	closeButton.TextColor3 = pal.TEXT
	footerLabel.TextColor3 = pal.MUTED
	if frame.Visible then
		render()
	end
end

UiKit.onPaletteChanged(function()
	applyPalette()
end)

UiKit.enforce(gui)
UiKit.closeOnB(frame)
UiKit.focusOnOpen(frame, function()
	return primaryControl or closeButton
end)

local function applyTextScale()
	local titleLim = titleLabel:FindFirstChildOfClass("UITextSizeConstraint")
	if titleLim then
		titleLim.MaxTextSize = UiKit.fontSize(UiKit.TYPE_SCALE.TITLE)
	end
	local footerLim = footerLabel:FindFirstChildOfClass("UITextSizeConstraint")
	if footerLim then
		footerLim.MaxTextSize = UiKit.fontSize(UiKit.MIN_BODY_TEXT)
	end
	local openLim = openButton:FindFirstChildOfClass("UITextSizeConstraint")
	if openLim then
		openLim.MaxTextSize = UiKit.fontSize(16)
	end
	local closeLim = closeButton:FindFirstChildOfClass("UITextSizeConstraint")
	if closeLim then
		closeLim.MaxTextSize = UiKit.fontSize(16)
	end
	local titleH = math.max(40, UiKit.fontSize(UiKit.TYPE_SCALE.TITLE) + 10)
	local footerH = math.max(36, UiKit.fontSize(UiKit.MIN_BODY_TEXT) * 2 + 12)
	titleLabel.Size = UDim2.new(1, -64, 0, titleH)
	footerLabel.Size = UDim2.new(1, -20, 0, footerH)
	footerLabel.Position = UDim2.new(0, 10, 1, -(footerH + 6))
	local listTop = math.max(54, titleH + 12)
	list.Position = UDim2.fromOffset(10, listTop)
	list.Size = UDim2.new(1, -20, 1, -(listTop + footerH + 12))
	layoutOpen()
	if frame.Visible then
		render()
	end
end
applyTextScale()
GuiService:GetPropertyChangedSignal("PreferredTextSize"):Connect(applyTextScale)
