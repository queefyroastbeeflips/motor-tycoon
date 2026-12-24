--!strict
-- C114 Legacy stars and Ironworks Teardown panel. Display only: LegacyService and LegendContractService publish the
-- attributes; both are flag-gated server side, so with flags off the panel just says nothing is open. Press G, or fire
-- the "ToggleLegacy" BindableEvent in PlayerGui from the garage menu (request in AI_LANES).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local UiKit = require(script.Parent:WaitForChild("UiKit"))
local Strings = require(script.Parent:WaitForChild("Strings"))
local Motion = require(script.Parent:WaitForChild("Motion"))
local Helper = require(script.Parent:WaitForChild("LegacyHelper"))
local Config = ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config")
local Legacy = require(Config:WaitForChild("Legacy"))
local LC = require(Config:WaitForChild("LegendContract"))
local P = UiKit.PALETTE

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

local gui = Instance.new("ScreenGui")
gui.Name = "LegacyUi"
gui.ResetOnSpawn = false
gui.Parent = playerGui

local toggle = Instance.new("BindableEvent")
toggle.Name = "ToggleLegacy"
toggle.Parent = gui

local frame = Instance.new("Frame")
frame.AnchorPoint = Vector2.new(0.5, 0.5)
frame.Position = UDim2.fromScale(0.5, 0.5)
frame.Size = UDim2.fromOffset(420, 280)
frame.BackgroundColor3 = P.INK
frame.BackgroundTransparency = 0.06
frame.BorderSizePixel = 0
frame.Visible = false
frame.Parent = gui
UiKit.fit(frame, 420, 280)
local corner = Instance.new("UICorner")
corner.CornerRadius = UDim.new(0, 10)
corner.Parent = frame
local frameStroke = Instance.new("UIStroke")
frameStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
frameStroke.Color = P.GOLD
frameStroke.Thickness = 1.5
frameStroke.Transparency = 0.35
frameStroke.Parent = frame
local panelScale = Instance.new("UIScale")
panelScale.Name = "PanelScale"
panelScale.Scale = 1
panelScale.Parent = frame

local function text(parent: Instance, y: number, h: number, size: number, color: Color3): TextLabel
	local l = Instance.new("TextLabel")
	l.BackgroundTransparency = 1
	l.Position = UDim2.fromOffset(12, y)
	l.Size = UDim2.new(1, -24, 0, h)
	l.Font = UiKit.FONTS.BODY
	l.TextSize = size
	l.TextWrapped = true
	l.TextXAlignment = Enum.TextXAlignment.Left
	l.TextYAlignment = Enum.TextYAlignment.Top
	l.TextColor3 = color
	l.Parent = parent
	return l
end

local function card(y: number, h: number, strokeColor: Color3, strokeAlpha: number): Frame
	local box = Instance.new("Frame")
	box.Position = UDim2.fromOffset(12, y)
	box.Size = UDim2.new(1, -24, 0, h)
	box.BackgroundColor3 = P.CARD
	box.BorderSizePixel = 0
	box.Parent = frame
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
	return box
end

local title = text(frame, 8, 28, 20, P.GOLD)
title.Size = UDim2.new(1, -72, 0, 28)
title.TextTruncate = Enum.TextTruncate.AtEnd
title.Text = Strings.t("LEGACY_TITLE")
local stars = text(frame, 44, 40, 15, P.TEXT)

local briefingCard = card(92, 78, P.ROW, 0.35)
local briefing = text(briefingCard, 0, 0, 14, P.MUTED)
briefing.Position = UDim2.new()
briefing.Size = UDim2.fromScale(1, 1)

local resultCard = card(178, 58, P.GOLD, 0.45)
resultCard.Visible = false
local result = text(resultCard, 0, 0, 14, P.GOLD)
result.Position = UDim2.new()
result.Size = UDim2.fromScale(1, 1)

local close = Instance.new("TextButton")
close.Position = UDim2.new(1, -52, 0, 8)
close.Size = UDim2.fromOffset(44, 44)
close.BackgroundColor3 = P.RED
close.TextColor3 = P.TEXT
close.BorderSizePixel = 0
close.Text = Strings.t("CLOSE")
close.Font = UiKit.FONTS.BODY
close.TextSize = 18
close.Parent = frame
local closeCorner = Instance.new("UICorner")
closeCorner.CornerRadius = UDim.new(0, 8)
closeCorner.Parent = close
UiKit.wireFeedback(close, "click")

local function render()
	local active = ReplicatedStorage:GetAttribute("LegendContractActive")
	stars.Text = Helper.starsLine(Legacy, player:GetAttribute("LegacyStars"))
	briefing.TextColor3 = if active == true then P.TEXT else P.MUTED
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

local function setOpen(open: boolean)
	frame.Visible = open
	if open then
		render()
		if not Motion.isReduced(player) then
			panelScale.Scale = 0.96
			Motion.tween(
				panelScale,
				TweenInfo.new(0.16, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
				{ Scale = 1 },
				{ player = player }
			)
		else
			panelScale.Scale = 1
		end
	else
		panelScale.Scale = 1
	end
end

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
