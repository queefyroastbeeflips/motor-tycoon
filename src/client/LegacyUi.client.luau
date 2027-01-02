--!strict
-- C114 Legacy stars and Ironworks Teardown panel. Display only: LegacyService and LegendContractService publish the
-- attributes; both are flag-gated server side, so with flags off the panel just says nothing is open. Press G, or fire
-- the "ToggleLegacy" BindableEvent in PlayerGui from the garage menu (request in AI_LANES).
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local ShopCardHelper = require(script.Parent:WaitForChild("ShopCardHelper"))
local UiKit = require(script.Parent:WaitForChild("UiKit"))
local Strings = require(script.Parent:WaitForChild("Strings"))
local Motion = require(script.Parent:WaitForChild("Motion"))
local Helper = require(script.Parent:WaitForChild("LegacyHelper"))
local Config = ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config")
local Legacy = require(Config:WaitForChild("Legacy"))
local LC = require(Config:WaitForChild("LegendContract"))

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

local gui = Instance.new("ScreenGui")
gui.Name = "LegacyUi"
gui.ResetOnSpawn = false
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.Parent = playerGui

local toggle = Instance.new("BindableEvent")
toggle.Name = "ToggleLegacy"
toggle.Parent = gui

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
frame.Size = UDim2.fromOffset(420, 280)
frame.BackgroundColor3 = UiKit.PALETTE.INK
frame.BackgroundTransparency = 0.06
frame.BorderSizePixel = 0
frame.Visible = false
frame.ZIndex = 5
frame.Parent = gui
UiKit.fit(frame, 420, 280)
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

local function text(parent: Instance, size: number, color: Color3): TextLabel
	local l = Instance.new("TextLabel")
	l.BackgroundTransparency = 1
	l.Size = UDim2.fromScale(1, 0)
	l.AutomaticSize = Enum.AutomaticSize.Y
	l.Font = UiKit.FONTS.BODY
	l.TextSize = UiKit.fontSize(size)
	l.TextWrapped = true
	l.TextXAlignment = Enum.TextXAlignment.Left
	l.TextYAlignment = Enum.TextYAlignment.Top
	l.TextColor3 = color
	l.Parent = parent
	return l
end

local title = Instance.new("TextLabel")
title.BackgroundTransparency = 1
title.Position = UDim2.fromOffset(12, 8)
title.Size = UDim2.new(1, -72, 0, 44)
title.Font = UiKit.FONTS.BODY
title.TextSize = 20
title.TextScaled = true
title.TextWrapped = true
title.TextXAlignment = Enum.TextXAlignment.Left
title.TextYAlignment = Enum.TextYAlignment.Center
title.TextColor3 = UiKit.PALETTE.GOLD
title.Text = Strings.t("LEGACY_TITLE")
title.Parent = frame
local titleConstraint = Instance.new("UITextSizeConstraint")
titleConstraint.MinTextSize = 14
titleConstraint.MaxTextSize = UiKit.fontSize(20)
titleConstraint.Parent = title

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

close.NextSelectionUp = close
close.NextSelectionDown = close
close.NextSelectionLeft = close
close.NextSelectionRight = close

local bodyScroll = Instance.new("ScrollingFrame")
bodyScroll.BackgroundTransparency = 1
bodyScroll.BorderSizePixel = 0
bodyScroll.Selectable = false
bodyScroll.ClipsDescendants = true
bodyScroll.Position = UDim2.fromOffset(12, 56)
bodyScroll.Size = UDim2.new(1, -24, 1, -64)
bodyScroll.CanvasSize = UDim2.fromOffset(0, 0)
bodyScroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
bodyScroll.ScrollBarThickness = 6
bodyScroll.Parent = frame
ShopCardHelper.connectScrollIntoView(bodyScroll, false, 8)
local bodyLayout = Instance.new("UIListLayout")
bodyLayout.Padding = UDim.new(0, 8)
bodyLayout.SortOrder = Enum.SortOrder.LayoutOrder
bodyLayout.Parent = bodyScroll
local bodyPad = Instance.new("UIPadding")
bodyPad.PaddingBottom = UDim.new(0, 12)
bodyPad.Parent = bodyScroll

local stars = text(bodyScroll, 15, UiKit.PALETTE.TEXT)
stars.LayoutOrder = 1
stars.Size = UDim2.new(1, -8, 0, 22)

local function card(order: number, strokeColor: Color3, strokeAlpha: number): (Frame, UIStroke)
	local box = Instance.new("Frame")
	box.LayoutOrder = order
	box.Size = UDim2.new(1, -8, 0, 56)
	box.AutomaticSize = Enum.AutomaticSize.Y
	box.BackgroundColor3 = UiKit.PALETTE.CARD
	box.BorderSizePixel = 0
	box.Selectable = false
	box.Parent = bodyScroll
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, 8)
	c.Parent = box
	local s = Instance.new("UIStroke")
	s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	s.Color = strokeColor
	s.Thickness = 1
	s.Transparency = strokeAlpha
	s.Parent = box
	local pad = Instance.new("UIPadding")
	pad.PaddingTop = UDim.new(0, 8)
	pad.PaddingBottom = UDim.new(0, 8)
	pad.PaddingLeft = UDim.new(0, 10)
	pad.PaddingRight = UDim.new(0, 10)
	pad.Parent = box
	return box, s
end

local briefingCard, briefingStroke = card(2, UiKit.PALETTE.ROW, 0.35)
local briefing = text(briefingCard, 14, UiKit.PALETTE.MUTED)

local resultCard, resultStroke = card(3, UiKit.PALETTE.GOLD, 0.45)
resultCard.Visible = false
local result = text(resultCard, 14, UiKit.PALETTE.GOLD)

local function render()
	local pal = UiKit.PALETTE
	local active = ReplicatedStorage:GetAttribute("LegendContractActive")
	stars.Text = Helper.starsLine(Legacy, player:GetAttribute("LegacyStars"))
	briefing.TextColor3 = if active == true then pal.TEXT else pal.MUTED
	briefing.Text = Helper.briefing(
		LC,
		active,
		ReplicatedStorage:GetAttribute("LegendContractSteps"),
		ReplicatedStorage:GetAttribute("LegendContractEnds"),
		os.time()
	)
	local resultText = Helper.result(player:GetAttribute("LegendContractResult"))
	result.Text = resultText
	resultCard.Visible = resultText ~= ""
end

local function applyPalette()
	local pal = UiKit.PALETTE
	backdrop.BackgroundColor3 = pal.INK
	frame.BackgroundColor3 = pal.INK
	frameStroke.Color = pal.GOLD
	title.TextColor3 = pal.GOLD
	stars.TextColor3 = pal.TEXT
	briefingCard.BackgroundColor3 = pal.CARD
	briefingStroke.Color = pal.ROW
	resultCard.BackgroundColor3 = pal.CARD
	resultStroke.Color = pal.GOLD
	result.TextColor3 = pal.GOLD
	close.BackgroundColor3 = pal.RED
	close.TextColor3 = pal.TEXT
	if frame.Visible then
		render()
	else
		local active = ReplicatedStorage:GetAttribute("LegendContractActive")
		briefing.TextColor3 = if active == true then pal.TEXT else pal.MUTED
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
		bodyScroll.CanvasPosition = Vector2.zero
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
	if not frame.Visible then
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
UserInputService.InputBegan:Connect(function(input, processed)
	if not processed and input.KeyCode == Enum.KeyCode.G then
		setOpen(not frame.Visible)
	end
end)
player:GetAttributeChangedSignal("LegacyStars"):Connect(function()
	if frame.Visible then
		render()
	end
end)
player:GetAttributeChangedSignal("LegendContractResult"):Connect(function()
	if frame.Visible then
		render()
	end
end)
for _, name in { "LegendContractActive", "LegendContractSteps" } do
	ReplicatedStorage:GetAttributeChangedSignal(name):Connect(function()
		if frame.Visible then
			render()
		end
	end)
end
-- the countdown needs a refresh while the panel is open
task.spawn(function()
	while true do
		task.wait(1)
		if frame.Visible then
			render()
		end
	end
end)
UiKit.closeOnB(frame)
UiKit.focusOnOpen(frame, function()
	return close
end)
UiKit.enforce(gui)

local function applyTextScale()
	local camera = Workspace.CurrentCamera
	local short = camera ~= nil and camera.ViewportSize.Y < 500
	local topPad = if short then 6 else 8
	titleConstraint.MaxTextSize = UiKit.fontSize(20)
	title.TextSize = UiKit.fontSize(20)
	close.TextSize = UiKit.fontSize(18)
	stars.TextSize = UiKit.fontSize(15)
	stars.Size = UDim2.new(1, -8, 0, math.max(22, stars.TextSize + 6))
	briefing.TextSize = UiKit.fontSize(14)
	result.TextSize = UiKit.fontSize(14)
	local titleH = math.max(44, UiKit.fontSize(20) + 18)
	title.Position = UDim2.fromOffset(12, topPad)
	title.Size = UDim2.new(1, -72, 0, titleH)
	close.Position = UDim2.new(1, -52, 0, topPad)
	local scrollTop = math.max(if short then 52 else 56, topPad + titleH + 6)
	bodyScroll.Position = UDim2.fromOffset(12, scrollTop)
	bodyScroll.Size = UDim2.new(1, -24, 1, -(scrollTop + (if short then 6 else 10)))
	if frame.Visible then
		render()
	end
end
do
	local viewConn: RBXScriptConnection? = nil
	local function bindCamera(camera: Camera?)
		if viewConn then
			viewConn:Disconnect()
			viewConn = nil
		end
		if camera then
			viewConn = camera:GetPropertyChangedSignal("ViewportSize"):Connect(applyTextScale)
		end
		applyTextScale()
	end
	bindCamera(Workspace.CurrentCamera)
	Workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(function()
		bindCamera(Workspace.CurrentCamera)
	end)
end
GuiService:GetPropertyChangedSignal("PreferredTextSize"):Connect(applyTextScale)
