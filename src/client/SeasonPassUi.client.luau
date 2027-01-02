--!strict
-- C112 Season pass 1 screen. Display only: the server (SeasonPassService, flag seasonPass) publishes the Pass*
-- player attributes and validates every claim; nothing is shown while the flag is off. Press J, or fire the
-- "ToggleSeasonPass" BindableEvent in PlayerGui from the garage menu (request in AI_LANES).
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local ShopCardHelper = require(script.Parent:WaitForChild("ShopCardHelper"))
local UiKit = require(script.Parent:WaitForChild("UiKit"))
local Strings = require(script.Parent:WaitForChild("Strings"))
local Motion = require(script.Parent:WaitForChild("Motion"))
local Helper = require(script.Parent:WaitForChild("PassHelper"))
local Shared = ReplicatedStorage:WaitForChild("Shared")
local SeasonPass = require(Shared:WaitForChild("Config"):WaitForChild("SeasonPass"))
local Remotes = require(Shared:WaitForChild("Remotes"))

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

local gui = Instance.new("ScreenGui")
gui.Name = "SeasonPassUi"
gui.ResetOnSpawn = false
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.Parent = playerGui

local toggle = Instance.new("BindableEvent")
toggle.Name = "ToggleSeasonPass"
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
frame.Size = UDim2.fromOffset(440, 420)
frame.BackgroundColor3 = UiKit.PALETTE.INK
frame.BackgroundTransparency = 0.06
frame.BorderSizePixel = 0
frame.Visible = false
frame.ZIndex = 5
frame.Parent = gui
UiKit.fit(frame, 440, 420)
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

local function label(parent: Instance, y: number, h: number, size: number, color: Color3): TextLabel
	local l = Instance.new("TextLabel")
	l.BackgroundTransparency = 1
	l.Position = UDim2.fromOffset(12, y)
	l.Size = UDim2.new(1, -24, 0, h)
	l.Font = UiKit.FONTS.BODY
	l.TextSize = UiKit.enforceMinBodyText(UiKit.fontSize(size))
	l.TextTruncate = Enum.TextTruncate.AtEnd
	l.TextXAlignment = Enum.TextXAlignment.Left
	l.TextColor3 = color
	l.Parent = parent
	return l
end

local title = label(frame, 8, 28, 20, UiKit.PALETTE.GOLD)
title.Size = UDim2.new(1, -72, 0, 28)
title.TextTruncate = Enum.TextTruncate.AtEnd
title.Text = Strings.t("PASS_TITLE")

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

local levelText = label(frame, 40, 22, 15, UiKit.PALETTE.TEXT)
levelText.Size = UDim2.new(1, -72, 0, 22)
local bar = Instance.new("Frame")
bar.Position = UDim2.fromOffset(12, 66)
bar.Size = UDim2.new(1, -24, 0, 10)
bar.BackgroundColor3 = UiKit.PALETTE.TRACK
bar.BorderSizePixel = 0
bar.ClipsDescendants = true
bar.Parent = frame
local barCorner = Instance.new("UICorner")
barCorner.CornerRadius = UDim.new(1, 0)
barCorner.Parent = bar
local fill = Instance.new("Frame")
fill.Size = UDim2.fromScale(0, 1)
fill.BackgroundColor3 = UiKit.PALETTE.GOLD
fill.BorderSizePixel = 0
fill.Parent = bar
local fillCorner = Instance.new("UICorner")
fillCorner.CornerRadius = UDim.new(1, 0)
fillCorner.Parent = fill
local countdown = label(frame, 80, 20, 14, UiKit.PALETTE.MUTED)

local list = Instance.new("ScrollingFrame")
list.BackgroundTransparency = 1
list.BorderSizePixel = 0
list.Selectable = false
list.Position = UDim2.fromOffset(12, 106)
list.Size = UDim2.new(1, -24, 1, -114)
list.CanvasSize = UDim2.fromOffset(0, 0)
list.AutomaticCanvasSize = Enum.AutomaticSize.Y
list.ScrollBarThickness = 6
list.Parent = frame
ShopCardHelper.connectScrollIntoView(list, false, 8)
local layout = Instance.new("UIListLayout")
layout.Padding = UDim.new(0, 6)
layout.Parent = list
local listPad = Instance.new("UIPadding")
listPad.PaddingBottom = UDim.new(0, 12)
listPad.Parent = list

local function num(name: string): number
	local v = player:GetAttribute(name)
	return if typeof(v) == "number" then v else 0
end

local firstReady: GuiButton? = nil
local readyButtons: { GuiObject } = {}

-- One reward cell: reward text plus a state word, never colour alone (colorblind-safe).
local function cell(
	parent: Instance,
	x: number,
	track: string,
	trackLabel: string,
	level: number,
	c: Helper.Cell
)
	local pal = UiKit.PALETTE
	local bodyPx = UiKit.enforceMinBodyText(UiKit.fontSize(14))
	local b = Instance.new("TextButton")
	b.Position = UDim2.fromScale(x, 0)
	b.Size = UDim2.new(0.5, -3, 1, 0)
	b.BackgroundColor3 = if c.state == "ready"
		then pal.ROW_ACTIVE
		elseif c.state == "claimed" then pal.ROW
		else pal.CARD
	b.BorderSizePixel = 0
	b.Font = UiKit.FONTS.BODY
	b.TextSize = bodyPx
	b.TextScaled = true
	b.TextWrapped = true
	b.TextTruncate = Enum.TextTruncate.AtEnd
	b.TextColor3 = if c.state == "ready"
		then pal.GOLD
		elseif c.state == "claimed" then pal.TEXT
		else pal.MUTED
	local word = if c.state == "ready"
		then Strings.t("PASS_CLAIM")
		elseif c.state == "claimed" then Strings.t("PASS_CLAIMED")
		elseif c.state == "premium" then Strings.t("PASS_NEEDS_PASS")
		else Strings.t("LOCKED")
	b.Text = trackLabel .. ": " .. c.text .. "  [" .. word .. "]"
	b.Active = c.state == "ready"
	b.Selectable = c.state == "ready"
	b.Parent = parent
	local bTextConstraint = Instance.new("UITextSizeConstraint")
	bTextConstraint.MinTextSize = UiKit.MIN_BODY_TEXT
	bTextConstraint.MaxTextSize = bodyPx
	bTextConstraint.Parent = b
	local bPad = Instance.new("UIPadding")
	bPad.PaddingTop = UDim.new(0, 4)
	bPad.PaddingBottom = UDim.new(0, 4)
	bPad.PaddingLeft = UDim.new(0, 4)
	bPad.PaddingRight = UDim.new(0, 4)
	bPad.Parent = b
	local bCorner = Instance.new("UICorner")
	bCorner.CornerRadius = UDim.new(0, 6)
	bCorner.Parent = b
	local bStroke = Instance.new("UIStroke")
	bStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	bStroke.Thickness = 1.5
	bStroke.Color = if c.state == "ready"
		then pal.GOLD
		elseif c.state == "claimed" then pal.GREEN
		else pal.ROW
	bStroke.Transparency = if c.state == "ready" then 0.1 else 0.3
	bStroke.Parent = b
	if c.state == "ready" then
		if not firstReady then
			firstReady = b
		end
		table.insert(readyButtons, b)
		UiKit.wireFeedback(b, "click")
		b.Activated:Connect(function()
			Remotes.get("PassAction"):FireServer("claim", level, track)
		end)
	else
		b.AutoButtonColor = false
	end
end

local function render()
	firstReady = nil
	table.clear(readyButtons)
	for _, c in list:GetChildren() do
		if c:IsA("Frame") then
			c:Destroy()
		end
	end
	if player:GetAttribute("PassOn") ~= true then
		title.Text = Strings.t("PASS_LOCKED")
		levelText.Text = ""
		countdown.Text = ""
		fill.Size = UDim2.fromScale(0, 1)
		close.NextSelectionDown = nil :: any
		return
	end
	title.Text = Strings.t("PASS_TITLE")
	local xp = num("PassXp")
	local level = SeasonPass.levelFor(xp)
	local pct = Helper.progress(SeasonPass, xp)
	levelText.Text = Strings.t("PASS_LEVEL")
		.. " "
		.. level
		.. " / "
		.. SeasonPass.MAX_LEVEL
		.. "  -  "
		.. Strings.fmt("SETTINGS_VALUE_PCT_FMT", math.floor(pct * 100))
	countdown.Text = Helper.countdown(os.time(), num("PassWeekEnds"))
	-- the bar snaps (no tween), so reduced motion is respected by construction
	fill.Size = UDim2.fromScale(pct, 1)
	local claims = player:GetAttribute("PassClaims")
	local rows = Helper.rows(
		SeasonPass,
		xp,
		num("PassTier"),
		player:GetAttribute("PassPremium") == true,
		claims :: any
	)
	local bodyPx = UiKit.enforceMinBodyText(UiKit.fontSize(14))
	local scaleRowH = math.max(60, bodyPx * 4 + 16)
	for _, row in rows do
		local item = Instance.new("Frame")
		item.LayoutOrder = row.level
		item.Size = UDim2.new(1, -8, 0, 56)
		if scaleRowH > 56 then
			item.Size = UDim2.new(1, -8, 0, scaleRowH)
		end
		item.BackgroundTransparency = 1
		item.Parent = list
		cell(item, 0, "free", Strings.t("PASS_TRACK_FREE"), row.level, row.free)
		cell(item, 0.5, "premium", Strings.t("PASS_TRACK_COSMETIC"), row.level, row.premium)
	end
	UiKit.wireFocusOrder(readyButtons, 2, false)
	if #readyButtons > 0 then
		close.NextSelectionDown = readyButtons[1] :: any
		for idx = 1, math.min(2, #readyButtons) do
			readyButtons[idx].NextSelectionUp = close
		end
	else
		close.NextSelectionDown = close :: any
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
	levelText.TextColor3 = pal.TEXT
	bar.BackgroundColor3 = pal.TRACK
	fill.BackgroundColor3 = pal.GOLD
	countdown.TextColor3 = pal.MUTED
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
	if not processed and input.KeyCode == Enum.KeyCode.J then
		setOpen(not frame.Visible)
	end
end)
for _, name in { "PassOn", "PassXp", "PassClaims", "PassPremium", "PassWeekEnds" } do
	player:GetAttributeChangedSignal(name):Connect(function()
		if frame.Visible then
			render()
		end
	end)
end
UiKit.closeOnB(frame)
UiKit.focusOnOpen(frame, function()
	return if firstReady and firstReady.Parent and firstReady.Visible then firstReady else close
end)
UiKit.enforce(gui)

local function applyTextScale()
	local camera = Workspace.CurrentCamera
	local short = camera ~= nil and camera.ViewportSize.Y < 500
	title.TextSize = UiKit.enforceMinBodyText(UiKit.fontSize(20))
	levelText.TextSize = UiKit.enforceMinBodyText(UiKit.fontSize(15))
	countdown.TextSize = UiKit.enforceMinBodyText(UiKit.fontSize(14))
	close.TextSize = UiKit.enforceMinBodyText(UiKit.fontSize(18))
	local topPad = if short then 6 else 8
	local rowGap = if short then 2 else 4
	local titleH = math.max(28, title.TextSize + 6)
	local lvlH = math.max(22, levelText.TextSize + 5)
	local cntH = math.max(20, countdown.TextSize + 4)
	title.Position = UDim2.fromOffset(12, topPad)
	title.Size = UDim2.new(1, -72, 0, titleH)
	close.Position = UDim2.new(1, -52, 0, topPad)
	levelText.Position = UDim2.fromOffset(12, topPad + titleH + 2)
	levelText.Size = UDim2.new(1, -72, 0, lvlH)
	local barY = topPad + titleH + 2 + lvlH + rowGap
	bar.Position = UDim2.fromOffset(12, barY)
	countdown.Position = UDim2.fromOffset(12, barY + 14)
	countdown.Size = UDim2.new(1, -24, 0, cntH)
	local listTop = math.max(if short then 98 else 106, barY + 14 + cntH + 6)
	list.Position = UDim2.fromOffset(12, listTop)
	list.Size = UDim2.new(1, -24, 1, -(listTop + 8))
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
