--!strict
-- C113 quest journal and HUD line. Display only: the server (QuestService, flag storyQuests) publishes the
-- QuestLog attribute; nothing shows while the flag is off. Press N, or fire the "ToggleQuests" BindableEvent in
-- PlayerGui from the garage menu (request in AI_LANES). The HUD hint line is OFF until the player ticks it.
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local ShopCardHelper = require(script.Parent:WaitForChild("ShopCardHelper"))
local UiKit = require(script.Parent:WaitForChild("UiKit"))
local Strings = require(script.Parent:WaitForChild("Strings"))
local Motion = require(script.Parent:WaitForChild("Motion"))
local Helper = require(script.Parent:WaitForChild("QuestHelper"))
local Config = ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config")
local Story = require(Config:WaitForChild("Story"))
local QuestRewards = require(Config:WaitForChild("QuestRewards"))

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

local gui = Instance.new("ScreenGui")
gui.Name = "QuestUi"
gui.ResetOnSpawn = false
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.Parent = playerGui

local toggle = Instance.new("BindableEvent")
toggle.Name = "ToggleQuests"
toggle.Parent = gui

local hud = Instance.new("TextLabel")
hud.BackgroundTransparency = 1
hud.AnchorPoint = Vector2.new(0.5, 0)
hud.Position = UDim2.fromScale(0.5, 0.01)
hud.Size = UDim2.new(0.92, 0, 0, 24)
hud.AutomaticSize = Enum.AutomaticSize.Y
hud.Font = UiKit.FONTS.BODY
hud.TextSize = UiKit.fontSize(14)
hud.TextWrapped = true
hud.TextColor3 = UiKit.PALETTE.TEXT
hud.TextStrokeTransparency = 0.5
hud.Visible = false
hud.Parent = gui
local hudSize = Instance.new("UISizeConstraint")
hudSize.MaxSize = Vector2.new(420, 48)
hudSize.Parent = hud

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
frame.AnchorPoint = Vector2.new(0.5, 0.5)
frame.Position = UDim2.fromScale(0.5, 0.5)
frame.Size = UDim2.fromOffset(420, 360)
frame.BackgroundColor3 = UiKit.PALETTE.INK
frame.BackgroundTransparency = 0.06
frame.BorderSizePixel = 0
frame.Visible = false
frame.ZIndex = 5
frame.Parent = gui
UiKit.fit(frame, 420, 360)
local corner = Instance.new("UICorner")
corner.CornerRadius = UDim.new(0, 10)
corner.Parent = frame
local frameStroke = Instance.new("UIStroke")
frameStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
frameStroke.Color = UiKit.PALETTE.GOLD
frameStroke.Thickness = 1.5
frameStroke.Transparency = 0.35
frameStroke.Parent = frame
local panelScale = Instance.new("UIScale")
panelScale.Name = "PanelScale"
panelScale.Scale = 1
panelScale.Parent = frame

local title = Instance.new("TextLabel")
title.BackgroundTransparency = 1
title.Position = UDim2.fromOffset(12, 8)
title.Size = UDim2.new(1, -72, 0, 28)
title.Font = UiKit.FONTS.BODY
title.TextSize = UiKit.fontSize(20)
title.TextScaled = true
title.TextWrapped = true
title.TextXAlignment = Enum.TextXAlignment.Left
title.TextTruncate = Enum.TextTruncate.AtEnd
title.TextColor3 = UiKit.PALETTE.GOLD
title.Text = Strings.t("QUEST_TITLE")
title.Parent = frame
local titleLimit = Instance.new("UITextSizeConstraint")
titleLimit.MinTextSize = UiKit.MIN_BODY_TEXT
titleLimit.MaxTextSize = UiKit.fontSize(20)
titleLimit.Parent = title

local close = Instance.new("TextButton")
close.Position = UDim2.new(1, -52, 0, 8)
close.Size = UDim2.fromOffset(44, 44)
close.BackgroundColor3 = UiKit.PALETTE.RED
close.TextColor3 = UiKit.PALETTE.TEXT
close.BorderSizePixel = 0
close.Text = Strings.t("CLOSE")
close.Font = UiKit.FONTS.BODY
close.TextSize = UiKit.fontSize(18)
close.Parent = frame
local closeCorner = Instance.new("UICorner")
closeCorner.CornerRadius = UDim.new(0, 8)
closeCorner.Parent = close
UiKit.wireFeedback(close, "click")

local track = Instance.new("TextButton")
track.Position = UDim2.fromOffset(12, 56)
track.Size = UDim2.new(1, -24, 0, 44)
track.BackgroundColor3 = UiKit.PALETTE.ROW_ACTIVE
track.TextColor3 = UiKit.PALETTE.TEXT
track.BorderSizePixel = 0
track.Font = UiKit.FONTS.BODY
track.TextSize = 14
track.TextScaled = true
track.TextWrapped = true
track.Parent = frame
local trackTextConstraint = Instance.new("UITextSizeConstraint")
trackTextConstraint.MinTextSize = UiKit.MIN_BODY_TEXT
trackTextConstraint.MaxTextSize = UiKit.fontSize(14)
trackTextConstraint.Parent = track
local trackPad = Instance.new("UIPadding")
trackPad.PaddingTop = UDim.new(0, 4)
trackPad.PaddingBottom = UDim.new(0, 4)
trackPad.PaddingLeft = UDim.new(0, 6)
trackPad.PaddingRight = UDim.new(0, 6)
trackPad.Parent = track
local trackCorner = Instance.new("UICorner")
trackCorner.CornerRadius = UDim.new(0, 8)
trackCorner.Parent = track
local trackStroke = Instance.new("UIStroke")
trackStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
trackStroke.Color = UiKit.PALETTE.BLUE
trackStroke.Thickness = 1.5
trackStroke.Transparency = 0.35
trackStroke.Parent = track
UiKit.wireFeedback(track, "toggle")

close.NextSelectionLeft = track
close.NextSelectionDown = track
close.NextSelectionRight = close
close.NextSelectionUp = close
track.NextSelectionUp = close
track.NextSelectionRight = close
track.NextSelectionLeft = close
track.NextSelectionDown = track

local list = Instance.new("ScrollingFrame")
list.BackgroundTransparency = 1
list.BorderSizePixel = 0
list.Selectable = false
list.Position = UDim2.fromOffset(12, 108)
list.Size = UDim2.new(1, -24, 1, -116)
list.ClipsDescendants = true
list.AutomaticCanvasSize = Enum.AutomaticSize.Y
list.CanvasSize = UDim2.fromOffset(0, 0)
list.ScrollBarThickness = 6
list.Parent = frame
ShopCardHelper.connectScrollIntoView(list, false, 8)
local layout = Instance.new("UIListLayout")
layout.Padding = UDim.new(0, 8)
layout.Parent = list
local listPad = Instance.new("UIPadding")
listPad.PaddingBottom = UDim.new(0, 12)
listPad.Parent = list

local showHint = false

local function rows(): { Helper.Row }
	return Helper.rows(Story, QuestRewards, player:GetAttribute("QuestLog"))
end

local function refreshHud()
	local text = if player:GetAttribute("QuestOn") == true and showHint
		then Helper.hudLine(rows())
		else ""
	hud.Text = text
	hud.Visible = text ~= ""
end

local function trackStrokeColor(pal: { [string]: Color3 }, active: boolean): Color3
	local rawColor = if active then pal.GOLD else pal.BLUE
	return if UiKit.meetsChromeContrast(rawColor, pal.ROW_ACTIVE)
		then rawColor
		elseif active then pal.GOLD
		else pal.INFO_TEXT
end

local function render()
	local pal = UiKit.PALETTE
	for _, c in list:GetChildren() do
		if c:IsA("Frame") then
			c:Destroy()
		end
	end
	local tag = if showHint then Strings.t("QUEST_TAG_ON") else Strings.t("QUEST_TAG_OFF")
	track.Text = tag .. " " .. Strings.t("QUEST_TRACK")
	trackStroke.Color = trackStrokeColor(pal, showHint)
	if player:GetAttribute("QuestOn") ~= true then
		title.Text = Strings.t("QUEST_LOCKED")
		return
	end
	title.Text = Strings.t("QUEST_TITLE")
	local all = rows()
	if #all == 0 then
		title.Text = Strings.t("QUEST_EMPTY")
	end
	local pillW = math.max(72, math.floor(72 * UiKit.textScale() + 0.5))
	local pillH = math.max(24, UiKit.fontSize(UiKit.MIN_BODY_TEXT) + 8)
	for i, row in all do
		local item = Instance.new("Frame")
		item.LayoutOrder = i
		item.Size = UDim2.new(1, -8, 0, math.max(64, UiKit.fontSize(16) + UiKit.fontSize(14) + 28))
		item.AutomaticSize = Enum.AutomaticSize.Y
		item.BackgroundColor3 = pal.CARD
		item.BorderSizePixel = 0
		item.Parent = list
		local itemCorner = Instance.new("UICorner")
		itemCorner.CornerRadius = UDim.new(0, 8)
		itemCorner.Parent = item
		local rawItemStroke = if row.done then pal.GREEN else pal.ROW
		local itemStroke = Instance.new("UIStroke")
		itemStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
		itemStroke.Color = if UiKit.meetsChromeContrast(rawItemStroke, pal.CARD)
			then rawItemStroke
			elseif row.done then pal.SUCCESS_TEXT
			else pal.MUTED
		itemStroke.Thickness = 1
		itemStroke.Transparency = 0.35
		itemStroke.Parent = item
		local itemPad = Instance.new("UIPadding")
		itemPad.PaddingTop = UDim.new(0, 8)
		itemPad.PaddingBottom = UDim.new(0, 8)
		itemPad.PaddingLeft = UDim.new(0, 10)
		itemPad.PaddingRight = UDim.new(0, 10)
		itemPad.Parent = item
		local itemLayout = Instance.new("UIListLayout")
		itemLayout.Padding = UDim.new(0, 4)
		itemLayout.SortOrder = Enum.SortOrder.LayoutOrder
		itemLayout.Parent = item

		local headerRow = Instance.new("Frame")
		headerRow.Name = "Header"
		headerRow.LayoutOrder = 1
		headerRow.BackgroundTransparency = 1
		headerRow.Size = UDim2.fromScale(1, 0)
		headerRow.AutomaticSize = Enum.AutomaticSize.Y
		headerRow.Parent = item

		local statusPill = Instance.new("TextLabel")
		statusPill.Name = "StatusPill"
		statusPill.AnchorPoint = Vector2.new(1, 0)
		statusPill.Position = UDim2.fromScale(1, 0)
		statusPill.Size = UDim2.fromOffset(pillW, pillH)
		statusPill.BackgroundColor3 = pal.TRACK
		statusPill.BorderSizePixel = 0
		statusPill.Font = UiKit.FONTS.BOLD
		statusPill.TextScaled = true
		statusPill.TextTruncate = Enum.TextTruncate.AtEnd
		local pillTextColor = if row.done then pal.SUCCESS_TEXT else pal.INFO_TEXT
		local pillAccent = if row.done then pal.GREEN else pal.BLUE
		statusPill.TextColor3 = pillTextColor
		statusPill.Text = if row.done then Strings.t("QUEST_STEP_DONE_LABEL") else Strings.t("NEXT")
		statusPill.Parent = headerRow
		local pillCorner = Instance.new("UICorner")
		pillCorner.CornerRadius = UDim.new(0, 6)
		pillCorner.Parent = statusPill
		local pillPad = Instance.new("UIPadding")
		pillPad.PaddingLeft = UDim.new(0, 6)
		pillPad.PaddingRight = UDim.new(0, 6)
		pillPad.Parent = statusPill
		local pillLimit = Instance.new("UITextSizeConstraint")
		pillLimit.MinTextSize = UiKit.MIN_BODY_TEXT
		pillLimit.MaxTextSize = UiKit.fontSize(UiKit.MIN_BODY_TEXT)
		pillLimit.Parent = statusPill
		local pillStroke = Instance.new("UIStroke")
		pillStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
		pillStroke.Thickness = 1
		pillStroke.Transparency = 0.25
		pillStroke.Color = if UiKit.meetsChromeContrast(pillAccent, pal.TRACK)
			then pillAccent
			else pillTextColor
		pillStroke.Parent = statusPill

		local name = Instance.new("TextLabel")
		name.BackgroundTransparency = 1
		name.Size = UDim2.new(1, -(pillW + 8), 0, 0)
		name.AutomaticSize = Enum.AutomaticSize.Y
		name.Font = UiKit.FONTS.BODY
		name.TextSize = UiKit.enforceMinBodyText(UiKit.fontSize(16))
		name.TextWrapped = true
		name.TextXAlignment = Enum.TextXAlignment.Left
		name.TextYAlignment = Enum.TextYAlignment.Top
		name.TextColor3 = if row.done then pal.GOLD else pal.TEXT
		-- words as well as colour: "Done" or the step text (colorblind-safe)
		name.Text = row.title
		name.Parent = headerRow

		local step = Instance.new("TextLabel")
		step.LayoutOrder = 2
		step.BackgroundTransparency = 1
		step.Size = UDim2.fromScale(1, 0)
		step.AutomaticSize = Enum.AutomaticSize.Y
		step.Font = UiKit.FONTS.BODY
		step.TextSize = UiKit.enforceMinBodyText(UiKit.fontSize(14))
		step.TextWrapped = true
		step.TextXAlignment = Enum.TextXAlignment.Left
		step.TextYAlignment = Enum.TextYAlignment.Top
		step.TextColor3 = pal.MUTED
		local extra = if row.progress ~= "" then " (" .. row.progress .. ")" else ""
		step.Text = (if row.done then "" else row.stepText .. extra .. "  ")
			.. (
				if row.rewardText ~= ""
					then Strings.t("QUEST_REWARD_PREFIX") .. " " .. row.rewardText
					else ""
			)
		step.Parent = item
	end
end

local function applyPalette()
	local pal = UiKit.PALETTE
	backdrop.BackgroundColor3 = pal.INK
	hud.TextColor3 = pal.TEXT
	frame.BackgroundColor3 = pal.INK
	frameStroke.Color = pal.GOLD
	title.TextColor3 = pal.GOLD
	close.BackgroundColor3 = pal.RED
	close.TextColor3 = pal.TEXT
	track.BackgroundColor3 = pal.ROW_ACTIVE
	track.TextColor3 = pal.TEXT
	trackStroke.Color = trackStrokeColor(pal, showHint)
	if frame.Visible then
		render()
	end
end

local activeScaleTween: Tween? = nil
local tweenToken = 0

local function cancelScaleTween()
	tweenToken += 1
	if activeScaleTween then
		activeScaleTween:Cancel()
		activeScaleTween = nil
	end
end

local lastExternalFocus: GuiObject? = nil

local function setOpen(open: boolean)
	cancelScaleTween()
	if open then
		local currentSel = GuiService.SelectedObject
		if currentSel and not currentSel:IsDescendantOf(frame) then
			lastExternalFocus = currentSel
		end
	end
	frame.Visible = open
	if open then
		list.CanvasPosition = Vector2.zero
		render()
		if not Motion.isReduced(player) then
			panelScale.Scale = 0.96
			tweenToken += 1
			local myToken = tweenToken
			activeScaleTween = Motion.tween(
				panelScale,
				TweenInfo.new(0.16, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
				{ Scale = 1 },
				{
					player = player,
					onComplete = function()
						if tweenToken == myToken then
							activeScaleTween = nil
						end
					end,
				}
			)
		else
			panelScale.Scale = 1
		end
	else
		panelScale.Scale = 1
	end
end

applyPalette()
UiKit.onPaletteChanged(function()
	applyPalette()
end)

frame:GetPropertyChangedSignal("Visible"):Connect(function()
	backdrop.Visible = frame.Visible
	if frame.Visible then
		list.CanvasPosition = Vector2.zero
		local currentSel = GuiService.SelectedObject
		if not lastExternalFocus and currentSel and not currentSel:IsDescendantOf(frame) then
			lastExternalFocus = currentSel
		end
	else
		cancelScaleTween()
		panelScale.Scale = 1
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
player:GetAttributeChangedSignal("Setting_reducedMotion"):Connect(function()
	if Motion.isReduced(player) then
		cancelScaleTween()
		panelScale.Scale = 1
	end
end)

toggle.Event:Connect(function()
	setOpen(not frame.Visible)
end)
close.Activated:Connect(function()
	setOpen(false)
end)
track.Activated:Connect(function()
	showHint = not showHint
	refreshHud()
	render()
end)
UserInputService.InputBegan:Connect(function(input, processed)
	if not processed and input.KeyCode == Enum.KeyCode.N then
		setOpen(not frame.Visible)
	end
end)
for _, name in { "QuestOn", "QuestLog" } do
	player:GetAttributeChangedSignal(name):Connect(function()
		refreshHud()
		if frame.Visible then
			render()
		end
	end)
end
UiKit.closeOnB(frame)
UiKit.focusOnOpen(frame, function()
	return if track.Visible then track else close
end)
UiKit.enforce(gui)

local function applyTextScale()
	local camera = Workspace.CurrentCamera
	local short = camera ~= nil and camera.ViewportSize.Y < 500
	local scale = UiKit.textScale()
	hud.TextSize = UiKit.enforceMinBodyText(UiKit.fontSize(14))
	hudSize.MaxSize = Vector2.new(420, math.max(48, UiKit.fontSize(14) * 3 + 8))
	titleLimit.MaxTextSize = UiKit.fontSize(20)
	title.TextSize = titleLimit.MaxTextSize
	close.TextSize = UiKit.enforceMinBodyText(UiKit.fontSize(18))
	trackTextConstraint.MaxTextSize = UiKit.fontSize(14)
	track.TextSize = UiKit.enforceMinBodyText(UiKit.fontSize(14))
	local titleH = if short
		then math.max(44, UiKit.fontSize(20) + 12)
		elseif scale > 1 then math.max(44, UiKit.fontSize(20) * 2 + 6)
		else 44
	local trackH = if short
		then math.max(44, UiKit.fontSize(14) + 20)
		elseif scale > 1 then math.max(44, UiKit.fontSize(14) * 2 + 16)
		else 44
	local trackY = math.max(56, titleH + 16)
	local listTop = math.max(108, trackY + trackH + 8)
	title.Size = UDim2.new(1, -72, 0, titleH)
	track.Position = UDim2.fromOffset(12, trackY)
	track.Size = UDim2.new(1, -24, 0, trackH)
	list.Position = UDim2.fromOffset(12, listTop)
	list.Size = UDim2.new(1, -24, 1, -(listTop + 8))
	if frame.Visible then
		render()
	end
end
do
	local camConn: RBXScriptConnection? = nil
	local function bindCamera(camera: Camera?)
		if camConn then
			camConn:Disconnect()
			camConn = nil
		end
		if camera then
			camConn = camera:GetPropertyChangedSignal("ViewportSize"):Connect(applyTextScale)
		end
		applyTextScale()
	end
	bindCamera(Workspace.CurrentCamera)
	Workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(function()
		bindCamera(Workspace.CurrentCamera)
	end)
end
GuiService:GetPropertyChangedSignal("PreferredTextSize"):Connect(applyTextScale)
