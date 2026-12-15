--!strict
-- Season Pass tier track & reward claim UI (G19, docs/DESIGN/PASS_AND_DAILIES.md).
-- Client-only UI behind ReplicatedStorage attribute `PassActive` (or optional PassState remote later).
-- Uses Config/Pass mock state until Claude adds server PassService (requests listed in docs/REMOTES.md).
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = Shared:WaitForChild("Config")
local Pass = require(Config:WaitForChild("Pass"))
local UiKit = require(script.Parent:WaitForChild("UiKit"))
local IconSheet = require(script.Parent:WaitForChild("IconSheet"))
local Strings = require(script.Parent:WaitForChild("Strings"))
local Motion = require(script.Parent:WaitForChild("Motion"))
local PassHelper = require(script.Parent:WaitForChild("PassHelper"))

local P = UiKit.PALETTE
local F = UiKit.FONTS
local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

local gui = Instance.new("ScreenGui")
gui.Name = "PassUi"
gui.ResetOnSpawn = false
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.Parent = playerGui

local function round(parent: Instance, radius: number)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, radius)
	c.Parent = parent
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

local openButton = Instance.new("TextButton")
openButton.Name = "PassButton"
openButton.Size = UDim2.fromOffset(100, 44)
openButton.Position = UDim2.fromOffset(130, 392)
openButton.BackgroundColor3 = P.INK
openButton.TextColor3 = P.GOLD
openButton.Font = F.BOLD
openButton.TextScaled = true
openButton.Text = "Pass"
openButton.Visible = false
openButton.Parent = gui
round(openButton, 8)
local openStroke = Instance.new("UIStroke")
openStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
openStroke.Color = P.GOLD
openStroke.Thickness = 1.5
openStroke.Transparency = 0.3
openStroke.Parent = openButton
local obLim = Instance.new("UITextSizeConstraint")
obLim.MaxTextSize = 15
obLim.MinTextSize = UiKit.MIN_READABLE_TEXT
obLim.Parent = openButton

local frame = Instance.new("Frame")
frame.Name = "PassPanel"
frame.BackgroundColor3 = P.INK
frame.Visible = false
frame.Parent = gui
round(frame, 10)
local panelStroke = Instance.new("UIStroke")
panelStroke.Color = P.GOLD
panelStroke.Thickness = 1.5
panelStroke.Transparency = 0.25
panelStroke.Parent = frame
UiKit.fit(frame, 540, 440)
UiKit.enforce(gui)
UiKit.closeOnB(frame)

local title =
	makeLabel(frame, UDim2.new(1, -64, 0, 34), UDim2.fromOffset(12, 6), 20, F.TITLE, P.GOLD)
title.Text = Pass.SEASON_NAME

local close = Instance.new("TextButton")
close.Name = "Close"
close.AnchorPoint = Vector2.new(1, 0)
close.Size = UDim2.fromOffset(44, 44)
close.Position = UDim2.new(1, -8, 0, 6)
close.BackgroundColor3 = P.RED
close.TextColor3 = P.TEXT
close.Font = F.BOLD
close.TextScaled = true
close.Text = Strings.t("CLOSE")
close.Parent = frame
round(close, 8)
close.Activated:Connect(function()
	frame.Visible = false
end)

local xpSummary =
	makeLabel(frame, UDim2.new(1, -24, 0, 20), UDim2.fromOffset(12, 42), 13, F.BODY, P.TEXT)
local xpTrack = Instance.new("Frame")
xpTrack.Position = UDim2.fromOffset(12, 64)
xpTrack.Size = UDim2.new(1, -24, 0, 10)
xpTrack.BackgroundColor3 = P.TRACK
xpTrack.BorderSizePixel = 0
xpTrack.Parent = frame
round(xpTrack, 5)
local xpFill = Instance.new("Frame")
xpFill.Size = UDim2.fromScale(0, 1)
xpFill.BackgroundColor3 = P.GOLD
xpFill.BorderSizePixel = 0
xpFill.Parent = xpTrack
round(xpFill, 5)

local filterBar = Instance.new("Frame")
filterBar.Position = UDim2.fromOffset(12, 80)
filterBar.Size = UDim2.new(1, -24, 0, 44)
filterBar.BackgroundTransparency = 1
filterBar.Parent = frame

local allBtn = Instance.new("TextButton")
allBtn.Size = UDim2.fromOffset(100, 44)
allBtn.Position = UDim2.fromOffset(0, 0)
allBtn.Font = F.BOLD
allBtn.TextScaled = true
allBtn.TextColor3 = P.TEXT
allBtn.Text = "All Tiers"
allBtn.Parent = filterBar
round(allBtn, 6)

local unclaimedBtn = Instance.new("TextButton")
unclaimedBtn.Size = UDim2.fromOffset(116, 44)
unclaimedBtn.Position = UDim2.fromOffset(106, 0)
unclaimedBtn.Font = F.BOLD
unclaimedBtn.TextScaled = true
unclaimedBtn.TextColor3 = P.TEXT
unclaimedBtn.Text = "Unclaimed"
unclaimedBtn.Parent = filterBar
round(unclaimedBtn, 6)

local premToggle = Instance.new("TextButton")
premToggle.AnchorPoint = Vector2.new(1, 0)
premToggle.Size = UDim2.fromOffset(128, 44)
premToggle.Position = UDim2.fromScale(1, 0)
premToggle.Font = F.BOLD
premToggle.TextScaled = true
premToggle.TextColor3 = P.ON_GOLD
premToggle.Text = "Preview Pass"
premToggle.Parent = filterBar
round(premToggle, 6)

local list = Instance.new("ScrollingFrame")
list.Position = UDim2.fromOffset(10, 130)
list.Size = UDim2.new(1, -20, 1, -166)
list.BackgroundTransparency = 1
list.BorderSizePixel = 0
list.ScrollBarThickness = 6
list.Selectable = false
list.AutomaticCanvasSize = Enum.AutomaticSize.Y
list.CanvasSize = UDim2.new()
list.Parent = frame
local listLayout = Instance.new("UIListLayout")
listLayout.Padding = UDim.new(0, 6)
listLayout.SortOrder = Enum.SortOrder.LayoutOrder
listLayout.Parent = list

local footerNote =
	makeLabel(frame, UDim2.new(1, -24, 0, 22), UDim2.new(0, 12, 1, -28), 12, F.REGULAR, P.MUTED)
footerNote.Text = "Client preview (mock track; server PassService requested in docs/REMOTES.md)"

local state = Pass.mockState()
local showOnlyUnclaimed = false
local primaryControl: GuiObject? = nil
local activeFillTween: Tween? = nil

UiKit.focusOnOpen(frame, function()
	return primaryControl or close
end)

local render: () -> ()

local function claimReward(level: number, track: "free" | "premium")
	if not Pass.canClaim(state, level, track) then
		UiKit.playFeedback("error")
		return
	end
	if track == "free" then
		state.claimedFree[level] = true
	else
		state.claimedPremium[level] = true
	end
	UiKit.playFeedback("success")
	render()
end

local function makeRewardCell(
	parent: Instance,
	pos: UDim2,
	size: UDim2,
	reward: Pass.Reward,
	tierLevel: number,
	track: "free" | "premium"
)
	local claimed = if track == "free"
		then state.claimedFree[tierLevel] == true
		else state.claimedPremium[tierLevel] == true
	local isPremium = track == "premium"
	local cellState =
		PassHelper.tierState(tierLevel, state.level, claimed, state.hasPremium, isPremium)
	local display = PassHelper.tierDisplay(cellState, isPremium)

	local cell = Instance.new("Frame")
	cell.Name = if isPremium then "PremiumReward" else "FreeReward"
	cell.Position = pos
	cell.Size = size
	cell.BackgroundColor3 = display.cardBg
	cell.Parent = parent
	round(cell, 6)
	local cStroke = Instance.new("UIStroke")
	cStroke.Thickness = if cellState == "claimable" or cellState == "next" then 1.5 else 1
	cStroke.Color = display.accent
	cStroke.Transparency = display.strokeTransparency
	cStroke.Parent = cell

	IconSheet.createIconBadge(
		cell,
		reward.iconKey,
		34,
		UDim2.fromOffset(6, 8),
		display.accent,
		display.dimIcon
	)

	local lbl = makeLabel(
		cell,
		UDim2.new(1, -138, 0, 36),
		UDim2.fromOffset(46, 6),
		12,
		F.BODY,
		display.labelColor
	)
	lbl.TextWrapped = true
	lbl.Text = string.format("[%s] %s", if track == "free" then "FREE" else "PASS", reward.label)

	local btn = Instance.new("TextButton")
	btn.Name = "ActionButton"
	btn.AnchorPoint = Vector2.new(1, 0.5)
	btn.Position = UDim2.new(1, -6, 0.5, 0)
	btn.Size = UDim2.fromOffset(82, 44)
	btn.Font = F.BOLD
	btn.TextScaled = true
	btn.TextColor3 = display.buttonTextColor
	btn.BackgroundColor3 = display.buttonBg
	btn.Text = display.label
	btn.AutoButtonColor = display.interactable
	btn.Active = display.interactable
	btn.Parent = cell
	round(btn, 6)
	local bLim = Instance.new("UITextSizeConstraint")
	bLim.MaxTextSize = 12
	bLim.MinTextSize = UiKit.MIN_READABLE_TEXT
	bLim.Parent = btn

	if display.interactable then
		if not primaryControl then
			primaryControl = btn
		end
		btn.Activated:Connect(function()
			claimReward(tierLevel, track)
		end)
	else
		UiKit.wireFeedback(btn, if cellState == "claimed" then "click" else "error")
	end
end

render = function()
	for _, child in list:GetChildren() do
		if child:IsA("GuiObject") then
			child:Destroy()
		end
	end
	primaryControl = nil

	local totalPoints = PassHelper.pointsForState(state.level, state.xp)
	local progress = PassHelper.progressForPoints(totalPoints)
	local pct = math.floor(progress.ratio * 100 + 0.5)
	if progress.isMax then
		xpSummary.Text = string.format(
			"Tier %d / %d (MAX)  \u{00B7}  Season %d / %d XP  \u{00B7}  Weekly %d / %d",
			progress.tier,
			progress.maxTier,
			progress.points,
			progress.totalPoints,
			state.weeklyXp,
			state.weeklyCap
		)
	else
		xpSummary.Text = string.format(
			"Tier %d / %d  \u{00B7}  XP %d / %d (%d%% Season)  \u{00B7}  Weekly %d / %d",
			progress.tier,
			progress.maxTier,
			progress.xpIntoTier,
			progress.xpNeeded,
			pct,
			state.weeklyXp,
			state.weeklyCap
		)
	end

	local targetSize = UDim2.fromScale(math.clamp(progress.ratio, 0, 1), 1)
	if activeFillTween then
		activeFillTween:Cancel()
		activeFillTween = nil
	end
	if frame.Visible then
		activeFillTween = Motion.tween(
			xpFill,
			TweenInfo.new(0.22, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
			{ Size = targetSize }
		)
	else
		xpFill.Size = targetSize
	end

	allBtn.BackgroundColor3 = if not showOnlyUnclaimed then P.BLUE else P.ROW
	unclaimedBtn.BackgroundColor3 = if showOnlyUnclaimed then P.BLUE else P.ROW
	premToggle.BackgroundColor3 = if state.hasPremium then P.GREEN else P.GOLD
	premToggle.TextColor3 = if state.hasPremium then P.TEXT else P.ON_GOLD
	premToggle.Text = if state.hasPremium then "Pass: Active" else "Preview Pass"

	local cam = Workspace.CurrentCamera
	local compact = IconSheet.isCompactCard(if cam then cam.ViewportSize.X else 1920)
	local shown = 0

	for _, tierData in Pass.LEVELS do
		if
			showOnlyUnclaimed
			and not Pass.canClaim(state, tierData.level, "free")
			and not Pass.canClaim(state, tierData.level, "premium")
		then
			continue
		end
		shown += 1
		local isNextTier = tierData.level == state.level + 1
		local isUnlockedTier = tierData.level <= state.level
		local rowHeight = if compact then 134 else 62
		local row = Instance.new("Frame")
		row.Name = "Tier" .. tierData.level
		row.LayoutOrder = tierData.level
		row.Size = UDim2.new(1, -6, 0, rowHeight)
		row.BackgroundColor3 = if isUnlockedTier
			then P.ROW
			elseif isNextTier then P.ROW_ACTIVE
			else P.CARD
		row.Parent = list
		round(row, 8)
		if isNextTier then
			local rowStroke = Instance.new("UIStroke")
			rowStroke.Thickness = 1.5
			rowStroke.Color = P.BLUE
			rowStroke.Transparency = 0.2
			rowStroke.Parent = row
		end

		local lvlBadge = makeLabel(
			row,
			if compact then UDim2.new(1, -16, 0, 20) else UDim2.fromOffset(44, 48),
			UDim2.fromOffset(6, 4),
			if isNextTier and not compact then 12 else 14,
			F.TITLE,
			if isUnlockedTier then P.GOLD elseif isNextTier then P.INFO_TEXT else P.MUTED,
			if compact then Enum.TextXAlignment.Left else Enum.TextXAlignment.Center
		)
		lvlBadge.Text = if compact
			then (if isNextTier
				then string.format(
					"Tier %d \u{00B7} %s (%d XP)",
					tierData.level,
					Strings.t("NEXT"),
					tierData.xpNeeded
				)
				else string.format("Tier %d (%d XP)", tierData.level, tierData.xpNeeded))
			else (if isNextTier
				then string.format("T%d\n%s", tierData.level, Strings.t("NEXT"))
				else string.format("T%d", tierData.level))

		if compact then
			makeRewardCell(
				row,
				UDim2.fromOffset(6, 26),
				UDim2.new(1, -12, 0, 50),
				tierData.free,
				tierData.level,
				"free"
			)
			makeRewardCell(
				row,
				UDim2.fromOffset(6, 80),
				UDim2.new(1, -12, 0, 50),
				tierData.premium,
				tierData.level,
				"premium"
			)
		else
			makeRewardCell(
				row,
				UDim2.fromOffset(52, 6),
				UDim2.new(0.5, -30, 0, 50),
				tierData.free,
				tierData.level,
				"free"
			)
			makeRewardCell(
				row,
				UDim2.new(0.5, 26, 0, 6),
				UDim2.new(0.5, -32, 0, 50),
				tierData.premium,
				tierData.level,
				"premium"
			)
		end
	end

	if shown == 0 then
		local empty = makeLabel(
			list,
			UDim2.new(1, -12, 0, 48),
			UDim2.new(),
			14,
			F.BODY,
			P.MUTED,
			Enum.TextXAlignment.Center
		)
		empty.Text =
			"No unclaimed Pass rewards right now. Earn XP by selling salvage and finishing contracts!"
	end

	local ready = Pass.unclaimedCount(state)
	openButton.Text = if ready > 0 then string.format("Pass (%d)", ready) else "Pass"
end

allBtn.Activated:Connect(function()
	showOnlyUnclaimed = false
	render()
end)
unclaimedBtn.Activated:Connect(function()
	showOnlyUnclaimed = true
	render()
end)
premToggle.Activated:Connect(function()
	state.hasPremium = not state.hasPremium
	render()
end)
openButton.Activated:Connect(function()
	frame.Visible = not frame.Visible
	if frame.Visible then
		render()
	end
end)

local function syncFlag()
	local active = ReplicatedStorage:GetAttribute("PassActive") == true
	openButton.Visible = active
	if not active then
		frame.Visible = false
	end
end
ReplicatedStorage:GetAttributeChangedSignal("PassActive"):Connect(syncFlag)
syncFlag()

local function layoutOpen()
	local camera = Workspace.CurrentCamera
	local short = camera ~= nil and camera.ViewportSize.Y < 500
	openButton.AnchorPoint = Vector2.new(if short then 1 else 0, 0)
	openButton.Size = if short then UDim2.fromOffset(92, 44) else UDim2.fromOffset(100, 44)
	openButton.Position = if short then UDim2.new(1, -278, 0, 252) else UDim2.fromOffset(130, 392)
	if frame.Visible then
		render()
	end
end
if Workspace.CurrentCamera then
	Workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(layoutOpen)
end
layoutOpen()
render()

if
	frame.Visible
	and string.sub(UserInputService:GetLastInputType().Name, 1, 7) == "Gamepad"
	and not GuiService.SelectedObject
then
	GuiService.SelectedObject = primaryControl or close
end
