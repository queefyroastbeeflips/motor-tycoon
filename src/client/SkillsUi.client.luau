--!strict
-- C110 Skill Ranks screen. Display only: the server (SkillService, flag skillRanks) publishes SkillRank_<id> and
-- SkillCount_<id> player attributes; nothing is shown while the flag is off. Press K, or call the "ToggleSkills"
-- BindableEvent in PlayerGui from the garage menu (request in AI_LANES).
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local ShopCardHelper = require(script.Parent:WaitForChild("ShopCardHelper"))
local UiKit = require(script.Parent:WaitForChild("UiKit"))
local Strings = require(script.Parent:WaitForChild("Strings"))
local Motion = require(script.Parent:WaitForChild("Motion"))
local Helper = require(script.Parent:WaitForChild("SkillsHelper"))
local SkillRanks = require(
	ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"):WaitForChild("SkillRanks")
)

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

local gui = Instance.new("ScreenGui")
gui.Name = "SkillsUi"
gui.ResetOnSpawn = false
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.Parent = playerGui

local toggle = Instance.new("BindableEvent")
toggle.Name = "ToggleSkills"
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
frame.Size = UDim2.fromOffset(420, 330)
frame.BackgroundColor3 = UiKit.PALETTE.INK
frame.BackgroundTransparency = 0.06
frame.BorderSizePixel = 0
frame.Visible = false
frame.ZIndex = 5
frame.Parent = gui
UiKit.fit(frame, 420, 330)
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
title.Size = UDim2.new(1, -72, 0, 44)
title.Font = UiKit.FONTS.BODY
title.TextSize = 20
title.TextScaled = true
title.TextWrapped = true
title.TextXAlignment = Enum.TextXAlignment.Left
title.TextYAlignment = Enum.TextYAlignment.Center
title.TextColor3 = UiKit.PALETTE.GOLD
title.Text = Strings.t("SKILLS_TITLE")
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

local list = Instance.new("ScrollingFrame")
list.BackgroundTransparency = 1
list.BorderSizePixel = 0
list.Selectable = false
list.ClipsDescendants = true
list.Position = UDim2.fromOffset(12, 56)
list.Size = UDim2.new(1, -24, 1, -64)
list.CanvasSize = UDim2.fromOffset(0, 0)
list.AutomaticCanvasSize = Enum.AutomaticSize.Y
list.ScrollBarThickness = 6
list.Parent = frame
ShopCardHelper.connectScrollIntoView(list, false, 8)
local layout = Instance.new("UIListLayout")
layout.Padding = UDim.new(0, 8)
layout.SortOrder = Enum.SortOrder.LayoutOrder
layout.Parent = list
local listPad = Instance.new("UIPadding")
listPad.PaddingBottom = UDim.new(0, 12)
listPad.Parent = list

local function read(): ({ [string]: number }, boolean)
	local counts: { [string]: number } = {}
	local any = false
	for _, skill in SkillRanks.SKILLS do
		local c = player:GetAttribute("SkillCount_" .. skill.id)
		if typeof(c) == "number" then
			counts[skill.id] = c
			any = true
		end
	end
	return counts, any
end

local function render()
	local pal = UiKit.PALETTE
	for _, c in list:GetChildren() do
		if c:IsA("Frame") then
			c:Destroy()
		end
	end
	local counts, any = read()
	if not any then
		title.Text = Strings.t("SKILLS_LOCKED")
		return
	end
	title.Text = Strings.t("SKILLS_TITLE")
	local rows = Helper.rows(SkillRanks, counts)
	local topText = Helper.topLine(SkillRanks, rows)
	if topText ~= "" then
		local topItem = Instance.new("Frame")
		topItem.LayoutOrder = 99
		topItem.Size = UDim2.new(1, -8, 0, 22)
		topItem.AutomaticSize = Enum.AutomaticSize.Y
		topItem.BackgroundTransparency = 1
		topItem.Selectable = false
		topItem.Parent = list
		local topLabel = Instance.new("TextLabel")
		topLabel.BackgroundTransparency = 1
		topLabel.Size = UDim2.new(1, 0, 0, 22)
		topLabel.AutomaticSize = Enum.AutomaticSize.Y
		topLabel.Font = UiKit.FONTS.BODY
		topLabel.TextSize = UiKit.fontSize(14)
		topLabel.TextWrapped = true
		topLabel.TextXAlignment = Enum.TextXAlignment.Left
		topLabel.TextYAlignment = Enum.TextYAlignment.Top
		topLabel.TextColor3 = pal.GOLD
		topLabel.Text = topText
		topLabel.Parent = topItem
	end
	for i, row in rows do
		local item = Instance.new("Frame")
		item.LayoutOrder = i
		item.Size = UDim2.new(1, -8, 0, 68)
		item.AutomaticSize = Enum.AutomaticSize.Y
		item.BackgroundColor3 = pal.CARD
		item.BorderSizePixel = 0
		item.Selectable = false
		item.Parent = list
		local itemCorner = Instance.new("UICorner")
		itemCorner.CornerRadius = UDim.new(0, 8)
		itemCorner.Parent = item
		local itemStroke = Instance.new("UIStroke")
		itemStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
		itemStroke.Color = if row.maxed then pal.GOLD else pal.ROW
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
		itemLayout.Padding = UDim.new(0, 5)
		itemLayout.SortOrder = Enum.SortOrder.LayoutOrder
		itemLayout.Parent = item
		local name = Instance.new("TextLabel")
		name.LayoutOrder = 1
		name.BackgroundTransparency = 1
		name.Size = UDim2.new(1, 0, 0, 20)
		name.AutomaticSize = Enum.AutomaticSize.Y
		name.Font = UiKit.FONTS.BODY
		name.TextSize = UiKit.fontSize(15)
		name.TextWrapped = true
		name.TextXAlignment = Enum.TextXAlignment.Left
		name.TextYAlignment = Enum.TextYAlignment.Top
		-- text and a number, never colour alone (colorblind-safe)
		name.TextColor3 = pal.TEXT
		name.Text = row.title .. "  -  " .. row.nextText
		name.Parent = item
		local bar = Instance.new("Frame")
		bar.LayoutOrder = 2
		bar.Size = UDim2.new(1, 0, 0, 10)
		bar.BackgroundColor3 = pal.TRACK
		bar.BorderSizePixel = 0
		bar.ClipsDescendants = true
		bar.Parent = item
		local barCorner = Instance.new("UICorner")
		barCorner.CornerRadius = UDim.new(1, 0)
		barCorner.Parent = bar
		local fill = Instance.new("Frame")
		fill.Size = UDim2.fromScale(row.progress, 1)
		fill.BackgroundColor3 = if row.maxed then pal.GOLD else pal.TEXT
		fill.BorderSizePixel = 0
		fill.Parent = bar
		local fillCorner = Instance.new("UICorner")
		fillCorner.CornerRadius = UDim.new(1, 0)
		fillCorner.Parent = fill
		local perk = Instance.new("TextLabel")
		perk.LayoutOrder = 3
		perk.BackgroundTransparency = 1
		perk.Size = UDim2.new(1, 0, 0, 18)
		perk.AutomaticSize = Enum.AutomaticSize.Y
		perk.Font = UiKit.FONTS.BODY
		perk.TextSize = UiKit.fontSize(14)
		perk.TextWrapped = true
		perk.TextXAlignment = Enum.TextXAlignment.Left
		perk.TextYAlignment = Enum.TextYAlignment.Top
		perk.TextColor3 = pal.GOLD
		perk.Text = row.perkText
		perk.Parent = item
	end
end

local function applyPalette()
	local pal = UiKit.PALETTE
	backdrop.BackgroundColor3 = pal.INK
	frame.BackgroundColor3 = pal.INK
	frameStroke.Color = pal.GOLD
	title.TextColor3 = pal.GOLD
	close.BackgroundColor3 = pal.RED
	close.TextColor3 = pal.TEXT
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
	if not processed and input.KeyCode == Enum.KeyCode.K then
		setOpen(not frame.Visible)
	end
end)
for _, skill in SkillRanks.SKILLS do
	player:GetAttributeChangedSignal("SkillCount_" .. skill.id):Connect(function()
		if frame.Visible then
			render()
		end
	end)
end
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
	local titleH = math.max(44, UiKit.fontSize(20) + 18)
	title.Position = UDim2.fromOffset(12, topPad)
	title.Size = UDim2.new(1, -72, 0, titleH)
	close.Position = UDim2.new(1, -52, 0, topPad)
	local listTop = math.max(if short then 52 else 56, topPad + titleH + 6)
	list.Position = UDim2.fromOffset(12, listTop)
	list.Size = UDim2.new(1, -24, 1, -(listTop + (if short then 6 else 10)))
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
