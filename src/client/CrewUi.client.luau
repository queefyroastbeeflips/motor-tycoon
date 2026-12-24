--!strict
-- C111 Yard Crew screen. Display only: reads the Crew* player attributes (YardCrewService, flag yardCrew) and sends
-- the "hire" action on remote CrewAction. Press Y, or fire PlayerGui.CrewUi.ToggleCrew from a menu (AI_LANES).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local UiKit = require(script.Parent:WaitForChild("UiKit"))
local Strings = require(script.Parent:WaitForChild("Strings"))
local Motion = require(script.Parent:WaitForChild("Motion"))
local Helper = require(script.Parent:WaitForChild("CrewHelper"))
local Remotes = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Remotes"))
local P = UiKit.PALETTE

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

local gui = Instance.new("ScreenGui")
gui.Name = "CrewUi"
gui.ResetOnSpawn = false
gui.Parent = playerGui

local toggle = Instance.new("BindableEvent")
toggle.Name = "ToggleCrew"
toggle.Parent = gui

local frame = Instance.new("Frame")
frame.AnchorPoint = Vector2.new(0.5, 0.5)
frame.Position = UDim2.fromScale(0.5, 0.5)
frame.Size = UDim2.fromOffset(380, 280)
frame.BackgroundColor3 = P.INK
frame.BackgroundTransparency = 0.06
frame.BorderSizePixel = 0
frame.Visible = false
frame.Parent = gui
UiKit.fit(frame, 380, 280)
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

local function label(y: number, h: number, size: number, color: Color3): TextLabel
	local l = Instance.new("TextLabel")
	l.BackgroundTransparency = 1
	l.Position = UDim2.fromOffset(12, y)
	l.Size = UDim2.new(1, -24, 0, h)
	l.Font = UiKit.FONTS.BODY
	l.TextSize = size
	l.TextXAlignment = Enum.TextXAlignment.Left
	l.TextColor3 = color
	l.Parent = frame
	return l
end

local title = label(8, 28, 20, P.GOLD)
title.Size = UDim2.new(1, -72, 0, 28)
title.TextTruncate = Enum.TextTruncate.AtEnd
title.Text = Strings.t("CREW_TITLE")
local summary = label(54, 22, 16, P.TEXT)
summary.Size = UDim2.new(1, -72, 0, 22)
local wages = label(78, 20, 14, P.TEXT)
local store = label(102, 20, 14, P.TEXT)
local hint = label(194, 36, 14, P.GOLD)
hint.AutomaticSize = Enum.AutomaticSize.Y
hint.TextWrapped = true
hint.TextYAlignment = Enum.TextYAlignment.Top

local bar = Instance.new("Frame")
bar.Position = UDim2.fromOffset(12, 126)
bar.Size = UDim2.new(1, -24, 0, 10)
bar.BackgroundColor3 = P.TRACK
bar.BorderSizePixel = 0
bar.ClipsDescendants = true
bar.Parent = frame
local barCorner = Instance.new("UICorner")
barCorner.CornerRadius = UDim.new(1, 0)
barCorner.Parent = bar
local fill = Instance.new("Frame")
fill.BackgroundColor3 = P.GOLD
fill.BorderSizePixel = 0
fill.Parent = bar
local fillCorner = Instance.new("UICorner")
fillCorner.CornerRadius = UDim.new(1, 0)
fillCorner.Parent = fill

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

local hire = Instance.new("TextButton")
hire.Position = UDim2.fromOffset(12, 142)
hire.Size = UDim2.new(1, -24, 0, 44)
hire.BackgroundColor3 = P.GREEN
hire.TextColor3 = P.TEXT
hire.BorderSizePixel = 0
hire.Font = UiKit.FONTS.BOLD
hire.TextSize = 16
hire.TextScaled = true
hire.TextWrapped = true
hire.Parent = frame
local hireTextConstraint = Instance.new("UITextSizeConstraint")
hireTextConstraint.MinTextSize = 12
hireTextConstraint.MaxTextSize = 16
hireTextConstraint.Parent = hire
local hirePad = Instance.new("UIPadding")
hirePad.PaddingTop = UDim.new(0, 4)
hirePad.PaddingBottom = UDim.new(0, 4)
hirePad.PaddingLeft = UDim.new(0, 6)
hirePad.PaddingRight = UDim.new(0, 6)
hirePad.Parent = hire
local hireCorner = Instance.new("UICorner")
hireCorner.CornerRadius = UDim.new(0, 8)
hireCorner.Parent = hire
local hireStroke = Instance.new("UIStroke")
hireStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
hireStroke.Color = P.GOLD
hireStroke.Thickness = 1
hireStroke.Transparency = 0.45
hireStroke.Parent = hire
UiKit.wireFeedback(hire, "click")

hire.NextSelectionUp = close
close.NextSelectionDown = hire

local function render()
	if player:GetAttribute("CrewOn") ~= true then
		title.Text = Strings.t("CREW_LOCKED")
		summary.Text, wages.Text, store.Text, hint.Text = "", "", "", ""
		hire.Visible = false
		fill.Size = UDim2.fromScale(0, 1)
		return
	end
	title.Text = Strings.t("CREW_TITLE")
	local attrs = {}
	for _, k in
		{
			"CrewCount",
			"CrewSlots",
			"CrewFee",
			"CrewWage",
			"CrewStore",
			"CrewStoreCap",
			"CrewWaiting",
			"CrewNextAt",
		}
	do
		attrs[k] = player:GetAttribute(k)
	end
	local stats = player:FindFirstChild("leaderstats")
	local moneyValue = stats and stats:FindFirstChild("Money")
	local money = if moneyValue and moneyValue:IsA("IntValue") then moneyValue.Value else nil
	local view = Helper.view(attrs, money or 0, os.time())
	summary.Text = view.summary
	wages.Text = view.wageText
	store.Text = view.storeText
	hint.Text = if view.hint ~= "" then view.hint else view.waitText
	fill.Size = UDim2.fromScale(view.storeRatio, 1)
	hire.Visible = true
	hire.Text = view.hireText
	hire.Active = view.canHire
	hire.AutoButtonColor = view.canHire
	hire.BackgroundColor3 = if view.canHire then P.GREEN else P.DISABLED
	hire.TextTransparency = if view.canHire then 0 else 0.5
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
hire.Activated:Connect(function()
	if hire.Active then
		Remotes.get("CrewAction"):FireServer("hire")
	end
end)
UserInputService.InputBegan:Connect(function(input, processed)
	if not processed and input.KeyCode == Enum.KeyCode.Y then
		setOpen(not frame.Visible)
	end
end)
for _, k in { "CrewOn", "CrewCount", "CrewStore" } do
	player:GetAttributeChangedSignal(k):Connect(function()
		if frame.Visible then
			render()
		end
	end)
end
task.spawn(function()
	local stats = player:WaitForChild("leaderstats", 30)
	local money = stats and stats:WaitForChild("Money", 30)
	if money and money:IsA("ValueBase") then
		(money :: IntValue):GetPropertyChangedSignal("Value"):Connect(function()
			if frame.Visible then
				render()
			end
		end)
	end
end)
UiKit.closeOnB(frame)
UiKit.focusOnOpen(frame, function()
	if hire.Visible and hire.Active then
		return hire
	end
	return close
end)
UiKit.enforce(gui)
