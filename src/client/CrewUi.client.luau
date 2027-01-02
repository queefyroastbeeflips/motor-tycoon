--!strict
-- C111 Yard Crew screen. Display only: reads the Crew* player attributes (YardCrewService, flag yardCrew) and sends
-- the "hire" action on remote CrewAction. Press Y, or fire PlayerGui.CrewUi.ToggleCrew from a menu (AI_LANES).
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local UiKit = require(script.Parent:WaitForChild("UiKit"))
local Strings = require(script.Parent:WaitForChild("Strings"))
local Motion = require(script.Parent:WaitForChild("Motion"))
local Helper = require(script.Parent:WaitForChild("CrewHelper"))
local Remotes = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Remotes"))

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

local gui = Instance.new("ScreenGui")
gui.Name = "CrewUi"
gui.ResetOnSpawn = false
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.Parent = playerGui

local toggle = Instance.new("BindableEvent")
toggle.Name = "ToggleCrew"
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
frame.Size = UDim2.fromOffset(380, 280)
frame.BackgroundColor3 = UiKit.PALETTE.INK
frame.BackgroundTransparency = 0.06
frame.BorderSizePixel = 0
frame.Visible = false
frame.ZIndex = 5
frame.Parent = gui
UiKit.fit(frame, 380, 280)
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

local title = label(8, 28, 20, UiKit.PALETTE.GOLD)
title.Size = UDim2.new(1, -72, 0, 28)
title.TextTruncate = Enum.TextTruncate.AtEnd
title.Text = Strings.t("CREW_TITLE")
local summary = label(54, 22, 16, UiKit.PALETTE.TEXT)
summary.Size = UDim2.new(1, -72, 0, 22)
local wages = label(78, 20, 14, UiKit.PALETTE.TEXT)
local store = label(102, 20, 14, UiKit.PALETTE.TEXT)
local hint = label(194, 36, 14, UiKit.PALETTE.GOLD)
hint.AutomaticSize = Enum.AutomaticSize.Y
hint.TextWrapped = true
hint.TextYAlignment = Enum.TextYAlignment.Top

local bar = Instance.new("Frame")
bar.Position = UDim2.fromOffset(12, 126)
bar.Size = UDim2.new(1, -24, 0, 10)
bar.BackgroundColor3 = UiKit.PALETTE.TRACK
bar.BorderSizePixel = 0
bar.ClipsDescendants = true
bar.Parent = frame
local barCorner = Instance.new("UICorner")
barCorner.CornerRadius = UDim.new(1, 0)
barCorner.Parent = bar
local fill = Instance.new("Frame")
fill.BackgroundColor3 = UiKit.PALETTE.GOLD
fill.BorderSizePixel = 0
fill.Parent = bar
local fillCorner = Instance.new("UICorner")
fillCorner.CornerRadius = UDim.new(1, 0)
fillCorner.Parent = fill

local close = Instance.new("TextButton")
close.Position = UDim2.new(1, -52, 0, 8)
close.Size = UDim2.fromOffset(44, 44)
close.BackgroundColor3 = UiKit.PALETTE.RED
close.TextColor3 = UiKit.PALETTE.TEXT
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
hire.BackgroundColor3 = UiKit.PALETTE.GREEN
hire.TextColor3 = UiKit.PALETTE.TEXT
hire.BorderSizePixel = 0
hire.Font = UiKit.FONTS.BOLD
hire.TextSize = 16
hire.TextScaled = true
hire.TextWrapped = true
hire.Parent = frame
local hireTextConstraint = Instance.new("UITextSizeConstraint")
hireTextConstraint.MinTextSize = UiKit.MIN_BODY_TEXT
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
hireStroke.Color = UiKit.PALETTE.GOLD
hireStroke.Thickness = 1
hireStroke.Transparency = 0.45
hireStroke.Parent = hire
UiKit.wireFeedback(hire, "click")

hire.NextSelectionUp = close
close.NextSelectionDown = hire

local function render()
	local pal = UiKit.PALETTE
	if player:GetAttribute("CrewOn") ~= true then
		title.Text = Strings.t("CREW_LOCKED")
		summary.Text, wages.Text, store.Text, hint.Text = "", "", "", ""
		hint.TextColor3 = pal.GOLD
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
	hint.TextColor3 = if view.hint == "" and view.waitText ~= "" then pal.ERROR else pal.GOLD
	fill.Size = UDim2.fromScale(view.storeRatio, 1)
	hire.Visible = true
	hire.Text = view.hireText
	hire.Active = view.canHire
	hire.AutoButtonColor = view.canHire
	hire.BackgroundColor3 = if view.canHire then pal.GREEN else pal.DISABLED
	hire.TextColor3 = pal.TEXT
	hireStroke.Color = if view.canHire then pal.GOLD else pal.ROW
	hire.TextTransparency = 0
end

local function applyPalette()
	local pal = UiKit.PALETTE
	backdrop.BackgroundColor3 = pal.INK
	frame.BackgroundColor3 = pal.INK
	frameStroke.Color = pal.GOLD
	title.TextColor3 = pal.GOLD
	summary.TextColor3 = pal.TEXT
	wages.TextColor3 = pal.TEXT
	store.TextColor3 = pal.TEXT
	hint.TextColor3 = pal.GOLD
	bar.BackgroundColor3 = pal.TRACK
	fill.BackgroundColor3 = pal.GOLD
	close.BackgroundColor3 = pal.RED
	close.TextColor3 = pal.TEXT
	hire.BackgroundColor3 = pal.GREEN
	hire.TextColor3 = pal.TEXT
	hireStroke.Color = pal.GOLD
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

local function applyTextScale()
	local titlePx = UiKit.fontSize(20)
	local sumPx = UiKit.fontSize(16)
	local bodyPx = UiKit.fontSize(14)
	title.TextSize = titlePx
	summary.TextSize = sumPx
	wages.TextSize = bodyPx
	store.TextSize = bodyPx
	hint.TextSize = bodyPx
	close.TextSize = UiKit.fontSize(18)
	hireTextConstraint.MaxTextSize = math.max(UiKit.MIN_BODY_TEXT, sumPx)
	local titleH = math.max(28, titlePx + 8)
	local sumH = math.max(22, sumPx + 6)
	local lineH = math.max(20, bodyPx + 6)
	local hireH = math.max(44, sumPx * 2 + 12)
	local y = math.max(54, 12 + titleH + 6)
	title.Size = UDim2.new(1, -72, 0, titleH)
	summary.Position = UDim2.fromOffset(12, y)
	summary.Size = UDim2.new(1, -72, 0, sumH)
	y += sumH + 4
	wages.Position = UDim2.fromOffset(12, y)
	wages.Size = UDim2.new(1, -24, 0, lineH)
	y += lineH + 4
	store.Position = UDim2.fromOffset(12, y)
	store.Size = UDim2.new(1, -24, 0, lineH)
	y += lineH + 6
	bar.Position = UDim2.fromOffset(12, y)
	y += 16
	hire.Position = UDim2.fromOffset(12, y)
	hire.Size = UDim2.new(1, -24, 0, hireH)
	y += hireH + 8
	hint.Position = UDim2.fromOffset(12, y)
	local hintReserve = math.max(36, bodyPx * 3 + 12)
	local minFitH = 280 + math.round((UiKit.textScale() - 1) * 44)
	UiKit.fit(frame, 380, math.max(minFitH, y + hintReserve + 10))
	if frame.Visible then
		render()
	end
end

applyTextScale()
GuiService:GetPropertyChangedSignal("PreferredTextSize"):Connect(applyTextScale)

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
